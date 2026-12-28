use serde::Serialize;
use vte::{Params, Parser, Perform};

#[derive(Debug, Serialize)]
#[serde(tag = "op")]
pub enum VtOp {
    #[serde(rename = "t")]
    Text { s: String },
    #[serde(rename = "x")]
    Execute { b: u8 },
    #[serde(rename = "c")]
    Csi {
        a: char,
        #[serde(skip_serializing_if = "Vec::is_empty")]
        p: Vec<u16>,
        #[serde(skip_serializing_if = "Vec::is_empty")]
        i: Vec<u8>,
    },
    #[serde(rename = "o")]
    Osc { p: Vec<String> },
    #[serde(rename = "e")]
    Esc {
        b: u8,
        #[serde(skip_serializing_if = "Vec::is_empty")]
        i: Vec<u8>,
    },
}

#[derive(Debug, Serialize)]
pub struct VtBatchResponse {
    pub ok: bool,
    pub ops: Vec<VtOp>,
}

struct BatchPerformer {
    ops: Vec<VtOp>,
    text_buf: String,
}

impl BatchPerformer {
    fn new() -> Self {
        Self {
            ops: Vec::with_capacity(64),
            text_buf: String::with_capacity(256),
        }
    }

    fn flush_text(&mut self) {
        if !self.text_buf.is_empty() {
            let s = std::mem::take(&mut self.text_buf);
            self.ops.push(VtOp::Text { s });
        }
    }
}

impl Perform for BatchPerformer {
    fn print(&mut self, c: char) {
        self.text_buf.push(c);
    }

    fn execute(&mut self, byte: u8) {
        self.flush_text();
        self.ops.push(VtOp::Execute { b: byte });
    }

    fn csi_dispatch(&mut self, params: &Params, intermediates: &[u8], ignore: bool, action: char) {
        if ignore {
            return;
        }
        self.flush_text();
        let flat_params: Vec<u16> = params.iter().map(|sub| sub.first().copied().unwrap_or(0)).collect();
        self.ops.push(VtOp::Csi {
            a: action,
            p: flat_params,
            i: intermediates.to_vec(),
        });
    }

    fn osc_dispatch(&mut self, params: &[&[u8]], _bell_terminated: bool) {
        self.flush_text();
        let strings: Vec<String> = params
            .iter()
            .map(|p| String::from_utf8_lossy(p).to_string())
            .collect();
        self.ops.push(VtOp::Osc { p: strings });
    }

    fn esc_dispatch(&mut self, intermediates: &[u8], ignore: bool, byte: u8) {
        if ignore {
            return;
        }
        self.flush_text();
        self.ops.push(VtOp::Esc {
            b: byte,
            i: intermediates.to_vec(),
        });
    }
}

pub fn parse_vt_batch(data: &[u8]) -> VtBatchResponse {
    let mut parser = Parser::new();
    let mut performer = BatchPerformer::new();
    parser.advance(&mut performer, data);
    performer.flush_text();
    VtBatchResponse {
        ok: true,
        ops: performer.ops,
    }
}

// ── Zero-JSON Binary Packed VT Op Stream ────────────────────────────────────
//
// Format (all integers little-endian):
//   0x01 TEXT : [0x01, is_utf8_u8, len_u32_le, bytes[len]]
//   0x02 EXEC : [0x02, byte_u8]
//   0x03 CSI  : [0x03, action_u8, param_count_u8, params_u16_le[param_count],
//                interm_count_u8, interm_bytes[interm_count]]
//   0x04 OSC  : [0x04, param_count_u8, (len_u32_le, bytes[len]) * param_count]
//   0x05 ESC  : [0x05, byte_u8, interm_count_u8, interm_bytes[interm_count]]

struct PackedPerformer {
    out: Vec<u8>,
    text_header_pos: Option<usize>,
    text_has_non_ascii: bool,
}

impl PackedPerformer {
    fn new(capacity: usize) -> Self {
        Self {
            out: Vec::with_capacity(capacity),
            text_header_pos: None,
            text_has_non_ascii: false,
        }
    }

    #[inline]
    fn flush_text(&mut self) {
        if let Some(hdr) = self.text_header_pos.take() {
            let text_start = hdr + 6;
            let len = (self.out.len() - text_start) as u32;
            self.out[hdr + 1] = u8::from(self.text_has_non_ascii);
            self.out[hdr + 2..hdr + 6].copy_from_slice(&len.to_le_bytes());
            self.text_has_non_ascii = false;
        }
    }
}

impl Perform for PackedPerformer {
    #[inline]
    fn print(&mut self, c: char) {
        if self.text_header_pos.is_none() {
            let hdr = self.out.len();
            self.out.extend_from_slice(&[1, 0, 0, 0, 0, 0]);
            self.text_header_pos = Some(hdr);
            self.text_has_non_ascii = false;
        }
        if c.is_ascii() {
            self.out.push(c as u8);
        } else {
            self.text_has_non_ascii = true;
            let mut buf = [0u8; 4];
            self.out.extend_from_slice(c.encode_utf8(&mut buf).as_bytes());
        }
    }

    #[inline]
    fn execute(&mut self, byte: u8) {
        self.flush_text();
        self.out.push(2);
        self.out.push(byte);
    }

    #[inline]
    fn csi_dispatch(&mut self, params: &Params, intermediates: &[u8], ignore: bool, action: char) {
        if ignore {
            return;
        }
        self.flush_text();
        let p_count = params.len().min(255) as u8;
        self.out.push(3);
        self.out.push(action as u8);
        self.out.push(p_count);
        for sub in params.iter().take(p_count as usize) {
            let v = sub.first().copied().unwrap_or(0);
            self.out.extend_from_slice(&v.to_le_bytes());
        }
        let i_count = intermediates.len().min(255) as u8;
        self.out.push(i_count);
        self.out.extend_from_slice(&intermediates[..i_count as usize]);
    }

    #[inline]
    fn osc_dispatch(&mut self, params: &[&[u8]], _bell_terminated: bool) {
        self.flush_text();
        let p_count = params.len().min(255) as u8;
        self.out.push(4);
        self.out.push(p_count);
        for p in params.iter().take(p_count as usize) {
            let len = p.len() as u32;
            self.out.extend_from_slice(&len.to_le_bytes());
            self.out.extend_from_slice(p);
        }
    }

    #[inline]
    fn esc_dispatch(&mut self, intermediates: &[u8], ignore: bool, byte: u8) {
        if ignore {
            return;
        }
        self.flush_text();
        self.out.push(5);
        self.out.push(byte);
        let i_count = intermediates.len().min(255) as u8;
        self.out.push(i_count);
        self.out.extend_from_slice(&intermediates[..i_count as usize]);
    }
}

pub fn parse_vt_batch_packed(data: &[u8]) -> Vec<u8> {
    let mut parser = Parser::new();
    let mut performer = PackedPerformer::new(data.len().saturating_add(64));
    parser.advance(&mut performer, data);
    performer.flush_text();
    performer.out
}
