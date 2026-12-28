//! Native Rust VT100/ANSI terminal screen grid powered by Alacritty's `vte`.
//!
//! Writes raw PTY bytes directly inside Rust, tracks dirty rows with a bitset,
//! and exports ONLY modified rows as a flat packed `u32` buffer (zero JSON,
//! zero per-character Dart dispatch).

use std::collections::{HashMap, VecDeque};
use std::sync::atomic::{AtomicU64, Ordering};
use std::sync::{Mutex, OnceLock};

use vte::{Params, Parser, Perform};

const MAX_SCROLLBACK_ROWS: usize = 2000;

const FLAG_BOLD: u32 = 1 << 0;
const FLAG_FAINT: u32 = 1 << 1;
const FLAG_ITALIC: u32 = 1 << 2;
const FLAG_UNDERLINE: u32 = 1 << 3;
const FLAG_BLINK: u32 = 1 << 4;
const FLAG_INVERSE: u32 = 1 << 5;
const FLAG_INVISIBLE: u32 = 1 << 6;
const FLAG_STRIKE: u32 = 1 << 7;

// Color encoding in u32:
//   0x00_00_00_00 = default
//   0x01_00_00_XX = ANSI 16/256 palette index
//   0x02_RR_GG_BB = 24-bit RGB
const COLOR_DEFAULT: u32 = 0;

#[inline]
fn color_indexed(idx: u8) -> u32 {
    0x0100_0000 | (idx as u32)
}

#[inline]
fn color_rgb(r: u8, g: u8, b: u8) -> u32 {
    0x0200_0000 | ((r as u32) << 16) | ((g as u32) << 8) | (b as u32)
}

#[derive(Clone, Copy)]
struct Cell {
    ch: u32,
    fg: u32,
    bg: u32,
    flags: u32,
}

impl Default for Cell {
    #[inline]
    fn default() -> Self {
        Self {
            ch: b' ' as u32,
            fg: COLOR_DEFAULT,
            bg: COLOR_DEFAULT,
            flags: 0,
        }
    }
}

pub struct VtGrid {
    rows: usize,
    cols: usize,
    cursor_row: usize,
    cursor_col: usize,
    cursor_visible: bool,
    alt_screen_active: bool,
    cur_fg: u32,
    cur_bg: u32,
    cur_flags: u32,
    saved_row: usize,
    saved_col: usize,
    cells: Vec<Cell>,
    main_cells_backup: Option<(Vec<Cell>, usize, usize)>,
    scrollback: VecDeque<Vec<Cell>>,
    dirty: Vec<bool>,
    parser: Parser,
}

impl VtGrid {
    pub fn new(rows: usize, cols: usize) -> Self {
        let rows = rows.clamp(1, 500);
        let cols = cols.clamp(1, 500);
        Self {
            rows,
            cols,
            cursor_row: 0,
            cursor_col: 0,
            cursor_visible: true,
            alt_screen_active: false,
            cur_fg: COLOR_DEFAULT,
            cur_bg: COLOR_DEFAULT,
            cur_flags: 0,
            saved_row: 0,
            saved_col: 0,
            cells: vec![Cell::default(); rows * cols],
            main_cells_backup: None,
            scrollback: VecDeque::with_capacity(256),
            dirty: vec![true; rows],
            parser: Parser::new(),
        }
    }

    pub fn scrollback_len(&self) -> usize {
        self.scrollback.len()
    }

    pub fn is_alt_screen(&self) -> bool {
        self.alt_screen_active
    }

    pub fn is_cursor_visible(&self) -> bool {
        self.cursor_visible
    }

    /// Extracts plain UTF-8 text of the visible grid (trailing spaces trimmed per row).
    pub fn snapshot_text(&self) -> String {
        let mut out = String::with_capacity(self.rows * (self.cols + 1));
        for r in 0..self.rows {
            let start = r * self.cols;
            let row_slice = &self.cells[start..start + self.cols];
            let mut end = self.cols;
            while end > 0 && row_slice[end - 1].ch == b' ' as u32 {
                end -= 1;
            }
            for c in &row_slice[..end] {
                if let Some(ch) = char::from_u32(c.ch) {
                    out.push(ch);
                }
            }
            if r + 1 < self.rows {
                out.push('\n');
            }
        }
        out
    }

    pub fn resize(&mut self, rows: usize, cols: usize) {
        let new_rows = rows.clamp(1, 500);
        let new_cols = cols.clamp(1, 500);
        if new_rows == self.rows && new_cols == self.cols {
            return;
        }
        let mut next = vec![Cell::default(); new_rows * new_cols];
        let copy_rows = self.rows.min(new_rows);
        let copy_cols = self.cols.min(new_cols);
        for r in 0..copy_rows {
            let src = r * self.cols;
            let dst = r * new_cols;
            next[dst..dst + copy_cols].copy_from_slice(&self.cells[src..src + copy_cols]);
        }
        self.rows = new_rows;
        self.cols = new_cols;
        self.cells = next;
        self.dirty = vec![true; new_rows];
        self.cursor_row = self.cursor_row.min(new_rows - 1);
        self.cursor_col = self.cursor_col.min(new_cols - 1);
    }

    pub fn write_bytes(&mut self, data: &[u8]) {
        if data.is_empty() {
            return;
        }
        // Temporarily swap out parser to satisfy borrow checker cleanly with zero allocations.
        let mut parser = std::mem::replace(&mut self.parser, Parser::new());
        parser.advance(self, data);
        self.parser = parser;
    }

    #[inline]
    fn mark_all_dirty(&mut self) {
        self.dirty.fill(true);
    }

    #[inline]
    fn scroll_up(&mut self) {
        if !self.alt_screen_active && self.cols > 0 {
            if self.scrollback.len() >= MAX_SCROLLBACK_ROWS {
                self.scrollback.pop_front();
            }
            self.scrollback.push_back(self.cells[..self.cols].to_vec());
        }
        if self.rows <= 1 {
            self.cells.fill(Cell::default());
            self.dirty[0] = true;
            return;
        }
        let row_len = self.cols;
        self.cells.copy_within(row_len.., 0);
        let last_start = (self.rows - 1) * row_len;
        self.cells[last_start..].fill(Cell::default());
        self.mark_all_dirty();
    }

    #[inline]
    fn line_feed(&mut self) {
        if self.cursor_row + 1 >= self.rows {
            self.scroll_up();
        } else {
            self.cursor_row += 1;
        }
    }

    #[inline]
    fn put_char(&mut self, ch: char) {
        if self.cursor_col >= self.cols {
            self.cursor_col = 0;
            self.line_feed();
        }
        let r = self.cursor_row;
        let idx = r * self.cols + self.cursor_col;
        self.cells[idx] = Cell {
            ch: ch as u32,
            fg: self.cur_fg,
            bg: self.cur_bg,
            flags: self.cur_flags,
        };
        self.dirty[r] = true;
        self.cursor_col += 1;
    }

    fn apply_sgr(&mut self, params: &Params) {
        let mut iter = params.iter();
        let mut any = false;
        while let Some(sub) = iter.next() {
            any = true;
            let p = sub.first().copied().unwrap_or(0);
            match p {
                0 => {
                    self.cur_fg = COLOR_DEFAULT;
                    self.cur_bg = COLOR_DEFAULT;
                    self.cur_flags = 0;
                }
                1 => self.cur_flags |= FLAG_BOLD,
                2 => self.cur_flags |= FLAG_FAINT,
                3 => self.cur_flags |= FLAG_ITALIC,
                4 => self.cur_flags |= FLAG_UNDERLINE,
                5 | 6 => self.cur_flags |= FLAG_BLINK,
                7 => self.cur_flags |= FLAG_INVERSE,
                8 => self.cur_flags |= FLAG_INVISIBLE,
                9 => self.cur_flags |= FLAG_STRIKE,
                22 => self.cur_flags &= !(FLAG_BOLD | FLAG_FAINT),
                23 => self.cur_flags &= !FLAG_ITALIC,
                24 => self.cur_flags &= !FLAG_UNDERLINE,
                25 => self.cur_flags &= !FLAG_BLINK,
                27 => self.cur_flags &= !FLAG_INVERSE,
                28 => self.cur_flags &= !FLAG_INVISIBLE,
                29 => self.cur_flags &= !FLAG_STRIKE,
                30..=37 => self.cur_fg = color_indexed((p - 30) as u8),
                39 => self.cur_fg = COLOR_DEFAULT,
                40..=47 => self.cur_bg = color_indexed((p - 40) as u8),
                49 => self.cur_bg = COLOR_DEFAULT,
                90..=97 => self.cur_fg = color_indexed((p - 90 + 8) as u8),
                100..=107 => self.cur_bg = color_indexed((p - 100 + 8) as u8),
                38 | 48 => {
                    let is_fg = p == 38;
                    if let Some(mode_sub) = iter.next() {
                        let mode = mode_sub.first().copied().unwrap_or(0);
                        if mode == 5 {
                            if let Some(idx_sub) = iter.next() {
                                let idx = idx_sub.first().copied().unwrap_or(0).min(255) as u8;
                                let c = color_indexed(idx);
                                if is_fg {
                                    self.cur_fg = c;
                                } else {
                                    self.cur_bg = c;
                                }
                            }
                        } else if mode == 2 {
                            let r = iter.next().and_then(|s| s.first().copied()).unwrap_or(0).min(255) as u8;
                            let g = iter.next().and_then(|s| s.first().copied()).unwrap_or(0).min(255) as u8;
                            let b = iter.next().and_then(|s| s.first().copied()).unwrap_or(0).min(255) as u8;
                            let c = color_rgb(r, g, b);
                            if is_fg {
                                self.cur_fg = c;
                            } else {
                                self.cur_bg = c;
                            }
                        }
                    }
                }
                _ => {}
            }
        }
        if !any {
            self.cur_fg = COLOR_DEFAULT;
            self.cur_bg = COLOR_DEFAULT;
            self.cur_flags = 0;
        }
    }

    /// Exports ONLY dirty rows as a flat packed `u32` buffer and clears dirty flags.
    ///
    /// Layout:
    ///   [cursor_row, cursor_col, dirty_count,
    ///    (row_idx, cols, cell0_ch, cell0_fg, cell0_bg, cell0_flags, ...)*dirty_count]
    pub fn take_dirty_packed(&mut self) -> Vec<u32> {
        let dirty_count = self.dirty.iter().filter(|&&d| d).count();
        let mut out = Vec::with_capacity(3 + dirty_count * (2 + self.cols * 4));
        out.push(self.cursor_row as u32);
        out.push(self.cursor_col as u32);
        out.push(dirty_count as u32);

        for r in 0..self.rows {
            if !self.dirty[r] {
                continue;
            }
            self.dirty[r] = false;
            out.push(r as u32);
            out.push(self.cols as u32);
            let start = r * self.cols;
            for c in &self.cells[start..start + self.cols] {
                out.push(c.ch);
                out.push(c.fg);
                out.push(c.bg);
                out.push(c.flags);
            }
        }
        out
    }
}

impl Perform for VtGrid {
    #[inline]
    fn print(&mut self, c: char) {
        self.put_char(c);
    }

    #[inline]
    fn execute(&mut self, byte: u8) {
        match byte {
            b'\r' => self.cursor_col = 0,
            b'\n' | 0x0b | 0x0c => self.line_feed(),
            0x08 => {
                if self.cursor_col > 0 {
                    self.cursor_col -= 1;
                }
            }
            b'\t' => {
                let next_tab = ((self.cursor_col / 8) + 1) * 8;
                self.cursor_col = next_tab.min(self.cols.saturating_sub(1));
            }
            _ => {}
        }
    }

    fn csi_dispatch(&mut self, params: &Params, intermediates: &[u8], ignore: bool, action: char) {
        if ignore {
            return;
        }
        // Handle DEC private modes (`CSI ? ... h/l`): cursor visibility & alt screen.
        if intermediates.first() == Some(&b'?') && (action == 'h' || action == 'l') {
            let enable = action == 'h';
            for sub in params.iter() {
                match sub.first().copied().unwrap_or(0) {
                    25 => self.cursor_visible = enable,
                    1049 | 1047 | 47 => {
                        if enable && !self.alt_screen_active {
                            let backup = std::mem::replace(
                                &mut self.cells,
                                vec![Cell::default(); self.rows * self.cols],
                            );
                            self.main_cells_backup =
                                Some((backup, self.cursor_row, self.cursor_col));
                            self.cursor_row = 0;
                            self.cursor_col = 0;
                            self.alt_screen_active = true;
                            self.mark_all_dirty();
                        } else if !enable && self.alt_screen_active {
                            if let Some((backup, sr, sc)) = self.main_cells_backup.take() {
                                if backup.len() == self.rows * self.cols {
                                    self.cells = backup;
                                } else {
                                    self.cells.fill(Cell::default());
                                }
                                self.cursor_row = sr.min(self.rows - 1);
                                self.cursor_col = sc.min(self.cols - 1);
                            }
                            self.alt_screen_active = false;
                            self.mark_all_dirty();
                        }
                    }
                    _ => {}
                }
            }
            return;
        }
        let first_param = |default: usize| -> usize {
            let v = params.iter().next().and_then(|s| s.first().copied()).unwrap_or(0) as usize;
            if v == 0 { default } else { v }
        };
        match action {
            'm' => self.apply_sgr(params),
            'A' => self.cursor_row = self.cursor_row.saturating_sub(first_param(1)),
            'B' => self.cursor_row = (self.cursor_row + first_param(1)).min(self.rows - 1),
            'C' => self.cursor_col = (self.cursor_col + first_param(1)).min(self.cols - 1),
            'D' => self.cursor_col = self.cursor_col.saturating_sub(first_param(1)),
            'G' => self.cursor_col = first_param(1).saturating_sub(1).min(self.cols - 1),
            'H' | 'f' => {
                let mut it = params.iter();
                let r = it.next().and_then(|s| s.first().copied()).unwrap_or(1) as usize;
                let c = it.next().and_then(|s| s.first().copied()).unwrap_or(1) as usize;
                self.cursor_row = r.saturating_sub(1).min(self.rows - 1);
                self.cursor_col = c.saturating_sub(1).min(self.cols - 1);
            }
            'J' => {
                let mode = params.iter().next().and_then(|s| s.first().copied()).unwrap_or(0);
                let blank = Cell {
                    ch: b' ' as u32,
                    fg: self.cur_fg,
                    bg: self.cur_bg,
                    flags: 0,
                };
                match mode {
                    2 | 3 => {
                        self.cells.fill(blank);
                        self.mark_all_dirty();
                    }
                    0 => {
                        let start = self.cursor_row * self.cols + self.cursor_col;
                        self.cells[start..].fill(blank);
                        for r in self.cursor_row..self.rows {
                            self.dirty[r] = true;
                        }
                    }
                    1 => {
                        let end = (self.cursor_row * self.cols + self.cursor_col + 1)
                            .min(self.cells.len());
                        self.cells[..end].fill(blank);
                        for r in 0..=self.cursor_row {
                            self.dirty[r] = true;
                        }
                    }
                    _ => {}
                }
            }
            'K' => {
                let mode = params.iter().next().and_then(|s| s.first().copied()).unwrap_or(0);
                let blank = Cell {
                    ch: b' ' as u32,
                    fg: self.cur_fg,
                    bg: self.cur_bg,
                    flags: 0,
                };
                let row_start = self.cursor_row * self.cols;
                match mode {
                    0 => {
                        let start = row_start + self.cursor_col.min(self.cols);
                        self.cells[start..row_start + self.cols].fill(blank);
                    }
                    1 => {
                        let end = row_start + (self.cursor_col + 1).min(self.cols);
                        self.cells[row_start..end].fill(blank);
                    }
                    2 => {
                        self.cells[row_start..row_start + self.cols].fill(blank);
                    }
                    _ => {}
                }
                self.dirty[self.cursor_row] = true;
            }
            's' => {
                self.saved_row = self.cursor_row;
                self.saved_col = self.cursor_col;
            }
            'u' => {
                self.cursor_row = self.saved_row.min(self.rows - 1);
                self.cursor_col = self.saved_col.min(self.cols - 1);
            }
            _ => {}
        }
    }

    fn esc_dispatch(&mut self, _intermediates: &[u8], ignore: bool, byte: u8) {
        if ignore {
            return;
        }
        match byte {
            b'7' => {
                self.saved_row = self.cursor_row;
                self.saved_col = self.cursor_col;
            }
            b'8' => {
                self.cursor_row = self.saved_row.min(self.rows - 1);
                self.cursor_col = self.saved_col.min(self.cols - 1);
            }
            b'c' => {
                self.cells.fill(Cell::default());
                self.cursor_row = 0;
                self.cursor_col = 0;
                self.cur_fg = COLOR_DEFAULT;
                self.cur_bg = COLOR_DEFAULT;
                self.cur_flags = 0;
                self.mark_all_dirty();
            }
            _ => {}
        }
    }
}

static NEXT_GRID_ID: AtomicU64 = AtomicU64::new(1);

fn grid_store() -> &'static Mutex<HashMap<u64, VtGrid>> {
    static STORE: OnceLock<Mutex<HashMap<u64, VtGrid>>> = OnceLock::new();
    STORE.get_or_init(|| Mutex::new(HashMap::new()))
}

pub fn create_grid(rows: usize, cols: usize) -> u64 {
    let id = NEXT_GRID_ID.fetch_add(1, Ordering::Relaxed);
    if let Ok(mut guard) = grid_store().lock() {
        guard.insert(id, VtGrid::new(rows, cols));
    }
    id
}

pub fn write_grid(grid_id: u64, data: &[u8]) {
    if let Ok(mut guard) = grid_store().lock() {
        if let Some(grid) = guard.get_mut(&grid_id) {
            grid.write_bytes(data);
        }
    }
}

pub fn resize_grid(grid_id: u64, rows: usize, cols: usize) {
    if let Ok(mut guard) = grid_store().lock() {
        if let Some(grid) = guard.get_mut(&grid_id) {
            grid.resize(rows, cols);
        }
    }
}

pub fn take_dirty_packed(grid_id: u64) -> Option<Vec<u32>> {
    let mut guard = grid_store().lock().ok()?;
    let grid = guard.get_mut(&grid_id)?;
    Some(grid.take_dirty_packed())
}

pub fn free_grid(grid_id: u64) {
    if let Ok(mut guard) = grid_store().lock() {
        guard.remove(&grid_id);
    }
}

pub fn snapshot_text(grid_id: u64) -> Option<String> {
    let guard = grid_store().lock().ok()?;
    Some(guard.get(&grid_id)?.snapshot_text())
}

pub fn scrollback_len(grid_id: u64) -> usize {
    grid_store()
        .lock()
        .ok()
        .and_then(|g| g.get(&grid_id).map(|grid| grid.scrollback_len()))
        .unwrap_or(0)
}

pub fn is_alt_screen(grid_id: u64) -> bool {
    grid_store()
        .lock()
        .ok()
        .and_then(|g| g.get(&grid_id).map(|grid| grid.is_alt_screen()))
        .unwrap_or(false)
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn test_vt_grid_basic_colors_and_dirty_rows() {
        let mut grid = VtGrid::new(24, 80);
        grid.write_bytes(b"\x1b[32;1mOK\x1b[0m\r\nNext");
        let packed = grid.take_dirty_packed();
        // cursor at row 1, col 4
        assert_eq!(packed[0], 1);
        assert_eq!(packed[1], 4);
        assert_eq!(packed[2], 24); // all rows dirty initially
        // Row 0 cell 0: 'O', indexed color 2 (green), bold
        let r0_start = 3 + 2;
        assert_eq!(packed[r0_start], b'O' as u32);
        assert_eq!(packed[r0_start + 1], color_indexed(2));
        assert_eq!(packed[r0_start + 3], FLAG_BOLD);

        // Next dirty take with no writes returns 0 dirty rows!
        let packed2 = grid.take_dirty_packed();
        assert_eq!(packed2[2], 0);
        assert_eq!(packed2.len(), 3);

        // Writing on row 1 marks ONLY row 1 dirty!
        grid.write_bytes(b"!");
        let packed3 = grid.take_dirty_packed();
        assert_eq!(packed3[2], 1);
        assert_eq!(packed3[3], 1); // row_idx == 1

        // Alternate screen enter/exit preserves main screen buffer
        grid.write_bytes(b"\x1b[?1049hALT SCREEN");
        assert!(grid.is_alt_screen());
        assert!(grid.snapshot_text().contains("ALT SCREEN"));
        grid.write_bytes(b"\x1b[?1049l");
        assert!(!grid.is_alt_screen());
        assert!(grid.snapshot_text().contains("Next!"));

        // Scrollback records lines scrolled off the top
        for i in 0..30 {
            grid.write_bytes(format!("\r\nline{i}").as_bytes());
        }
        assert!(grid.scrollback_len() > 0);
    }
}
