use rayon::prelude::*;
use serde::Serialize;

// -----------------------------------------------------------------------------
// #5 Native Binary AndroidManifest.xml (AXML) Parser (zero `aapt2` needed)
// -----------------------------------------------------------------------------

#[derive(Debug, Serialize)]
pub struct AxmlManifestResponse {
    pub ok: bool,
    #[serde(skip_serializing_if = "Option::is_none")]
    pub error: Option<String>,
    pub package: String,
    #[serde(skip_serializing_if = "Option::is_none")]
    pub version_code: Option<i64>,
    pub version_name: String,
    #[serde(skip_serializing_if = "Option::is_none")]
    pub min_sdk: Option<i32>,
    #[serde(skip_serializing_if = "Option::is_none")]
    pub target_sdk: Option<i32>,
    pub label: String,
    #[serde(skip_serializing_if = "Option::is_none")]
    pub debuggable: Option<bool>,
    #[serde(skip_serializing_if = "Option::is_none")]
    pub uses_cleartext_traffic: Option<bool>,
    #[serde(skip_serializing_if = "Option::is_none")]
    pub allow_backup: Option<bool>,
    pub permissions: Vec<String>,
    pub exported_components: Vec<String>,
}

impl AxmlManifestResponse {
    fn err(msg: &str) -> Self {
        Self {
            ok: false,
            error: Some(msg.to_string()),
            package: String::new(),
            version_code: None,
            version_name: String::new(),
            min_sdk: None,
            target_sdk: None,
            label: String::new(),
            debuggable: None,
            uses_cleartext_traffic: None,
            allow_backup: None,
            permissions: Vec::new(),
            exported_components: Vec::new(),
        }
    }
}

fn u16_le(data: &[u8], off: usize) -> Option<u16> {
    let b = data.get(off..off + 2)?;
    Some(u16::from_le_bytes([b[0], b[1]]))
}

fn u32_le(data: &[u8], off: usize) -> Option<u32> {
    let b = data.get(off..off + 4)?;
    Some(u32::from_le_bytes([b[0], b[1], b[2], b[3]]))
}

fn read_utf8_len(data: &[u8], pos: &mut usize) -> Option<usize> {
    let first = *data.get(*pos)? as usize;
    *pos += 1;
    if (first & 0x80) != 0 {
        let second = *data.get(*pos)? as usize;
        *pos += 1;
        Some(((first & 0x7f) << 8) | second)
    } else {
        Some(first)
    }
}

fn read_utf16_len(data: &[u8], pos: &mut usize) -> Option<usize> {
    let first = u16_le(data, *pos)? as usize;
    *pos += 2;
    if (first & 0x8000) != 0 {
        let second = u16_le(data, *pos)? as usize;
        *pos += 2;
        Some(((first & 0x7fff) << 16) | second)
    } else {
        Some(first)
    }
}

fn parse_string_pool(chunk: &[u8]) -> Option<Vec<String>> {
    // ResStringPool_header = 28 bytes:
    // +0 type(u16) +2 headerSize(u16) +4 size(u32)
    // +8 stringCount(u32) +12 styleCount(u32) +16 flags(u32) +20 stringsStart(u32) +24 stylesStart(u32)
    if chunk.len() < 28 {
        return None;
    }
    let string_count = u32_le(chunk, 8)? as usize;
    let flags = u32_le(chunk, 16)?;
    let strings_start = u32_le(chunk, 20)? as usize;
    let is_utf8 = (flags & 0x100) != 0;

    if string_count > 100_000 || strings_start > chunk.len() {
        return None;
    }

    let mut out = Vec::with_capacity(string_count);
    for idx in 0..string_count {
        let off_pos = 28 + idx * 4;
        let rel = u32_le(chunk, off_pos)? as usize;
        let mut pos = strings_start.saturating_add(rel);
        if pos >= chunk.len() {
            out.push(String::new());
            continue;
        }
        if is_utf8 {
            let _char_len = read_utf8_len(chunk, &mut pos)?;
            let byte_len = read_utf8_len(chunk, &mut pos)?;
            if let Some(slice) = chunk.get(pos..pos.saturating_add(byte_len)) {
                out.push(String::from_utf8_lossy(slice).into_owned());
            } else {
                out.push(String::new());
            }
        } else {
            let u16_len = read_utf16_len(chunk, &mut pos)?;
            let byte_len = u16_len.saturating_mul(2);
            if let Some(slice) = chunk.get(pos..pos.saturating_add(byte_len)) {
                let mut units = Vec::with_capacity(u16_len);
                for pair in slice.chunks_exact(2) {
                    units.push(u16::from_le_bytes([pair[0], pair[1]]));
                }
                out.push(String::from_utf16_lossy(&units));
            } else {
                out.push(String::new());
            }
        }
    }
    Some(out)
}

pub fn parse_android_axml(data: &[u8]) -> AxmlManifestResponse {
    if data.len() < 8 {
        return AxmlManifestResponse::err("AXML buffer too short");
    }
    let root_type = match u16_le(data, 0) {
        Some(v) => v,
        None => return AxmlManifestResponse::err("Invalid AXML header"),
    };
    if root_type != 0x0003 {
        return AxmlManifestResponse::err("Not a binary Android XML file (expected 0x0003)");
    }

    let mut strings: Vec<String> = Vec::new();
    let mut package = String::new();
    let mut version_code: Option<i64> = None;
    let mut version_name = String::new();
    let mut min_sdk: Option<i32> = None;
    let mut target_sdk: Option<i32> = None;
    let mut label = String::new();
    let mut debuggable: Option<bool> = None;
    let mut uses_cleartext_traffic: Option<bool> = None;
    let mut allow_backup: Option<bool> = None;
    let mut permissions: Vec<String> = Vec::new();
    let mut exported_components: Vec<String> = Vec::new();

    let mut offset = 8usize;
    while offset + 8 <= data.len() {
        let chunk_type = u16_le(data, offset).unwrap_or(0);
        let header_size = u16_le(data, offset + 2).unwrap_or(0) as usize;
        let chunk_size = u32_le(data, offset + 4).unwrap_or(0) as usize;
        if chunk_size < 8 || offset + chunk_size > data.len() {
            break;
        }
        let chunk = &data[offset..offset + chunk_size];

        match chunk_type {
            0x0001 => {
                if let Some(pool) = parse_string_pool(chunk) {
                    strings = pool;
                }
            }
            0x0102 => {
                // RES_XML_START_ELEMENT_TYPE:
                // base header(16 bytes): type(2), hdrSize(2), size(4), line(4), comment(4)
                // ext header(20 bytes): ns(4), name(4), attrStart(2), attrSize(2), attrCount(2), idIdx(2), classIdx(2), styleIdx(2)
                let ext = header_size.max(16);
                if chunk.len() >= ext + 20 {
                    let elem_idx = u32_le(chunk, ext + 4).unwrap_or(u32::MAX) as usize;
                    let attr_start = u16_le(chunk, ext + 8).unwrap_or(20) as usize;
                    let attr_size = (u16_le(chunk, ext + 10).unwrap_or(20) as usize).max(20);
                    let attr_count = u16_le(chunk, ext + 12).unwrap_or(0) as usize;
                    let elem_name = strings.get(elem_idx).map(|s| s.as_str()).unwrap_or("");

                    let mut comp_name: Option<String> = None;
                    let mut comp_exported: Option<bool> = None;

                    for a_i in 0..attr_count {
                        let ap = ext + attr_start + a_i * attr_size;
                        if ap + 20 > chunk.len() {
                            break;
                        }
                        let a_name_idx = u32_le(chunk, ap + 4).unwrap_or(u32::MAX) as usize;
                        let raw_val_idx = u32_le(chunk, ap + 8).unwrap_or(u32::MAX) as usize;
                        let val_type = chunk[ap + 15];
                        let val_data = u32_le(chunk, ap + 16).unwrap_or(0);

                        let a_name = strings.get(a_name_idx).map(|s| s.as_str()).unwrap_or("");
                        let as_str = || -> Option<String> {
                            if val_type == 0x03 {
                                strings.get(val_data as usize).cloned()
                            } else if raw_val_idx != u32::MAX as usize {
                                strings.get(raw_val_idx).cloned()
                            } else {
                                None
                            }
                        };
                        let as_int = || -> Option<i32> {
                            if val_type == 0x10 || val_type == 0x11 {
                                Some(val_data as i32)
                            } else {
                                as_str().and_then(|s| s.parse::<i32>().ok())
                            }
                        };
                        let as_bool = || -> Option<bool> {
                            if val_type == 0x12 {
                                Some(val_data != 0)
                            } else if let Some(s) = as_str() {
                                match s.as_str() {
                                    "true" => Some(true),
                                    "false" => Some(false),
                                    _ => None,
                                }
                            } else {
                                None
                            }
                        };

                        match elem_name {
                            "manifest" => match a_name {
                                "package" => {
                                    if let Some(s) = as_str() {
                                        package = s;
                                    }
                                }
                                "versionCode" => {
                                    if let Some(v) = as_int() {
                                        version_code = Some(v as i64);
                                    }
                                }
                                "versionName" => {
                                    if let Some(s) = as_str() {
                                        version_name = s;
                                    }
                                }
                                _ => {}
                            },
                            "uses-sdk" => match a_name {
                                "minSdkVersion" => min_sdk = as_int(),
                                "targetSdkVersion" => target_sdk = as_int(),
                                _ => {}
                            },
                            "uses-permission" => {
                                if a_name == "name" {
                                    if let Some(s) = as_str() {
                                        if !permissions.contains(&s) {
                                            permissions.push(s);
                                        }
                                    }
                                }
                            }
                            "application" => match a_name {
                                "label" => {
                                    if let Some(s) = as_str() {
                                        label = s;
                                    }
                                }
                                "debuggable" => debuggable = as_bool(),
                                "usesCleartextTraffic" => uses_cleartext_traffic = as_bool(),
                                "allowBackup" => allow_backup = as_bool(),
                                _ => {}
                            },
                            "activity" | "activity-alias" | "service" | "receiver" | "provider" => {
                                if a_name == "name" {
                                    comp_name = as_str();
                                } else if a_name == "exported" {
                                    comp_exported = as_bool();
                                }
                            }
                            _ => {}
                        }
                    }

                    if comp_exported == Some(true) {
                        if let Some(name) = comp_name {
                            exported_components.push(format!("{elem_name}: {name}"));
                        }
                    }
                }
            }
            _ => {}
        }

        offset += chunk_size;
    }

    AxmlManifestResponse {
        ok: true,
        error: None,
        package,
        version_code,
        version_name,
        min_sdk,
        target_sdk,
        label,
        debuggable,
        uses_cleartext_traffic,
        allow_backup,
        permissions,
        exported_components,
    }
}

// -----------------------------------------------------------------------------
// #6 Parallel RGBA Pixel Diff Engine
// -----------------------------------------------------------------------------

#[derive(Debug, Serialize)]
pub struct PixelDiffRgbaResponse {
    pub ok: bool,
    #[serde(skip_serializing_if = "Option::is_none")]
    pub error: Option<String>,
    pub width: u32,
    pub height: u32,
    pub changed_pixels: u64,
    pub changed_percent: f64,
    pub identical: bool,
    #[serde(skip_serializing_if = "Option::is_none")]
    pub bbox: Option<[u32; 4]>,
    pub grid_percent: [f64; 9],
}

pub fn run_pixel_diff_rgba(
    before: &[u8],
    after: &[u8],
    width: u32,
    height: u32,
    threshold: u8,
    diff_out: Option<&mut [u8]>,
) -> PixelDiffRgbaResponse {
    let total_px = (width as usize).saturating_mul(height as usize);
    let expected_bytes = total_px.saturating_mul(4);
    if width == 0 || height == 0 || before.len() != expected_bytes || after.len() != expected_bytes
    {
        return PixelDiffRgbaResponse {
            ok: false,
            error: Some(format!(
                "Invalid RGBA buffer lengths: expected {expected_bytes} ({}x{}*4), got {} and {}",
                width,
                height,
                before.len(),
                after.len()
            )),
            width,
            height,
            changed_pixels: 0,
            changed_percent: 0.0,
            identical: false,
            bbox: None,
            grid_percent: [0.0; 9],
        };
    }

    let row_bytes = (width as usize) * 4;
    let h_usize = height as usize;
    let w_usize = width as usize;

    struct RowStats {
        changed: u64,
        min_x: u32,
        max_x: u32,
        row_has_change: bool,
        cells: [u64; 3],
        cell_totals: [u64; 3],
    }

    let process_row = |y: usize, row_out: Option<&mut [u8]>| -> RowStats {
        let base = y * row_bytes;
        let b_row = &before[base..base + row_bytes];
        let a_row = &after[base..base + row_bytes];
        let mut st = RowStats {
            changed: 0,
            min_x: u32::MAX,
            max_x: 0,
            row_has_change: false,
            cells: [0; 3],
            cell_totals: [0; 3],
        };
        match row_out {
            Some(out) => {
                for x in 0..w_usize {
                    let gx = ((x * 3) / w_usize).min(2);
                    st.cell_totals[gx] += 1;
                    let o = x * 4;
                    let dr = b_row[o].abs_diff(a_row[o]);
                    let dg = b_row[o + 1].abs_diff(a_row[o + 1]);
                    let db = b_row[o + 2].abs_diff(a_row[o + 2]);
                    if dr.max(dg).max(db) > threshold {
                        st.changed += 1;
                        st.cells[gx] += 1;
                        st.row_has_change = true;
                        let xu = x as u32;
                        if xu < st.min_x {
                            st.min_x = xu;
                        }
                        if xu > st.max_x {
                            st.max_x = xu;
                        }
                        out[o] = 255;
                        out[o + 1] = 40;
                        out[o + 2] = 40;
                        out[o + 3] = 255;
                    } else {
                        out[o] = ((b_row[o] as u16 * 35) / 100) as u8;
                        out[o + 1] = ((b_row[o + 1] as u16 * 35) / 100) as u8;
                        out[o + 2] = ((b_row[o + 2] as u16 * 35) / 100) as u8;
                        out[o + 3] = 255;
                    }
                }
            }
            None => {
                for x in 0..w_usize {
                    let gx = ((x * 3) / w_usize).min(2);
                    st.cell_totals[gx] += 1;
                    let o = x * 4;
                    let dr = b_row[o].abs_diff(a_row[o]);
                    let dg = b_row[o + 1].abs_diff(a_row[o + 1]);
                    let db = b_row[o + 2].abs_diff(a_row[o + 2]);
                    if dr.max(dg).max(db) > threshold {
                        st.changed += 1;
                        st.cells[gx] += 1;
                        st.row_has_change = true;
                        let xu = x as u32;
                        if xu < st.min_x {
                            st.min_x = xu;
                        }
                        if xu > st.max_x {
                            st.max_x = xu;
                        }
                    }
                }
            }
        }
        st
    };

    let row_stats: Vec<RowStats> = match diff_out {
        Some(out_buf) if out_buf.len() == expected_bytes => out_buf
            .par_chunks_mut(row_bytes)
            .enumerate()
            .map(|(y, row_out)| process_row(y, Some(row_out)))
            .collect(),
        _ => (0..h_usize)
            .into_par_iter()
            .map(|y| process_row(y, None))
            .collect(),
    };

    let mut total_changed = 0u64;
    let mut min_x = u32::MAX;
    let mut min_y = u32::MAX;
    let mut max_x = 0u32;
    let mut max_y = 0u32;
    let mut grid_changed = [0u64; 9];
    let mut grid_total = [0u64; 9];

    for (y, st) in row_stats.iter().enumerate() {
        let gy = ((y * 3) / h_usize).min(2);
        for gx in 0..3 {
            let cell = gy * 3 + gx;
            grid_changed[cell] += st.cells[gx];
            grid_total[cell] += st.cell_totals[gx];
        }
        if st.row_has_change {
            total_changed += st.changed;
            let yu = y as u32;
            if st.min_x < min_x {
                min_x = st.min_x;
            }
            if st.max_x > max_x {
                max_x = st.max_x;
            }
            if yu < min_y {
                min_y = yu;
            }
            if yu > max_y {
                max_y = yu;
            }
        }
    }

    let mut grid_percent = [0.0f64; 9];
    for i in 0..9 {
        if grid_total[i] > 0 {
            grid_percent[i] = (grid_changed[i] as f64) * 100.0 / (grid_total[i] as f64);
        }
    }

    PixelDiffRgbaResponse {
        ok: true,
        error: None,
        width,
        height,
        changed_pixels: total_changed,
        changed_percent: (total_changed as f64) * 100.0 / (total_px as f64),
        identical: total_changed == 0,
        bbox: if total_changed == 0 {
            None
        } else {
            Some([min_x, min_y, max_x, max_y])
        },
        grid_percent,
    }
}
