//! Pure-Rust native image processing engine for QuantumIDE (PNG / JPEG / WebP).
//!
//! Replaces `package:image` in Dart for:
//! - App icon & OG image generation (Android mipmaps + Web favicons)
//! - Rayon-parallel workspace image optimization (resize + PNG/JPEG re-encode)
//! - Dominant color palette extraction
//! - Direct file-to-file visual pixel diff + red-highlight diff PNG output
//! - Fast procedural offline artwork PNG synthesis

use std::collections::{HashMap, HashSet};
use std::fs;
use std::path::{Path, PathBuf};

use image::codecs::jpeg::JpegEncoder;
use image::codecs::png::PngEncoder;
use image::imageops::{overlay, FilterType};
use image::{DynamicImage, ExtendedColorType, ImageEncoder, Rgba, RgbaImage};
use rayon::prelude::*;
use serde::{Deserialize, Serialize};

use crate::binary;

fn encode_png_rgba(img: &RgbaImage) -> Result<Vec<u8>, String> {
    let mut out = Vec::new();
    let enc = PngEncoder::new(&mut out);
    enc.write_image(
        img.as_raw(),
        img.width(),
        img.height(),
        ExtendedColorType::Rgba8,
    )
    .map_err(|e| format!("PNG encode failed: {e}"))?;
    Ok(out)
}

fn encode_jpeg_rgb(img: &DynamicImage, quality: u8) -> Result<Vec<u8>, String> {
    let rgb = img.to_rgb8();
    let mut out = Vec::new();
    let enc = JpegEncoder::new_with_quality(&mut out, quality.clamp(40, 98));
    enc.write_image(
        rgb.as_raw(),
        rgb.width(),
        rgb.height(),
        ExtendedColorType::Rgb8,
    )
    .map_err(|e| format!("JPEG encode failed: {e}"))?;
    Ok(out)
}

fn crop_square(src: &DynamicImage) -> DynamicImage {
    let (w, h) = (src.width(), src.height());
    if w == h {
        return src.clone();
    }
    let side = w.min(h);
    let x = (w - side) / 2;
    let y = (h - side) / 2;
    src.crop_imm(x, y, side, side)
}

// ── 1. App Icon & Favicon Generator ─────────────────────────────────────────

#[derive(Debug, Deserialize)]
pub struct GenerateIconsRequest {
    pub source_image_path: String,
    pub workspace_path: String,
    #[serde(default = "default_true")]
    pub android_mipmaps: bool,
    #[serde(default = "default_true")]
    pub web_favicons: bool,
}

fn default_true() -> bool {
    true
}

#[derive(Debug, Serialize)]
pub struct GeneratedAssetOut {
    pub relative_path: String,
    pub width: u32,
    pub height: u32,
    pub bytes: usize,
}

#[derive(Debug, Serialize)]
pub struct GenerateIconsResponse {
    pub ok: bool,
    pub generated: Vec<GeneratedAssetOut>,
    pub summary: String,
    #[serde(skip_serializing_if = "Option::is_none")]
    pub error: Option<String>,
}

pub fn run_generate_icons(req: GenerateIconsRequest) -> GenerateIconsResponse {
    let source_path = Path::new(&req.source_image_path);
    if !source_path.exists() {
        return GenerateIconsResponse {
            ok: false,
            generated: Vec::new(),
            summary: String::new(),
            error: Some(format!("Source image not found: {}", req.source_image_path)),
        };
    }

    let decoded = match image::open(source_path) {
        Ok(img) => img,
        Err(e) => {
            return GenerateIconsResponse {
                ok: false,
                generated: Vec::new(),
                summary: String::new(),
                error: Some(format!("Unsupported or corrupted image: {e}")),
            };
        }
    };

    let square = crop_square(&decoded);
    let ws = Path::new(&req.workspace_path);
    let mut generated = Vec::new();

    let mut write_png = |rel_path: &str, rgba: &RgbaImage| -> Result<(), String> {
        let full = ws.join(rel_path);
        if let Some(parent) = full.parent() {
            fs::create_dir_all(parent).map_err(|e| format!("mkdir failed: {e}"))?;
        }
        let encoded = encode_png_rgba(rgba)?;
        fs::write(&full, &encoded).map_err(|e| format!("write failed: {e}"))?;
        generated.push(GeneratedAssetOut {
            relative_path: rel_path.replace('\\', "/"),
            width: rgba.width(),
            height: rgba.height(),
            bytes: encoded.len(),
        });
        Ok(())
    };

    if req.android_mipmaps {
        let res_rel = if ws.join("android/app/src/main/res").exists() {
            "android/app/src/main/res"
        } else if ws.join(".quantum_android_apk/app/src/main/res").exists() {
            ".quantum_android_apk/app/src/main/res"
        } else {
            "assets/generated_icons/android/res"
        };

        const MIPMAPS: &[(&str, u32)] = &[
            ("mipmap-mdpi", 48),
            ("mipmap-hdpi", 72),
            ("mipmap-xhdpi", 96),
            ("mipmap-xxhdpi", 144),
            ("mipmap-xxxhdpi", 192),
        ];

        for &(dir_name, size) in MIPMAPS {
            let resized = square
                .resize_exact(size, size, FilterType::Triangle)
                .to_rgba8();
            let rel = format!("{res_rel}/{dir_name}/ic_launcher.png");
            if let Err(e) = write_png(&rel, &resized) {
                return GenerateIconsResponse {
                    ok: false,
                    generated,
                    summary: String::new(),
                    error: Some(e),
                };
            }
        }

        let fg = square
            .resize_exact(432, 432, FilterType::Triangle)
            .to_rgba8();
        if let Err(e) = write_png(&format!("{res_rel}/mipmap-xxxhdpi/ic_launcher_foreground.png"), &fg) {
            return GenerateIconsResponse {
                ok: false,
                generated,
                summary: String::new(),
                error: Some(e),
            };
        }

        let store = square
            .resize_exact(512, 512, FilterType::Triangle)
            .to_rgba8();
        if let Err(e) = write_png("assets/generated_icons/playstore-512.png", &store) {
            return GenerateIconsResponse {
                ok: false,
                generated,
                summary: String::new(),
                error: Some(e),
            };
        }
    }

    if req.web_favicons {
        const WEB_ICONS: &[(&str, u32)] = &[
            ("favicon-32.png", 32),
            ("favicon-192.png", 192),
            ("apple-touch-icon.png", 180),
        ];
        for &(name, size) in WEB_ICONS {
            let resized = square
                .resize_exact(size, size, FilterType::Triangle)
                .to_rgba8();
            let rel = format!("assets/generated_icons/web/{name}");
            if let Err(e) = write_png(&rel, &resized) {
                return GenerateIconsResponse {
                    ok: false,
                    generated,
                    summary: String::new(),
                    error: Some(e),
                };
            }
        }

        let mut og = RgbaImage::from_pixel(1200, 630, Rgba([15, 23, 42, 255]));
        let centered = square
            .resize_exact(420, 420, FilterType::Triangle)
            .to_rgba8();
        overlay(&mut og, &centered, (1200 - 420) / 2, (630 - 420) / 2);
        if let Err(e) = write_png("assets/generated_icons/web/og-image.png", &og) {
            return GenerateIconsResponse {
                ok: false,
                generated,
                summary: String::new(),
                error: Some(e),
            };
        }
    }

    let total_bytes: usize = generated.iter().map(|g| g.bytes).sum();
    let total_kb = total_bytes as f64 / 1024.0;
    let summary = format!("Сгенерировано {} файлов ({total_kb:.1} КБ)", generated.len());
    GenerateIconsResponse {
        ok: true,
        generated,
        summary,
        error: None,
    }
}

// ── 2. Parallel Workspace Image Optimizer ───────────────────────────────────

#[derive(Debug, Deserialize)]
pub struct OptimizeDirRequest {
    pub workspace_path: String,
    #[serde(default = "default_jpeg_quality")]
    pub jpeg_quality: u8,
    #[serde(default = "default_max_dim")]
    pub max_dimension: u32,
    #[serde(default)]
    pub dry_run: bool,
}

fn default_jpeg_quality() -> u8 {
    82
}

fn default_max_dim() -> u32 {
    1920
}

#[derive(Debug, Serialize)]
pub struct OptimizeItemOut {
    pub relative_path: String,
    pub before_bytes: usize,
    pub after_bytes: usize,
    pub resized: bool,
}

#[derive(Debug, Serialize)]
pub struct OptimizeDirResponse {
    pub ok: bool,
    pub items: Vec<OptimizeItemOut>,
    pub total_before_bytes: usize,
    pub total_after_bytes: usize,
    pub dry_run: bool,
    #[serde(skip_serializing_if = "Option::is_none")]
    pub error: Option<String>,
}

fn collect_image_files(dir: &Path, skip: &HashSet<&'static str>, out: &mut Vec<PathBuf>) {
    let Ok(rd) = fs::read_dir(dir) else { return };
    for entry in rd.flatten() {
        let Ok(ft) = entry.file_type() else { continue };
        if ft.is_symlink() {
            continue;
        }
        let path = entry.path();
        if ft.is_dir() {
            let name = entry.file_name().to_string_lossy().to_string();
            if skip.contains(name.as_str()) {
                continue;
            }
            collect_image_files(&path, skip, out);
        } else if ft.is_file() {
            let ext = path
                .extension()
                .and_then(|e| e.to_str())
                .map(|s| s.to_ascii_lowercase())
                .unwrap_or_default();
            if matches!(ext.as_str(), "png" | "jpg" | "jpeg") {
                out.push(path);
            }
        }
    }
}

pub fn run_optimize_dir(req: OptimizeDirRequest) -> OptimizeDirResponse {
    let root = Path::new(&req.workspace_path);
    if !root.exists() {
        return OptimizeDirResponse {
            ok: true,
            items: Vec::new(),
            total_before_bytes: 0,
            total_after_bytes: 0,
            dry_run: req.dry_run,
            error: None,
        };
    }

    let skip: HashSet<&'static str> = [
        ".git",
        "build",
        ".gradle",
        "node_modules",
        ".dart_tool",
        ".quantum",
        "target",
        "__pycache__",
    ]
    .into_iter()
    .collect();

    let mut files = Vec::new();
    collect_image_files(root, &skip, &mut files);

    let max_dim = req.max_dimension.max(64);
    let quality = req.jpeg_quality.clamp(40, 98);
    let dry_run = req.dry_run;

    let mut items: Vec<OptimizeItemOut> = files
        .par_iter()
        .filter_map(|path| {
            let orig_bytes = fs::read(path).ok()?;
            if orig_bytes.len() < 4096 {
                return None;
            }
            let decoded = image::load_from_memory(&orig_bytes).ok()?;
            let mut working = decoded;
            let mut resized = false;
            if working.width() > max_dim || working.height() > max_dim {
                resized = true;
                working = working.resize(max_dim, max_dim, FilterType::Triangle);
            }
            let ext = path
                .extension()
                .and_then(|e| e.to_str())
                .map(|s| s.to_ascii_lowercase())
                .unwrap_or_default();
            let new_bytes = if ext == "png" {
                encode_png_rgba(&working.to_rgba8()).ok()?
            } else {
                encode_jpeg_rgb(&working, quality).ok()?
            };
            if new_bytes.len() < orig_bytes.len() {
                if !dry_run {
                    let _ = fs::write(path, &new_bytes);
                }
                let rel = path
                    .strip_prefix(root)
                    .unwrap_or(path)
                    .to_string_lossy()
                    .replace('\\', "/");
                Some(OptimizeItemOut {
                    relative_path: rel,
                    before_bytes: orig_bytes.len(),
                    after_bytes: new_bytes.len(),
                    resized,
                })
            } else {
                None
            }
        })
        .collect();

    items.sort_by(|a, b| {
        let sa = a.before_bytes.saturating_sub(a.after_bytes);
        let sb = b.before_bytes.saturating_sub(b.after_bytes);
        sb.cmp(&sa)
    });

    let total_before_bytes = items.iter().map(|i| i.before_bytes).sum();
    let total_after_bytes = items.iter().map(|i| i.after_bytes).sum();

    OptimizeDirResponse {
        ok: true,
        items,
        total_before_bytes,
        total_after_bytes,
        dry_run,
        error: None,
    }
}

// ── 3. Dominant Color Palette Extractor ─────────────────────────────────────

#[derive(Debug, Deserialize)]
pub struct PaletteRequest {
    pub image_path: String,
    #[serde(default = "default_max_colors")]
    pub max_colors: usize,
}

fn default_max_colors() -> usize {
    6
}

#[derive(Debug, Serialize)]
pub struct PaletteSwatchOut {
    pub hex: String,
    pub r: u8,
    pub g: u8,
    pub b: u8,
    pub ratio: f64,
}

#[derive(Debug, Serialize)]
pub struct PaletteResponse {
    pub ok: bool,
    pub swatches: Vec<PaletteSwatchOut>,
    #[serde(skip_serializing_if = "Option::is_none")]
    pub error: Option<String>,
}

pub fn run_extract_palette(req: PaletteRequest) -> PaletteResponse {
    let path = Path::new(&req.image_path);
    if !path.exists() {
        return PaletteResponse {
            ok: false,
            swatches: Vec::new(),
            error: Some(format!("Image not found: {}", req.image_path)),
        };
    }

    let decoded = match image::open(path) {
        Ok(img) => img,
        Err(e) => {
            return PaletteResponse {
                ok: false,
                swatches: Vec::new(),
                error: Some(format!("Cannot decode image: {e}")),
            };
        }
    };

    let thumb = decoded.resize_exact(48, 48, FilterType::Triangle).to_rgba8();
    let mut counts: HashMap<u32, usize> = HashMap::new();
    let mut total_pixels: usize = 0;

    for px in thumb.pixels() {
        let [r, g, b, a] = px.0;
        if a < 128 {
            continue;
        }
        let qr = (r & 0xF8) as u32;
        let qg = (g & 0xF8) as u32;
        let qb = (b & 0xF8) as u32;
        let key = (qr << 16) | (qg << 8) | qb;
        *counts.entry(key).or_insert(0) += 1;
        total_pixels += 1;
    }

    if total_pixels == 0 {
        return PaletteResponse {
            ok: true,
            swatches: Vec::new(),
            error: None,
        };
    }

    let mut sorted: Vec<(u32, usize)> = counts.into_iter().collect();
    sorted.sort_by(|a, b| b.1.cmp(&a.1));

    let max_colors = req.max_colors.clamp(1, 32);
    let mut swatches: Vec<PaletteSwatchOut> = Vec::with_capacity(max_colors);

    for (key, count) in sorted {
        let r = ((key >> 16) & 0xFF) as u8;
        let g = ((key >> 8) & 0xFF) as u8;
        let b = (key & 0xFF) as u8;
        let too_close = swatches.iter().any(|s| {
            let dr = r as f64 - s.r as f64;
            let dg = g as f64 - s.g as f64;
            let db = b as f64 - s.b as f64;
            (dr * dr + dg * dg + db * db).sqrt() < 36.0
        });
        if too_close {
            continue;
        }
        swatches.push(PaletteSwatchOut {
            hex: format!("#{r:02X}{g:02X}{b:02X}"),
            r,
            g,
            b,
            ratio: count as f64 / total_pixels as f64,
        });
        if swatches.len() >= max_colors {
            break;
        }
    }

    PaletteResponse {
        ok: true,
        swatches,
        error: None,
    }
}

// ── 4. Direct File-to-File Visual Pixel Diff (+ Diff PNG Output) ────────────

#[derive(Debug, Deserialize)]
pub struct PixelDiffFilesRequest {
    pub before_path: String,
    pub after_path: String,
    #[serde(default)]
    pub diff_out_path: Option<String>,
    #[serde(default = "default_threshold")]
    pub threshold: u8,
}

fn default_threshold() -> u8 {
    24
}

#[derive(Debug, Serialize)]
pub struct PixelDiffFilesResponse {
    pub ok: bool,
    pub width: u32,
    pub height: u32,
    pub changed_pixels: u64,
    pub changed_percent: f64,
    pub mean_abs_delta: f64,
    pub identical: bool,
    pub size_mismatch: bool,
    #[serde(skip_serializing_if = "Option::is_none")]
    pub original_size: Option<String>,
    #[serde(skip_serializing_if = "Option::is_none")]
    pub bbox: Option<[u32; 4]>,
    pub grid_percent: [f64; 9],
    #[serde(skip_serializing_if = "Option::is_none")]
    pub diff_out_path: Option<String>,
    #[serde(skip_serializing_if = "Option::is_none")]
    pub error: Option<String>,
}

pub fn run_pixel_diff_files(req: PixelDiffFilesRequest) -> PixelDiffFilesResponse {
    let err = |msg: String| PixelDiffFilesResponse {
        ok: false,
        width: 0,
        height: 0,
        changed_pixels: 0,
        changed_percent: 0.0,
        mean_abs_delta: 0.0,
        identical: false,
        size_mismatch: false,
        original_size: None,
        bbox: None,
        grid_percent: [0.0; 9],
        diff_out_path: None,
        error: Some(msg),
    };

    let before_img = match image::open(&req.before_path) {
        Ok(i) => i,
        Err(e) => return err(format!("Could not decode before image: {e}")),
    };
    let mut after_img = match image::open(&req.after_path) {
        Ok(i) => i,
        Err(e) => return err(format!("Could not decode after image: {e}")),
    };

    let mut size_mismatch = false;
    let mut original_size = None;
    if after_img.width() != before_img.width() || after_img.height() != before_img.height() {
        size_mismatch = true;
        original_size = Some(format!(
            "{}x{} vs {}x{}",
            before_img.width(),
            before_img.height(),
            after_img.width(),
            after_img.height()
        ));
        after_img = after_img.resize_exact(
            before_img.width(),
            before_img.height(),
            FilterType::Triangle,
        );
    }

    let w = before_img.width();
    let h = before_img.height();
    let before_rgba = before_img.to_rgba8();
    let after_rgba = after_img.to_rgba8();
    let before_raw = before_rgba.as_raw();
    let after_raw = after_rgba.as_raw();

    // Mean RGB delta for screenshotDiff tool compatibility
    let mut sum_abs: u64 = 0;
    let total_px = (w as u64) * (h as u64);
    for (pa, pb) in before_raw.chunks_exact(4).zip(after_raw.chunks_exact(4)) {
        let dr = pa[0].abs_diff(pb[0]) as u64;
        let dg = pa[1].abs_diff(pb[1]) as u64;
        let db = pa[2].abs_diff(pb[2]) as u64;
        sum_abs += dr + dg + db;
    }
    let mean_abs_delta = if total_px == 0 {
        0.0
    } else {
        sum_abs as f64 / (total_px as f64 * 3.0)
    };

    let mut diff_buf = if req.diff_out_path.is_some() {
        Some(vec![0u8; (w as usize) * (h as usize) * 4])
    } else {
        None
    };

    let stats = binary::run_pixel_diff_rgba(
        before_raw,
        after_raw,
        w,
        h,
        req.threshold,
        diff_buf.as_deref_mut(),
    );

    let mut saved_path = None;
    if let (Some(out_p), Some(buf)) = (req.diff_out_path, diff_buf) {
        if let Some(rgba_out) = RgbaImage::from_raw(w, h, buf) {
            if let Some(parent) = Path::new(&out_p).parent() {
                let _ = fs::create_dir_all(parent);
            }
            if let Ok(png) = encode_png_rgba(&rgba_out) {
                if fs::write(&out_p, &png).is_ok() {
                    saved_path = Some(out_p);
                }
            }
        }
    }

    PixelDiffFilesResponse {
        ok: stats.ok,
        width: stats.width,
        height: stats.height,
        changed_pixels: stats.changed_pixels,
        changed_percent: stats.changed_percent,
        mean_abs_delta,
        identical: stats.identical,
        size_mismatch,
        original_size,
        bbox: stats.bbox,
        grid_percent: stats.grid_percent,
        diff_out_path: saved_path,
        error: stats.error,
    }
}

// ── 5. Offline Procedural Artwork Generator (PNG) ───────────────────────────

#[derive(Debug, Deserialize)]
pub struct GenerateArtworkRequest {
    pub prompt: String,
    #[serde(default = "default_aspect")]
    pub aspect_ratio: String,
    pub output_path: String,
}

fn default_aspect() -> String {
    "1:1".to_string()
}

#[derive(Debug, Serialize)]
pub struct GenerateArtworkResponse {
    pub ok: bool,
    pub output_path: String,
    pub width: u32,
    pub height: u32,
    pub bytes: usize,
    #[serde(skip_serializing_if = "Option::is_none")]
    pub error: Option<String>,
}

fn hsl_to_rgb(h: f64, s: f64, l: f64) -> [u8; 3] {
    let c = (1.0 - (2.0 * l - 1.0).abs()) * s;
    let x = c * (1.0 - ((h / 60.0) % 2.0 - 1.0).abs());
    let m = l - c / 2.0;
    let (r1, g1, b1) = match h as i32 {
        0..=59 => (c, x, 0.0),
        60..=119 => (x, c, 0.0),
        120..=179 => (0.0, c, x),
        180..=239 => (0.0, x, c),
        240..=299 => (x, 0.0, c),
        _ => (c, 0.0, x),
    };
    [
        ((r1 + m) * 255.0).round().clamp(0.0, 255.0) as u8,
        ((g1 + m) * 255.0).round().clamp(0.0, 255.0) as u8,
        ((b1 + m) * 255.0).round().clamp(0.0, 255.0) as u8,
    ]
}

fn lcg_next(state: &mut u64) -> u64 {
    *state = state.wrapping_mul(6364136223846793005).wrapping_add(1442695040888963407);
    *state >> 32
}

pub fn run_generate_artwork(req: GenerateArtworkRequest) -> GenerateArtworkResponse {
    let (w, h): (u32, u32) = match req.aspect_ratio.as_str() {
        "16:9" => (640, 360),
        "9:16" => (360, 640),
        "4:3" => (512, 384),
        "3:4" => (384, 512),
        _ => (512, 512),
    };

    let mut seed: u64 = 0xcbf29ce484222325;
    for b in req.prompt.as_bytes() {
        seed ^= *b as u64;
        seed = seed.wrapping_mul(0x100000001b3);
    }
    let base_hue = (seed % 360) as f64;
    let c1 = hsl_to_rgb(base_hue, 0.75, 0.08);
    let c2 = hsl_to_rgb((base_hue + 40.0) % 360.0, 0.70, 0.22);
    let c3 = hsl_to_rgb((base_hue + 90.0) % 360.0, 0.65, 0.38);
    let c_glow = hsl_to_rgb((base_hue + 180.0) % 360.0, 0.90, 0.65);
    let c_accent = hsl_to_rgb((base_hue + 220.0) % 360.0, 0.95, 0.80);

    let mut img = RgbaImage::new(w, h);
    for y in 0..h {
        let t = y as f64 / h as f64;
        let lerp = |a: u8, b: u8, f: f64| -> u8 {
            (a as f64 + (b as f64 - a as f64) * f).round().clamp(0.0, 255.0) as u8
        };
        let (r, g, b) = if t < 0.5 {
            let f = t * 2.0;
            (lerp(c1[0], c2[0], f), lerp(c1[1], c2[1], f), lerp(c1[2], c2[2], f))
        } else {
            let f = (t - 0.5) * 2.0;
            (lerp(c2[0], c3[0], f), lerp(c2[1], c3[1], f), lerp(c2[2], c3[2], f))
        };
        for x in 0..w {
            img.put_pixel(x, y, Rgba([r, g, b, 255]));
        }
    }

    let lower = req.prompt.to_ascii_lowercase();
    let is_city = ["city", "skyline", "cyberpunk", "neon", "tokyo", "street", "building"]
        .iter()
        .any(|k| lower.contains(k));

    let mut rng = seed | 1;
    if is_city {
        let horizon_y = (h as f64 * 0.60) as u32;
        for y in horizon_y..h {
            if y % 12 == 0 {
                for x in 0..w {
                    img.put_pixel(x, y, Rgba([c_glow[0], c_glow[1], c_glow[2], 255]));
                }
            }
        }
        let mut cur_x = 10u32;
        while cur_x + 20 < w {
            let bw = 24 + (lcg_next(&mut rng) % 44) as u32;
            let bh = 60 + (lcg_next(&mut rng) % ((h / 2).max(20) as u64)) as u32;
            let top_y = horizon_y.saturating_sub(bh);
            for bx in cur_x..w.min(cur_x + bw) {
                for by in top_y..horizon_y {
                    let is_win = (bx - cur_x) % 7 == 2
                        && (by - top_y) % 9 == 4
                        && (lcg_next(&mut rng) % 100) > 35;
                    let col = if is_win {
                        if lcg_next(&mut rng) % 2 == 0 {
                            c_glow
                        } else {
                            c_accent
                        }
                    } else {
                        [12, 10, 22]
                    };
                    img.put_pixel(bx, by, Rgba([col[0], col[1], col[2], 255]));
                }
            }
            cur_x = cur_x.saturating_add(bw + 4);
        }
    } else {
        // Luminous radial orb + stardust field
        let cx = (w / 2) as f64;
        let cy = (h as f64) * 0.45;
        let max_r = (w.min(h) as f64) * 0.34;
        for y in 0..h {
            for x in 0..w {
                let dx = x as f64 - cx;
                let dy = y as f64 - cy;
                let dist = (dx * dx + dy * dy).sqrt();
                if dist < max_r {
                    let k = 1.0 - dist / max_r;
                    let ring = if (dist - max_r * 0.84).abs() < 4.0 { 0.85 } else { k * 0.48 };
                    let cur = img.get_pixel(x, y).0;
                    let blend = |bg: u8, fg: u8, alpha: f64| -> u8 {
                        (bg as f64 * (1.0 - alpha) + fg as f64 * alpha)
                            .round()
                            .clamp(0.0, 255.0) as u8
                    };
                    img.put_pixel(
                        x,
                        y,
                        Rgba([
                            blend(cur[0], c_glow[0], ring),
                            blend(cur[1], c_glow[1], ring),
                            blend(cur[2], c_glow[2], ring),
                            255,
                        ]),
                    );
                }
            }
        }
    }

    // Crisp stars
    for _ in 0..90 {
        let sx = (lcg_next(&mut rng) % w as u64) as u32;
        let sy = (lcg_next(&mut rng) % ((h * 2 / 3).max(1) as u64)) as u32;
        img.put_pixel(sx, sy, Rgba([c_accent[0], c_accent[1], c_accent[2], 255]));
    }

    let out_path = Path::new(&req.output_path);
    if let Some(parent) = out_path.parent() {
        let _ = fs::create_dir_all(parent);
    }
    match encode_png_rgba(&img) {
        Ok(bytes) => {
            if let Err(e) = fs::write(out_path, &bytes) {
                return GenerateArtworkResponse {
                    ok: false,
                    output_path: req.output_path,
                    width: w,
                    height: h,
                    bytes: 0,
                    error: Some(format!("write failed: {e}")),
                };
            }
            GenerateArtworkResponse {
                ok: true,
                output_path: req.output_path,
                width: w,
                height: h,
                bytes: bytes.len(),
                error: None,
            }
        }
        Err(e) => GenerateArtworkResponse {
            ok: false,
            output_path: req.output_path,
            width: w,
            height: h,
            bytes: 0,
            error: Some(e),
        },
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    use std::time::{SystemTime, UNIX_EPOCH};

    #[test]
    fn test_image_artwork_palette_icons_and_pixel_diff() {
        let nanos = SystemTime::now()
            .duration_since(UNIX_EPOCH)
            .unwrap()
            .as_nanos();
        let dir = std::env::temp_dir().join(format!("qc_img_test_{nanos}"));
        fs::create_dir_all(&dir).unwrap();

        let art1 = dir.join("art1.png");
        let r1 = run_generate_artwork(GenerateArtworkRequest {
            prompt: "cyberpunk neon city".into(),
            aspect_ratio: "1:1".into(),
            output_path: art1.to_string_lossy().to_string(),
        });
        assert!(r1.ok, "{:?}", r1.error);
        assert!(r1.bytes > 100);

        let pal = run_extract_palette(PaletteRequest {
            image_path: art1.to_string_lossy().to_string(),
            max_colors: 5,
        });
        assert!(pal.ok);
        assert!(!pal.swatches.is_empty());

        let icons = run_generate_icons(GenerateIconsRequest {
            source_image_path: art1.to_string_lossy().to_string(),
            workspace_path: dir.to_string_lossy().to_string(),
            android_mipmaps: true,
            web_favicons: true,
        });
        assert!(icons.ok, "{:?}", icons.error);
        assert_eq!(icons.generated.len(), 11);

        let art2 = dir.join("art2.png");
        let _ = run_generate_artwork(GenerateArtworkRequest {
            prompt: "cosmic nebula".into(),
            aspect_ratio: "1:1".into(),
            output_path: art2.to_string_lossy().to_string(),
        });
        let diff_out = dir.join("diff.png");
        let diff = run_pixel_diff_files(PixelDiffFilesRequest {
            before_path: art1.to_string_lossy().to_string(),
            after_path: art2.to_string_lossy().to_string(),
            diff_out_path: Some(diff_out.to_string_lossy().to_string()),
            threshold: 20,
        });
        assert!(diff.ok);
        assert!(!diff.identical);
        assert!(diff_out.exists());

        let _ = fs::remove_dir_all(&dir);
    }
}
