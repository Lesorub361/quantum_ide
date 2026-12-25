//! Native Linux/Android system & process telemetry scanner (`/proc` + `/sys`).
//!
//! Replaces slow Dart `Process.run('ps', ...)` polling with direct zero-spawn
//! `/proc` scanning (~1-2 ms) and persistent CPU delta tracking in Rust.

use serde::Serialize;

#[derive(Debug, Clone, Serialize)]
pub struct SysProcessInfo {
    pub pid: u32,
    pub ppid: u32,
    pub name: String,
    pub description: String,
    pub category: String,
    pub cpu_percent: f64,
    pub rss_bytes: u64,
    pub threads: u32,
    pub state: String,
    pub command: String,
    pub is_self: bool,
}

#[derive(Debug, Clone, Serialize)]
pub struct SysmonSnapshot {
    pub ok: bool,
    pub supported: bool,
    pub self_pid: u32,
    pub cpu_percent: f64,
    pub cpu_cores: u32,
    pub cpu_freq_mhz: u32,
    pub temp_celsius: f64,
    pub mem_total_kb: u64,
    pub mem_available_kb: u64,
    pub mem_used_kb: u64,
    pub swap_total_kb: u64,
    pub swap_used_kb: u64,
    pub uptime_secs: u64,
    pub self_rss_bytes: u64,
    pub self_cpu_percent: f64,
    pub builder_rss_bytes: u64,
    pub builder_cpu_percent: f64,
    pub total_processes: u32,
    pub total_threads: u32,
    pub processes: Vec<SysProcessInfo>,
}

#[allow(dead_code)]
fn classify_process(
    pid: u32,
    self_pid: u32,
    comm: &str,
    cmdline: &str,
) -> (String, String, String, bool) {
    if pid == self_pid {
        return (
            "Quantum IDE".to_string(),
            "Основной процесс среды разработки (Flutter + Rust Core)".to_string(),
            "IDE".to_string(),
            false,
        );
    }

    let trimmed = cmdline.trim();
    let effective = if trimmed.is_empty() { comm } else { trimmed };
    let first_tok = effective.split_whitespace().next().unwrap_or(comm);
    let exe = first_tok.rsplit('/').next().unwrap_or(comm).to_lowercase();
    let lower = effective.to_lowercase();

    if exe.contains("proot") || lower.starts_with("proot ") {
        let cwd_label = effective
            .split_whitespace()
            .find_map(|tok| tok.strip_prefix("--cwd="))
            .map(|cwd| {
                let trimmed_cwd = cwd.trim_end_matches('/');
                if trimmed_cwd.is_empty() || trimmed_cwd == "/root" {
                    "~".to_string()
                } else {
                    trimmed_cwd
                        .rsplit('/')
                        .next()
                        .unwrap_or(trimmed_cwd)
                        .to_string()
                }
            })
            .unwrap_or_else(|| "~".to_string());
        let is_shell = lower.contains("--rcfile")
            || lower.contains(" -i")
            || (!lower.contains(" -c ") && !lower.contains("gradle") && !lower.contains("flutter"));
        let role = if is_shell {
            "терминал"
        } else if lower.contains("gradle") || lower.contains("flutter") {
            "сборка"
        } else {
            "команда"
        };
        return (
            format!("PRoot · {cwd_label} ({role})"),
            format!("Linux-песочница · cwd={cwd_label}"),
            "Песочница".to_string(),
            true,
        );
    }
    if exe == "sh" || exe == "bash" || exe == "zsh" || exe == "dash" || exe == "ash" {
        if let Some(pos) = effective.find(" -c ") {
            let cmd_preview: String = effective[pos + 4..]
                .trim()
                .trim_matches('"')
                .trim_matches('\'')
                .chars()
                .take(28)
                .collect();
            let short = if cmd_preview.is_empty() {
                exe.clone()
            } else {
                cmd_preview
            };
            return (
                format!("Скрипт: {short}"),
                format!("Команда {exe} -c"),
                "Терминал".to_string(),
                false,
            );
        }
        let is_interactive_shell = effective.split_whitespace().count() == 1
            || lower.contains("--rcfile")
            || lower.contains(" -i")
            || lower.contains(" --login")
            || lower.ends_with(" -l");
        if is_interactive_shell {
            return (
                format!("Терминал ({exe} · #{pid})"),
                format!("Интерактивная оболочка {exe}"),
                "Терминал".to_string(),
                false,
            );
        }
    }
    if lower.contains("gradledaemon")
        || lower.contains("gradlew")
        || lower.contains("gradle-launcher")
    {
        return (
            "Gradle Daemon".to_string(),
            "Фоновый сборщик APK и пакетов Gradle".to_string(),
            "Сборка".to_string(),
            true,
        );
    }
    if lower.contains("kotlincompiledaemon") || lower.contains("kotlinc") {
        return (
            "Kotlin Compiler Daemon".to_string(),
            "Компилятор Kotlin для сборки Android".to_string(),
            "Компилятор".to_string(),
            true,
        );
    }
    if lower.contains("analysis_server")
        || (lower.contains("dart") && lower.contains("analysis"))
        || lower.contains("rust-analyzer")
        || lower.contains("pyright")
        || lower.contains("typescript-language-server")
        || lower.contains("clangd")
    {
        return (
            if lower.contains("rust-analyzer") {
                "rust-analyzer LSP".to_string()
            } else if lower.contains("clangd") {
                "clangd LSP".to_string()
            } else {
                "Dart Analysis Server".to_string()
            },
            "Анализатор кода, автодополнение и диагностика LSP".to_string(),
            "Языковой сервер".to_string(),
            false,
        );
    }
    if lower.contains("flutter_tools") || (lower.contains("flutter") && lower.contains("build")) {
        return (
            "Flutter Build Tool".to_string(),
            "Утилита сборки и упаковки Flutter".to_string(),
            "Сборка".to_string(),
            true,
        );
    }
    if lower.contains("rpc-server") {
        return (
            "AI Cluster RPC Node".to_string(),
            "Узел распределённого кластера llama.cpp (CPU/GPU/RAM)".to_string(),
            "ИИ / Нейросеть".to_string(),
            false,
        );
    }
    if lower.contains("llama-server")
        || lower.contains("llama-cli")
        || lower.contains("llama")
        || lower.contains("ollama")
    {
        return (
            "Local AI Inference (Llama)".to_string(),
            "Локальная нейросеть / сервер llama.cpp".to_string(),
            "ИИ / Нейросеть".to_string(),
            false,
        );
    }
    if lower.contains("antigravity") || exe == "agy" {
        return (
            "Antigravity CLI Agent".to_string(),
            "Автономный агент Antigravity CLI".to_string(),
            "ИИ / Агент".to_string(),
            false,
        );
    }
    if lower.contains("claude") {
        return (
            "Claude Code CLI".to_string(),
            "Автономный агент Claude Code".to_string(),
            "ИИ / Агент".to_string(),
            false,
        );
    }
    if exe == "dsh" || lower.contains("deepseek") {
        return (
            "DeepSeek Harness CLI".to_string(),
            "Автономный агент DeepSeek Harness".to_string(),
            "ИИ / Агент".to_string(),
            false,
        );
    }
    if lower.contains("aapt2")
        || lower.contains("zipalign")
        || lower.contains("apksigner")
        || lower.contains("d8.jar")
    {
        return (
            "AAPT2 / Packaging Tool".to_string(),
            "Упаковщик ресурсов и байткода Android APK".to_string(),
            "Упаковка".to_string(),
            true,
        );
    }
    if lower.contains("rustc")
        || lower.contains("cargo")
        || lower.contains("clang")
        || lower.contains("gcc")
        || lower.contains("ninja")
        || lower.contains("cmake")
        || lower.contains("lld")
    {
        return (
            format!("Compiler ({exe})"),
            "Нативный компилятор Rust / C / C++ / NDK".to_string(),
            "Компилятор".to_string(),
            true,
        );
    }
    if lower.contains("java") || lower.contains("openjdk") {
        return (
            "Java Virtual Machine (JVM)".to_string(),
            "Среда исполнения Java (Gradle / Android SDK)".to_string(),
            "Среда выполнения".to_string(),
            true,
        );
    }
    if exe == "node" || lower.contains("npm") || lower.contains("npx") || exe == "bun" {
        return (
            "Node.js / JS Runtime".to_string(),
            "Среда исполнения JavaScript / TypeScript".to_string(),
            "Среда выполнения".to_string(),
            false,
        );
    }
    if exe.starts_with("python") {
        return (
            "Python Runtime".to_string(),
            "Интерпретатор Python".to_string(),
            "Среда выполнения".to_string(),
            false,
        );
    }
    if exe == "adb" || lower.contains("adbd") {
        return (
            "ADB Bridge".to_string(),
            "Отладка и трансляция Android устройств".to_string(),
            "IDE".to_string(),
            false,
        );
    }

    let clean_name = if exe.is_empty() {
        comm.to_string()
    } else {
        exe
    };
    (
        clean_name.clone(),
        format!("Системный процесс: {clean_name}"),
        "Процесс".to_string(),
        false,
    )
}

#[cfg(any(target_os = "linux", target_os = "android"))]
mod imp {
    use super::*;
    use std::collections::HashMap;
    use std::fs;
    use std::sync::{Mutex, OnceLock};
    use std::time::Instant;

    struct PrevState {
        total_cpu: u64,
        idle_cpu: u64,
        last_at: Option<Instant>,
        proc_ticks: HashMap<u32, u64>,
    }

    static PREV_STATE: OnceLock<Mutex<PrevState>> = OnceLock::new();

    fn prev_state() -> &'static Mutex<PrevState> {
        PREV_STATE.get_or_init(|| {
            Mutex::new(PrevState {
                total_cpu: 0,
                idle_cpu: 0,
                last_at: None,
                proc_ticks: HashMap::new(),
            })
        })
    }

    fn read_total_cpu() -> Option<(u64, u64, u32)> {
        let raw = fs::read_to_string("/proc/stat").ok()?;
        let mut total = 0u64;
        let mut idle = 0u64;
        let mut cores = 0u32;
        for line in raw.lines() {
            if line.starts_with("cpu ") {
                let nums: Vec<u64> = line
                    .split_whitespace()
                    .skip(1)
                    .filter_map(|t| t.parse::<u64>().ok())
                    .collect();
                if nums.len() >= 4 {
                    total = nums.iter().copied().sum();
                    idle = nums[3].saturating_add(nums.get(4).copied().unwrap_or(0));
                }
            } else if let Some(rest) = line.strip_prefix("cpu") {
                if rest.chars().next().is_some_and(|c| c.is_ascii_digit()) {
                    cores += 1;
                }
            }
        }
        Some((total, idle, cores.max(1)))
    }

    fn read_meminfo() -> (u64, u64, u64, u64) {
        let Ok(raw) = fs::read_to_string("/proc/meminfo") else {
            return (0, 0, 0, 0);
        };
        let mut total = 0u64;
        let mut avail = 0u64;
        let mut free = 0u64;
        let mut buffers = 0u64;
        let mut cached = 0u64;
        let mut swap_total = 0u64;
        let mut swap_free = 0u64;
        for line in raw.lines() {
            let mut parts = line.split_whitespace();
            let Some(key) = parts.next() else { continue };
            let val = parts.next().and_then(|v| v.parse::<u64>().ok()).unwrap_or(0);
            match key {
                "MemTotal:" => total = val,
                "MemAvailable:" => avail = val,
                "MemFree:" => free = val,
                "Buffers:" => buffers = val,
                "Cached:" => cached = val,
                "SwapTotal:" => swap_total = val,
                "SwapFree:" => swap_free = val,
                _ => {}
            }
        }
        if avail == 0 {
            avail = free.saturating_add(buffers).saturating_add(cached);
        }
        (total, avail, swap_total, swap_total.saturating_sub(swap_free))
    }

    fn read_uptime_secs() -> u64 {
        let from_proc = fs::read_to_string("/proc/uptime")
            .ok()
            .and_then(|s| s.split_whitespace().next()?.parse::<f64>().ok())
            .map(|v| v.max(0.0) as u64)
            .unwrap_or(0);
        if from_proc > 0 {
            return from_proc;
        }
        // Android 10+ SELinux can block /proc/uptime; CLOCK_BOOTTIME (7) works without permissions.
        #[repr(C)]
        struct Timespec {
            tv_sec: std::os::raw::c_long,
            tv_nsec: std::os::raw::c_long,
        }
        extern "C" {
            fn clock_gettime(clk_id: std::os::raw::c_int, tp: *mut Timespec) -> std::os::raw::c_int;
        }
        const CLOCK_BOOTTIME: std::os::raw::c_int = 7;
        let mut ts = Timespec {
            tv_sec: 0,
            tv_nsec: 0,
        };
        // Safety: `ts` is a valid writable Timespec matching the platform ABI.
        let rc = unsafe { clock_gettime(CLOCK_BOOTTIME, &mut ts) };
        if rc == 0 && ts.tv_sec > 0 {
            ts.tv_sec as u64
        } else {
            0
        }
    }

    pub(super) fn parse_cpu_list(raw: &str) -> u32 {
        let mut count = 0u32;
        for part in raw.trim().split(',') {
            let p = part.trim();
            if p.is_empty() {
                continue;
            }
            if let Some((a, b)) = p.split_once('-') {
                if let (Ok(lo), Ok(hi)) = (a.trim().parse::<u32>(), b.trim().parse::<u32>()) {
                    if hi >= lo {
                        count = count.saturating_add(hi - lo + 1);
                    }
                }
            } else if p.parse::<u32>().is_ok() {
                count = count.saturating_add(1);
            }
        }
        count
    }

    fn read_present_cores(fallback: u32) -> u32 {
        for path in [
            "/sys/devices/system/cpu/present",
            "/sys/devices/system/cpu/possible",
        ] {
            if let Ok(raw) = fs::read_to_string(path) {
                let n = parse_cpu_list(&raw);
                if n > 0 {
                    return n;
                }
            }
        }
        fallback.max(1)
    }

    fn read_peak_cpu_freq_mhz(cores: u32) -> u32 {
        let mut peak_khz = 0u64;
        for idx in 0..cores.min(16) {
            let p = format!("/sys/devices/system/cpu/cpu{idx}/cpufreq/scaling_cur_freq");
            if let Ok(raw) = fs::read_to_string(&p) {
                if let Ok(khz) = raw.trim().parse::<u64>() {
                    if khz > peak_khz {
                        peak_khz = khz;
                    }
                }
            }
        }
        (peak_khz / 1000) as u32
    }

    fn read_soc_temp_celsius() -> f64 {
        let mut best = 0.0f64;
        let Ok(entries) = fs::read_dir("/sys/class/thermal") else {
            return 0.0;
        };
        for entry in entries.flatten() {
            let name = entry.file_name();
            let name_s = name.to_string_lossy();
            if !name_s.starts_with("thermal_zone") {
                continue;
            }
            let zone_path = entry.path();
            let ztype = fs::read_to_string(zone_path.join("type"))
                .unwrap_or_default()
                .to_lowercase();
            let is_cpu_zone = ztype.contains("cpu")
                || ztype.contains("soc")
                || ztype.contains("tsens")
                || ztype.contains("mtktscpu")
                || ztype.contains("x86_pkg")
                || ztype.contains("core");
            if let Ok(raw) = fs::read_to_string(zone_path.join("temp")) {
                if let Ok(val) = raw.trim().parse::<f64>() {
                    let c = if val > 1000.0 { val / 1000.0 } else { val };
                    if (15.0..=115.0).contains(&c) {
                        if is_cpu_zone {
                            return (c * 10.0).round() / 10.0;
                        }
                        if c > best {
                            best = c;
                        }
                    }
                }
            }
        }
        (best * 10.0).round() / 10.0
    }

    struct RawProc {
        pid: u32,
        ppid: u32,
        comm: String,
        state: String,
        ticks: u64,
        threads: u32,
        rss_bytes: u64,
        cmdline: String,
    }

    fn parse_proc(pid: u32) -> Option<RawProc> {
        let stat_raw = fs::read_to_string(format!("/proc/{pid}/stat")).ok()?;
        let lparen = stat_raw.find('(')?;
        let rparen = stat_raw.rfind(')')?;
        if rparen <= lparen {
            return None;
        }
        let comm = stat_raw[lparen + 1..rparen].to_string();
        let Some(tail) = stat_raw.get(rparen + 2..) else {
            return None;
        };
        let after: Vec<&str> = tail.split_whitespace().collect();
        if after.len() < 22 {
            return None;
        }
        let state = after[0].to_string();
        let ppid = after[1].parse::<u32>().unwrap_or(0);
        let utime = after[11].parse::<u64>().unwrap_or(0);
        let stime = after[12].parse::<u64>().unwrap_or(0);
        let threads = after[17].parse::<u32>().unwrap_or(1).max(1);
        let rss_pages = after[21].parse::<u64>().unwrap_or(0);

        let mut rss_bytes = rss_pages.saturating_mul(4096);
        if rss_bytes == 0 {
            if let Ok(status) = fs::read_to_string(format!("/proc/{pid}/status")) {
                for line in status.lines() {
                    if let Some(rest) = line.strip_prefix("VmRSS:") {
                        if let Some(kb) = rest
                            .split_whitespace()
                            .next()
                            .and_then(|v| v.parse::<u64>().ok())
                        {
                            rss_bytes = kb.saturating_mul(1024);
                        }
                        break;
                    }
                }
            }
        }

        let cmdline = fs::read(format!("/proc/{pid}/cmdline"))
            .ok()
            .map(|bytes| {
                let mut s = String::with_capacity(bytes.len().min(256));
                for &b in bytes.iter().take(256) {
                    if b == 0 {
                        if !s.ends_with(' ') {
                            s.push(' ');
                        }
                    } else if b.is_ascii_graphic() || b == b' ' {
                        s.push(b as char);
                    }
                }
                s.trim().to_string()
            })
            .unwrap_or_default();

        Some(RawProc {
            pid,
            ppid,
            comm,
            state,
            ticks: utime.saturating_add(stime),
            threads,
            rss_bytes,
            cmdline,
        })
    }

    pub fn collect_snapshot(include_all: bool) -> SysmonSnapshot {
        let self_pid = std::process::id();
        let fallback_cores = std::thread::available_parallelism()
            .map(|n| n.get() as u32)
            .unwrap_or(4);
        let present_cores = read_present_cores(fallback_cores);
        let (total_cpu, idle_cpu, stat_cores) = read_total_cpu().unwrap_or((0, 0, present_cores));
        let cores = present_cores.max(stat_cores);
        let (mem_total_kb, mem_available_kb, swap_total_kb, swap_used_kb) = read_meminfo();
        let mem_used_kb = mem_total_kb.saturating_sub(mem_available_kb);
        let uptime_secs = read_uptime_secs();
        let cpu_freq_mhz = read_peak_cpu_freq_mhz(cores);
        let temp_celsius = read_soc_temp_celsius();

        let mut raw_procs = Vec::with_capacity(128);
        if let Ok(entries) = fs::read_dir("/proc") {
            for entry in entries.flatten() {
                let name = entry.file_name();
                if let Some(pid) = name.to_string_lossy().parse::<u32>().ok() {
                    if let Some(rp) = parse_proc(pid) {
                        raw_procs.push(rp);
                    }
                }
            }
        }

        let total_processes = raw_procs.len() as u32;
        let total_threads: u32 = raw_procs.iter().map(|p| p.threads).sum();

        let now = Instant::now();
        let (cpu_percent, delta_total, delta_elapsed_secs, prev_ticks_snapshot) = {
            let mut guard = prev_state().lock().unwrap_or_else(|e| e.into_inner());
            let dt = if guard.total_cpu > 0 && total_cpu > guard.total_cpu {
                total_cpu - guard.total_cpu
            } else {
                0
            };
            let di = if guard.idle_cpu > 0 && idle_cpu >= guard.idle_cpu {
                idle_cpu - guard.idle_cpu
            } else {
                0
            };
            let elapsed = guard
                .last_at
                .map(|t| now.duration_since(t).as_secs_f64())
                .unwrap_or(0.0);
            let cpu_pct = if dt > 0 {
                ((1.0 - (di as f64 / dt as f64)) * 100.0).clamp(0.0, 100.0)
            } else {
                0.0
            };
            let old_map = std::mem::take(&mut guard.proc_ticks);
            guard.total_cpu = total_cpu;
            guard.idle_cpu = idle_cpu;
            guard.last_at = Some(now);
            let mut next_map = HashMap::with_capacity(raw_procs.len());
            for rp in &raw_procs {
                next_map.insert(rp.pid, rp.ticks);
            }
            guard.proc_ticks = next_map;
            (cpu_pct, dt, elapsed, old_map)
        };

        let mut self_rss_bytes = 0u64;
        let mut self_cpu_percent = 0.0f64;
        let mut builder_rss_bytes = 0u64;
        let mut builder_cpu_percent = 0.0f64;
        let mut fallback_cpu_sum = 0.0f64;
        let mut processes = Vec::with_capacity(raw_procs.len());

        for rp in raw_procs {
            // Skip kernel threads with 0 RSS unless explicitly requested
            if rp.rss_bytes == 0 && rp.cmdline.is_empty() && rp.pid != self_pid {
                continue;
            }
            let proc_cpu = if let Some(&prev_t) = prev_ticks_snapshot.get(&rp.pid) {
                let dp = rp.ticks.saturating_sub(prev_t);
                if delta_total > 0 {
                    // Scale to 0..100% of total CPU capacity so rows match the header CPU% card.
                    ((dp as f64 / delta_total as f64) * 100.0).clamp(0.0, 100.0)
                } else if delta_elapsed_secs >= 0.05 {
                    // Android 10+ SELinux blocks /proc/stat; derive real CPU% from wall-clock elapsed
                    // time and standard Linux USER_HZ (100 ticks/sec per core).
                    let core_pct = (dp as f64 / 100.0) / delta_elapsed_secs * 100.0;
                    (core_pct / (cores.max(1) as f64)).clamp(0.0, 100.0)
                } else {
                    0.0
                }
            } else {
                0.0
            };
            let proc_cpu_rounded = (proc_cpu * 10.0).round() / 10.0;
            fallback_cpu_sum += proc_cpu_rounded;

            let (name, description, category, is_builder) =
                classify_process(rp.pid, self_pid, &rp.comm, &rp.cmdline);

            if rp.pid == self_pid {
                self_rss_bytes = rp.rss_bytes;
                self_cpu_percent = proc_cpu_rounded;
            }
            if is_builder {
                builder_rss_bytes = builder_rss_bytes.saturating_add(rp.rss_bytes);
                builder_cpu_percent += proc_cpu_rounded;
            }

            let is_ide_or_dev = category != "Процесс";
            if !include_all
                && !is_ide_or_dev
                && proc_cpu_rounded < 0.3
                && rp.rss_bytes < 10 * 1024 * 1024
            {
                continue;
            }

            processes.push(SysProcessInfo {
                pid: rp.pid,
                ppid: rp.ppid,
                name,
                description,
                category,
                cpu_percent: proc_cpu_rounded,
                rss_bytes: rp.rss_bytes,
                threads: rp.threads,
                state: rp.state,
                command: if rp.cmdline.is_empty() {
                    rp.comm
                } else {
                    rp.cmdline
                },
                is_self: rp.pid == self_pid,
            });
        }

        processes.sort_by(|a, b| {
            b.cpu_percent
                .partial_cmp(&a.cpu_percent)
                .unwrap_or(std::cmp::Ordering::Equal)
                .then_with(|| b.rss_bytes.cmp(&a.rss_bytes))
        });

        let cap = if include_all { 140 } else { 80 };
        if processes.len() > cap {
            processes.truncate(cap);
        }

        let effective_cpu_pct = if cpu_percent > 0.0 {
            cpu_percent
        } else {
            fallback_cpu_sum.clamp(0.0, 100.0)
        };

        SysmonSnapshot {
            ok: true,
            supported: true,
            self_pid,
            cpu_percent: (effective_cpu_pct * 10.0).round() / 10.0,
            cpu_cores: cores,
            cpu_freq_mhz,
            temp_celsius,
            mem_total_kb,
            mem_available_kb,
            mem_used_kb,
            swap_total_kb,
            swap_used_kb,
            uptime_secs,
            self_rss_bytes,
            self_cpu_percent,
            builder_rss_bytes,
            builder_cpu_percent: (builder_cpu_percent * 10.0).round() / 10.0,
            total_processes,
            total_threads,
            processes,
        }
    }
}

#[cfg(not(any(target_os = "linux", target_os = "android")))]
mod imp {
    use super::*;

    pub fn collect_snapshot(_include_all: bool) -> SysmonSnapshot {
        SysmonSnapshot {
            ok: false,
            supported: false,
            self_pid: std::process::id(),
            cpu_percent: 0.0,
            cpu_cores: std::thread::available_parallelism()
                .map(|n| n.get() as u32)
                .unwrap_or(4),
            cpu_freq_mhz: 0,
            temp_celsius: 0.0,
            mem_total_kb: 0,
            mem_available_kb: 0,
            mem_used_kb: 0,
            swap_total_kb: 0,
            swap_used_kb: 0,
            uptime_secs: 0,
            self_rss_bytes: 0,
            self_cpu_percent: 0.0,
            builder_rss_bytes: 0,
            builder_cpu_percent: 0.0,
            total_processes: 0,
            total_threads: 0,
            processes: Vec::new(),
        }
    }
}

pub fn run_sysmon_snapshot(include_all: bool) -> SysmonSnapshot {
    imp::collect_snapshot(include_all)
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn classifies_ide_and_cluster_processes() {
        let (n1, _, c1, _) = classify_process(100, 100, "quantum_ide", "");
        assert_eq!(n1, "Quantum IDE");
        assert_eq!(c1, "IDE");

        let (n2, _, c2, _) = classify_process(200, 100, "rpc-server", "rpc-server -H 0.0.0.0 -p 50052");
        assert_eq!(n2, "AI Cluster RPC Node");
        assert_eq!(c2, "ИИ / Нейросеть");

        let (_, _, c3, is_b) = classify_process(300, 100, "java", "java org.gradle.launcher.daemon.bootstrap.GradleDaemon");
        assert_eq!(c3, "Сборка");
        assert!(is_b);

        let (p1, _, _, _) = classify_process(401, 100, "libproot.so", "libproot.so --cwd=/root/projects/vvv /bin/bash -c flutter build apk");
        let (p2, _, _, _) = classify_process(402, 100, "libproot.so", "libproot.so --cwd=/root /bin/bash --rcfile /root/.bashrc -i");
        assert_ne!(p1, p2);
        assert!(p1.contains("vvv"));
        assert!(p2.contains("терминал"));

        let (s1, _, _, _) = classify_process(501, 401, "bash", "bash -c flutter build apk");
        let (s2, _, _, _) = classify_process(502, 402, "bash", "bash --rcfile /root/.bashrc -i");
        assert!(s1.starts_with("Скрипт:"));
        assert!(s2.contains("#502"));
    }

    #[test]
    fn snapshot_runs_without_panicking() {
        let snap = run_sysmon_snapshot(false);
        assert!(snap.cpu_cores >= 1);
    }

    #[cfg(any(target_os = "linux", target_os = "android"))]
    #[test]
    fn parses_sysfs_cpu_lists() {
        assert_eq!(imp::parse_cpu_list("0-7\n"), 8);
        assert_eq!(imp::parse_cpu_list("0-3,6-7"), 6);
        assert_eq!(imp::parse_cpu_list("0"), 1);
        assert_eq!(imp::parse_cpu_list(""), 0);
    }
}
