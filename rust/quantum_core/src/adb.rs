use std::io::{ErrorKind, Read, Write};
use std::net::{SocketAddr, TcpStream};
use std::time::{Duration, Instant};

use serde::{Deserialize, Serialize};

const PNG_SIGNATURE: [u8; 8] = [0x89, b'P', b'N', b'G', 0x0D, 0x0A, 0x1A, 0x0A];
const DEFAULT_HOST: &str = "127.0.0.1";
const DEFAULT_PORT: u16 = 5037;
const MAX_SCREENCAP_BYTES: usize = 20 * 1024 * 1024;
const DEFAULT_MAX_OUTPUT_BYTES: usize = 1024 * 1024;

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct AdbDeviceInfo {
    pub id: String,
    pub status: String,
    pub model: String,
    pub product: String,
    pub device: String,
    pub transport_id: Option<String>,
    pub usb: bool,
}

#[derive(Debug, Clone, Deserialize)]
pub struct AdbCommandRequest {
    pub action: String,
    #[serde(default = "default_host")]
    pub host: String,
    #[serde(default = "default_port")]
    pub port: u16,
    #[serde(default)]
    pub serial: String,
    #[serde(default)]
    pub target: String,
    #[serde(default)]
    pub command: String,
    #[serde(default = "default_lines")]
    pub lines: u32,
    #[serde(default)]
    pub filter: String,
    #[serde(default = "default_timeout_ms")]
    pub timeout_ms: u64,
    #[serde(default = "default_max_bytes")]
    pub max_bytes: usize,
}

fn default_host() -> String {
    DEFAULT_HOST.to_string()
}

fn default_port() -> u16 {
    DEFAULT_PORT
}

fn default_lines() -> u32 {
    120
}

fn default_timeout_ms() -> u64 {
    6000
}

fn default_max_bytes() -> usize {
    DEFAULT_MAX_OUTPUT_BYTES
}

#[derive(Debug, Clone, Serialize)]
pub struct AdbCommandResponse {
    pub ok: bool,
    pub output: String,
    pub devices: Vec<AdbDeviceInfo>,
    pub duration_ms: u64,
    #[serde(skip_serializing_if = "Option::is_none")]
    pub error: Option<String>,
}

impl AdbCommandResponse {
    fn err(start: Instant, msg: impl Into<String>) -> Self {
        Self {
            ok: false,
            output: String::new(),
            devices: Vec::new(),
            duration_ms: start.elapsed().as_millis() as u64,
            error: Some(msg.into()),
        }
    }
}

fn connect_adb(host: &str, port: u16, timeout_ms: u64) -> Result<TcpStream, String> {
    let addr_str = format!("{}:{}", if host.is_empty() { DEFAULT_HOST } else { host }, port);
    let addr: SocketAddr = addr_str
        .parse()
        .map_err(|e| format!("Invalid ADB server address '{addr_str}': {e}"))?;
    let timeout = Duration::from_millis(timeout_ms.clamp(250, 30_000));
    let stream = TcpStream::connect_timeout(&addr, timeout)
        .map_err(|e| format!("Cannot connect to ADB server at {addr_str}: {e}"))?;
    let _ = stream.set_nodelay(true);
    let _ = stream.set_read_timeout(Some(timeout));
    let _ = stream.set_write_timeout(Some(timeout));
    Ok(stream)
}

fn send_adb_msg(stream: &mut TcpStream, msg: &str) -> Result<(), String> {
    let len = msg.len();
    if len > 0xFFFF {
        return Err("ADB smart-socket message exceeds 64KB".into());
    }
    let header = format!("{len:04x}");
    stream
        .write_all(header.as_bytes())
        .and_then(|_| stream.write_all(msg.as_bytes()))
        .and_then(|_| stream.flush())
        .map_err(|e| format!("ADB write failed: {e}"))
}

fn read_exact_bytes(stream: &mut TcpStream, len: usize) -> Result<Vec<u8>, String> {
    let mut buf = vec![0u8; len];
    stream
        .read_exact(&mut buf)
        .map_err(|e| format!("ADB read failed: {e}"))?;
    Ok(buf)
}

fn read_length_prefixed(stream: &mut TcpStream) -> Result<String, String> {
    let len_bytes = read_exact_bytes(stream, 4)?;
    let len_str = std::str::from_utf8(&len_bytes)
        .map_err(|_| "Invalid hex length from ADB server".to_string())?;
    let len = usize::from_str_radix(len_str, 16)
        .map_err(|_| format!("Invalid hex length '{len_str}' from ADB server"))?;
    if len == 0 {
        return Ok(String::new());
    }
    if len > 4 * 1024 * 1024 {
        return Err(format!("ADB payload too large: {len} bytes"));
    }
    let payload = read_exact_bytes(stream, len)?;
    Ok(String::from_utf8_lossy(&payload).into_owned())
}

fn read_adb_status(stream: &mut TcpStream) -> Result<(), String> {
    let status = read_exact_bytes(stream, 4)?;
    match &status[..] {
        b"OKAY" => Ok(()),
        b"FAIL" => {
            let msg = read_length_prefixed(stream).unwrap_or_else(|_| "unknown error".into());
            Err(format!("ADB error: {msg}"))
        }
        other => Err(format!(
            "Unexpected ADB status: {}",
            String::from_utf8_lossy(other)
        )),
    }
}

fn read_to_eof_capped(stream: &mut TcpStream, max_bytes: usize) -> Result<Vec<u8>, String> {
    let cap = max_bytes.max(1024);
    let mut out = Vec::with_capacity(cap.min(64 * 1024));
    let mut chunk = [0u8; 32 * 1024];
    loop {
        match stream.read(&mut chunk) {
            Ok(0) => break,
            Ok(n) => {
                let remain = cap.saturating_sub(out.len());
                if remain == 0 {
                    break;
                }
                let take = n.min(remain);
                out.extend_from_slice(&chunk[..take]);
                if take < n {
                    break;
                }
            }
            Err(ref e) if e.kind() == ErrorKind::Interrupted => continue,
            Err(ref e)
                if (e.kind() == ErrorKind::WouldBlock || e.kind() == ErrorKind::TimedOut)
                    && !out.is_empty() =>
            {
                break;
            }
            Err(e) => {
                if out.is_empty() {
                    return Err(format!("ADB stream read failed: {e}"));
                }
                break;
            }
        }
    }
    Ok(out)
}

fn select_transport(stream: &mut TcpStream, serial: &str) -> Result<(), String> {
    let clean = serial.trim();
    if clean.is_empty() {
        send_adb_msg(stream, "host:transport-any")?;
    } else {
        send_adb_msg(stream, &format!("host:transport:{clean}"))?;
    }
    read_adb_status(stream)
}

pub fn parse_devices_l(raw: &str) -> Vec<AdbDeviceInfo> {
    let mut devices = Vec::new();
    for line in raw.lines() {
        let trimmed = line.trim();
        if trimmed.is_empty()
            || trimmed.starts_with("List of devices")
            || trimmed.starts_with("* daemon")
        {
            continue;
        }
        let parts: Vec<&str> = trimmed.split_whitespace().collect();
        if parts.len() < 2 {
            continue;
        }
        let id = parts[0].to_string();
        let status = parts[1].to_string();
        if status != "device"
            && status != "offline"
            && status != "unauthorized"
            && status != "authorizing"
            && status != "recovery"
            && status != "sideload"
        {
            continue;
        }
        let mut model = String::new();
        let mut product = String::new();
        let mut device = String::new();
        let mut transport_id = None;
        let mut usb = id.starts_with("127.0.0.1:") || id.starts_with("localhost:");

        for part in &parts[2..] {
            if let Some(v) = part.strip_prefix("model:") {
                model = v.to_string();
            } else if let Some(v) = part.strip_prefix("product:") {
                product = v.to_string();
            } else if let Some(v) = part.strip_prefix("device:") {
                device = v.to_string();
            } else if let Some(v) = part.strip_prefix("transport_id:") {
                transport_id = Some(v.to_string());
            } else if part.starts_with("usb:") {
                usb = true;
            }
        }
        if !usb && !id.contains(':') && !id.starts_with("emulator-") {
            usb = true;
        }

        devices.push(AdbDeviceInfo {
            id,
            status,
            model,
            product,
            device,
            transport_id,
            usb,
        });
    }
    devices
}

fn exec_shell_raw(
    host: &str,
    port: u16,
    serial: &str,
    command: &str,
    timeout_ms: u64,
    max_bytes: usize,
) -> Result<Vec<u8>, String> {
    let mut stream = connect_adb(host, port, timeout_ms)?;
    select_transport(&mut stream, serial)?;
    send_adb_msg(&mut stream, &format!("exec:{command}"))?;
    if read_adb_status(&mut stream).is_ok() {
        return read_to_eof_capped(&mut stream, max_bytes);
    }

    // Fallback to legacy `shell:` service on older adbd builds
    let mut fallback = connect_adb(host, port, timeout_ms)?;
    select_transport(&mut fallback, serial)?;
    send_adb_msg(&mut fallback, &format!("shell:{command}"))?;
    read_adb_status(&mut fallback)?;
    read_to_eof_capped(&mut fallback, max_bytes)
}

fn normalize_crlf_png(raw: Vec<u8>) -> Vec<u8> {
    if raw.starts_with(&PNG_SIGNATURE) {
        return raw;
    }
    if raw.len() >= 9 && raw[0] == 0x89 && raw[1] == b'P' && raw[2] == b'N' && raw[3] == b'G' {
        let mut out = Vec::with_capacity(raw.len());
        let mut i = 0;
        while i < raw.len() {
            if i + 1 < raw.len() && raw[i] == 0x0D && raw[i + 1] == 0x0A {
                out.push(0x0A);
                i += 2;
            } else {
                out.push(raw[i]);
                i += 1;
            }
        }
        return out;
    }
    raw
}

pub fn run_adb_screencap_png(
    host: &str,
    port: u16,
    serial: &str,
    timeout_ms: u64,
) -> Result<Vec<u8>, String> {
    let raw = exec_shell_raw(
        host,
        port,
        serial,
        "screencap -p",
        timeout_ms,
        MAX_SCREENCAP_BYTES,
    )?;
    if raw.starts_with(&PNG_SIGNATURE) {
        return Ok(raw);
    }
    let normalized = normalize_crlf_png(raw);
    if normalized.starts_with(&PNG_SIGNATURE) {
        return Ok(normalized);
    }
    Err("ADB screencap did not return a valid PNG stream".into())
}

pub fn run_adb_command(req: AdbCommandRequest) -> AdbCommandResponse {
    let start = Instant::now();
    let host = if req.host.trim().is_empty() {
        DEFAULT_HOST
    } else {
        req.host.trim()
    };
    let port = if req.port == 0 { DEFAULT_PORT } else { req.port };
    let timeout_ms = if req.timeout_ms == 0 {
        default_timeout_ms()
    } else {
        req.timeout_ms
    };
    let max_bytes = if req.max_bytes == 0 {
        DEFAULT_MAX_OUTPUT_BYTES
    } else {
        req.max_bytes
    };

    match req.action.trim() {
        "devices" => {
            let res = (|| -> Result<(String, Vec<AdbDeviceInfo>), String> {
                let mut stream = connect_adb(host, port, timeout_ms)?;
                send_adb_msg(&mut stream, "host:devices-l")?;
                read_adb_status(&mut stream)?;
                let raw = read_length_prefixed(&mut stream)?;
                let devs = parse_devices_l(&raw);
                Ok((raw, devs))
            })();
            match res {
                Ok((raw, devs)) => AdbCommandResponse {
                    ok: true,
                    output: raw,
                    devices: devs,
                    duration_ms: start.elapsed().as_millis() as u64,
                    error: None,
                },
                Err(e) => AdbCommandResponse::err(start, e),
            }
        }
        "connect" | "disconnect" => {
            let target = req.target.trim();
            if target.is_empty() {
                return AdbCommandResponse::err(start, "target address is required");
            }
            let cmd = format!("host:{}:{target}", req.action.trim());
            let res = (|| -> Result<String, String> {
                let mut stream = connect_adb(host, port, timeout_ms)?;
                send_adb_msg(&mut stream, &cmd)?;
                read_adb_status(&mut stream)?;
                read_length_prefixed(&mut stream)
            })();
            match res {
                Ok(out) => AdbCommandResponse {
                    ok: true,
                    output: out,
                    devices: Vec::new(),
                    duration_ms: start.elapsed().as_millis() as u64,
                    error: None,
                },
                Err(e) => AdbCommandResponse::err(start, e),
            }
        }
        "kill" => {
            let res = (|| -> Result<(), String> {
                let mut stream = connect_adb(host, port, timeout_ms)?;
                send_adb_msg(&mut stream, "host:kill")?;
                read_adb_status(&mut stream)
            })();
            match res {
                Ok(()) => AdbCommandResponse {
                    ok: true,
                    output: "killed".into(),
                    devices: Vec::new(),
                    duration_ms: start.elapsed().as_millis() as u64,
                    error: None,
                },
                Err(e) => AdbCommandResponse::err(start, e),
            }
        }
        "shell" => {
            let cmd = req.command.trim();
            if cmd.is_empty() {
                return AdbCommandResponse::err(start, "command is required");
            }
            match exec_shell_raw(host, port, &req.serial, cmd, timeout_ms, max_bytes) {
                Ok(bytes) => AdbCommandResponse {
                    ok: true,
                    output: String::from_utf8_lossy(&bytes).into_owned(),
                    devices: Vec::new(),
                    duration_ms: start.elapsed().as_millis() as u64,
                    error: None,
                },
                Err(e) => AdbCommandResponse::err(start, e),
            }
        }
        "logcat" => {
            let lines = req.lines.clamp(10, 2000);
            let filter = req.filter.trim();
            let cmd = if filter.is_empty() || filter == "ALL" {
                format!("logcat -d -t {lines} -v threadtime")
            } else {
                format!("logcat -d -t {lines} -v threadtime {filter}")
            };
            match exec_shell_raw(host, port, &req.serial, &cmd, timeout_ms, max_bytes) {
                Ok(bytes) => AdbCommandResponse {
                    ok: true,
                    output: String::from_utf8_lossy(&bytes).into_owned(),
                    devices: Vec::new(),
                    duration_ms: start.elapsed().as_millis() as u64,
                    error: None,
                },
                Err(e) => AdbCommandResponse::err(start, e),
            }
        }
        "ui_dump" => {
            let cmd = "uiautomator dump /data/local/tmp/q_ui.xml >/dev/null 2>&1 && cat /data/local/tmp/q_ui.xml; rm -f /data/local/tmp/q_ui.xml 2>/dev/null";
            match exec_shell_raw(host, port, &req.serial, cmd, timeout_ms, 2 * 1024 * 1024) {
                Ok(bytes) => AdbCommandResponse {
                    ok: true,
                    output: String::from_utf8_lossy(&bytes).into_owned(),
                    devices: Vec::new(),
                    duration_ms: start.elapsed().as_millis() as u64,
                    error: None,
                },
                Err(e) => AdbCommandResponse::err(start, e),
            }
        }
        "device_info" => {
            let cmd = "echo V=$(getprop ro.build.version.release); echo M=$(getprop ro.product.model); echo S=$(wm size 2>/dev/null | tail -n 1); echo B=$(dumpsys battery 2>/dev/null | awk '/level:/{print $2; exit}')";
            match exec_shell_raw(host, port, &req.serial, cmd, timeout_ms, 16 * 1024) {
                Ok(bytes) => AdbCommandResponse {
                    ok: true,
                    output: String::from_utf8_lossy(&bytes).into_owned(),
                    devices: Vec::new(),
                    duration_ms: start.elapsed().as_millis() as u64,
                    error: None,
                },
                Err(e) => AdbCommandResponse::err(start, e),
            }
        }
        other => AdbCommandResponse::err(start, format!("Unknown ADB action: {other}")),
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    use std::net::TcpListener;
    use std::thread;

    fn read_msg(s: &mut TcpStream) -> String {
        let mut h = [0u8; 4];
        s.read_exact(&mut h).unwrap();
        let len = usize::from_str_radix(std::str::from_utf8(&h).unwrap(), 16).unwrap();
        let mut b = vec![0u8; len];
        s.read_exact(&mut b).unwrap();
        String::from_utf8(b).unwrap()
    }

    fn write_prefixed(s: &mut TcpStream, body: &str) {
        s.write_all(b"OKAY").unwrap();
        s.write_all(format!("{:04x}{}", body.len(), body).as_bytes())
            .unwrap();
        s.flush().unwrap();
    }

    #[test]
    fn test_mock_adb_server_end_to_end() {
        let listener = TcpListener::bind("127.0.0.1:0").unwrap();
        let port = listener.local_addr().unwrap().port();

        let handle = thread::spawn(move || {
            for _ in 0..4 {
                let (mut sock, _) = listener.accept().unwrap();
                let msg = read_msg(&mut sock);
                if msg == "host:devices-l" {
                    write_prefixed(
                        &mut sock,
                        "127.0.0.1:15555 device product:mi model:Redmi_Note device:sweet transport_id:1\n",
                    );
                } else if msg.starts_with("host:connect:") {
                    write_prefixed(&mut sock, "connected to 127.0.0.1:15555");
                } else if msg.starts_with("host:transport:") {
                    sock.write_all(b"OKAY").unwrap();
                    let next = read_msg(&mut sock);
                    if next == "exec:screencap -p" {
                        sock.write_all(b"OKAY").unwrap();
                        let mut png = PNG_SIGNATURE.to_vec();
                        png.extend_from_slice(&[0, 0, 0, 13, b'I', b'H', b'D', b'R']);
                        sock.write_all(&png).unwrap();
                        sock.flush().unwrap();
                    } else if next.starts_with("exec:input ") {
                        sock.write_all(b"OKAY").unwrap();
                        sock.write_all(b"tap-ok").unwrap();
                        sock.flush().unwrap();
                    } else {
                        sock.write_all(b"FAIL0004nope").unwrap();
                    }
                }
            }
        });

        let devs = run_adb_command(AdbCommandRequest {
            action: "devices".into(),
            host: "127.0.0.1".into(),
            port,
            serial: String::new(),
            target: String::new(),
            command: String::new(),
            lines: 120,
            filter: String::new(),
            timeout_ms: 2000,
            max_bytes: 65536,
        });
        assert!(devs.ok, "devices failed: {:?}", devs.error);
        assert_eq!(devs.devices.len(), 1);
        assert_eq!(devs.devices[0].model, "Redmi_Note");
        assert!(devs.devices[0].usb);

        let conn = run_adb_command(AdbCommandRequest {
            action: "connect".into(),
            host: "127.0.0.1".into(),
            port,
            serial: String::new(),
            target: "127.0.0.1:15555".into(),
            command: String::new(),
            lines: 120,
            filter: String::new(),
            timeout_ms: 2000,
            max_bytes: 65536,
        });
        assert!(conn.ok);
        assert!(conn.output.contains("connected"));

        let tap = run_adb_command(AdbCommandRequest {
            action: "shell".into(),
            host: "127.0.0.1".into(),
            port,
            serial: "127.0.0.1:15555".into(),
            target: String::new(),
            command: "input tap 10 20".into(),
            lines: 120,
            filter: String::new(),
            timeout_ms: 2000,
            max_bytes: 65536,
        });
        assert!(tap.ok);
        assert_eq!(tap.output, "tap-ok");

        let png = run_adb_screencap_png("127.0.0.1", port, "127.0.0.1:15555", 2000).unwrap();
        assert!(png.starts_with(&PNG_SIGNATURE));
        handle.join().unwrap();
    }
}
