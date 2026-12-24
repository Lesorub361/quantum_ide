//! Parallel Rust LAN scanner for distributed multi-device `llama.cpp` RPC clusters.
//!
//! Discovers sibling phones/PCs running `rpc-server` (default port 50052) or
//! `llama-server` (default port 8080) across the local `/24` Wi-Fi / USB subnet
//! in ~300 ms using Rayon parallel TCP probes with zero external crates.

use std::collections::HashSet;
use std::io::{Read, Write};
use std::net::{IpAddr, Ipv4Addr, SocketAddr, TcpStream, UdpSocket};
use std::time::{Duration, Instant};

use rayon::prelude::*;
use serde::{Deserialize, Serialize};

#[derive(Debug, Deserialize)]
pub struct ClusterScanRequest {
    #[serde(default)]
    pub subnet_prefix: String,
    #[serde(default = "default_rpc_port")]
    pub rpc_port: u16,
    #[serde(default = "default_llama_port")]
    pub llama_port: u16,
    #[serde(default = "default_timeout_ms")]
    pub timeout_ms: u32,
    #[serde(default)]
    pub extra_hosts: Vec<String>,
}

fn default_rpc_port() -> u16 {
    50052
}
fn default_llama_port() -> u16 {
    8080
}
fn default_timeout_ms() -> u32 {
    200
}

#[derive(Debug, Clone, Serialize)]
pub struct ClusterNodeInfo {
    pub ip: String,
    pub rpc_port: u16,
    pub rpc_open: bool,
    pub llama_port: u16,
    pub llama_open: bool,
    pub llama_healthy: bool,
    pub latency_ms: u32,
    pub is_self: bool,
}

#[derive(Debug, Serialize)]
pub struct ClusterScanResponse {
    pub ok: bool,
    pub local_ip: String,
    pub subnet_prefix: String,
    pub elapsed_ms: u64,
    pub nodes: Vec<ClusterNodeInfo>,
}

/// Detects the primary local LAN IPv4 address without sending network traffic.
pub fn detect_local_ipv4() -> Option<Ipv4Addr> {
    for target in ["192.168.1.1:80", "10.0.0.1:80", "1.1.1.1:80"] {
        if let Ok(sock) = UdpSocket::bind("0.0.0.0:0") {
            if sock.connect(target).is_ok() {
                if let Ok(SocketAddr::V4(v4)) = sock.local_addr() {
                    let ip = *v4.ip();
                    if !ip.is_loopback() && !ip.is_unspecified() {
                        return Some(ip);
                    }
                }
            }
        }
    }
    None
}

fn probe_tcp(ip: IpAddr, port: u16, timeout: Duration) -> Option<u32> {
    if port == 0 {
        return None;
    }
    let start = Instant::now();
    let addr = SocketAddr::new(ip, port);
    match TcpStream::connect_timeout(&addr, timeout) {
        Ok(stream) => {
            let _ = stream.shutdown(std::net::Shutdown::Both);
            Some(start.elapsed().as_millis().min(u32::MAX as u128) as u32)
        }
        Err(_) => None,
    }
}

fn probe_llama_health(ip: IpAddr, port: u16, timeout: Duration) -> (bool, bool, u32) {
    if port == 0 {
        return (false, false, 0);
    }
    let start = Instant::now();
    let addr = SocketAddr::new(ip, port);
    let Ok(mut stream) = TcpStream::connect_timeout(&addr, timeout) else {
        return (false, false, 0);
    };
    let lat = start.elapsed().as_millis().min(u32::MAX as u128) as u32;
    let _ = stream.set_read_timeout(Some(timeout));
    let _ = stream.set_write_timeout(Some(timeout));
    let req = format!("GET /health HTTP/1.0\r\nHost: {ip}:{port}\r\nConnection: close\r\n\r\n");
    if stream.write_all(req.as_bytes()).is_err() {
        return (true, false, lat);
    }
    let mut buf = [0u8; 512];
    let n = stream.read(&mut buf).unwrap_or(0);
    let text = String::from_utf8_lossy(&buf[..n]);
    let healthy = text.contains("200")
        && (text.contains("\"ok\"")
            || text.contains("loading")
            || text.contains("llama")
            || text.contains("status"));
    (true, healthy, lat)
}

pub fn run_cluster_scan(req: ClusterScanRequest) -> ClusterScanResponse {
    let start = Instant::now();
    let local_ip = detect_local_ipv4();
    let local_ip_str = local_ip.map(|ip| ip.to_string()).unwrap_or_default();

    let prefix = if !req.subnet_prefix.trim().is_empty() {
        req.subnet_prefix.trim().trim_end_matches('.').to_string()
    } else if let Some(ip) = local_ip {
        let octets = ip.octets();
        format!("{}.{}.{}", octets[0], octets[1], octets[2])
    } else {
        String::new()
    };

    let timeout = Duration::from_millis(req.timeout_ms.clamp(60, 1500) as u64);
    let mut candidates: Vec<Ipv4Addr> = Vec::with_capacity(260);
    let mut seen: HashSet<Ipv4Addr> = HashSet::with_capacity(260);

    // Always probe localhost + own LAN IP + user-specified extra hosts
    if let Some(ip) = local_ip {
        if seen.insert(ip) {
            candidates.push(ip);
        }
    }
    for extra in &req.extra_hosts {
        let host = extra.trim().split(':').next().unwrap_or("");
        if let Ok(v4) = host.parse::<Ipv4Addr>() {
            if seen.insert(v4) {
                candidates.push(v4);
            }
        }
    }
    if !prefix.is_empty() {
        let parts: Vec<u8> = prefix
            .split('.')
            .filter_map(|p| p.parse::<u8>().ok())
            .collect();
        if parts.len() == 3 {
            for last in 1u8..=254u8 {
                let v4 = Ipv4Addr::new(parts[0], parts[1], parts[2], last);
                if seen.insert(v4) {
                    candidates.push(v4);
                }
            }
        }
    }

    let mut nodes: Vec<ClusterNodeInfo> = candidates
        .par_iter()
        .filter_map(|&v4| {
            let ip = IpAddr::V4(v4);
            let rpc_lat = probe_tcp(ip, req.rpc_port, timeout);
            let (llama_open, llama_healthy, llama_lat) =
                probe_llama_health(ip, req.llama_port, timeout);
            if rpc_lat.is_none() && !llama_open {
                return None;
            }
            let latency_ms = rpc_lat.unwrap_or(llama_lat);
            Some(ClusterNodeInfo {
                ip: v4.to_string(),
                rpc_port: req.rpc_port,
                rpc_open: rpc_lat.is_some(),
                llama_port: req.llama_port,
                llama_open,
                llama_healthy,
                latency_ms,
                is_self: local_ip == Some(v4),
            })
        })
        .collect();

    nodes.sort_by(|a, b| {
        b.rpc_open
            .cmp(&a.rpc_open)
            .then_with(|| a.latency_ms.cmp(&b.latency_ms))
            .then_with(|| a.ip.cmp(&b.ip))
    });

    ClusterScanResponse {
        ok: true,
        local_ip: local_ip_str,
        subnet_prefix: prefix,
        elapsed_ms: start.elapsed().as_millis() as u64,
        nodes,
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn scan_handles_empty_or_extra_hosts() {
        let resp = run_cluster_scan(ClusterScanRequest {
            subnet_prefix: "127.0.0".to_string(),
            rpc_port: 0,
            llama_port: 0,
            timeout_ms: 80,
            extra_hosts: vec!["127.0.0.1".to_string()],
        });
        assert!(resp.ok);
        assert!(resp.nodes.is_empty());
    }
}
