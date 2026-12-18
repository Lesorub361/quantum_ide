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
