//! High-throughput native protocol parsers for AI SSE streams and LSP/MCP JSON-RPC framing.

use serde::{Deserialize, Serialize};
use serde_json::Value;

// ── 1. Multi-Provider AI SSE Chunk Parser ───────────────────────────────────

#[derive(Debug, Deserialize)]
pub struct SseParseRequest {
    pub chunk: String,
    #[serde(default)]
    pub carry: String,
}

#[derive(Debug, Serialize)]
pub struct SseToolCallDelta {
    pub index: usize,
    #[serde(skip_serializing_if = "Option::is_none")]
    pub id: Option<String>,
    #[serde(skip_serializing_if = "Option::is_none")]
    pub name: Option<String>,
    #[serde(skip_serializing_if = "Option::is_none")]
    pub arguments_delta: Option<String>,
}

#[derive(Debug, Serialize)]
pub struct SseEventOut {
    pub kind: String, // "text" | "reasoning" | "tool_call" | "usage" | "done" | "error"
    #[serde(skip_serializing_if = "Option::is_none")]
    pub text: Option<String>,
    #[serde(skip_serializing_if = "Option::is_none")]
    pub tool_call: Option<SseToolCallDelta>,
    #[serde(skip_serializing_if = "Option::is_none")]
    pub prompt_tokens: Option<u64>,
    #[serde(skip_serializing_if = "Option::is_none")]
    pub completion_tokens: Option<u64>,
    #[serde(skip_serializing_if = "Option::is_none")]
    pub finish_reason: Option<String>,
}

#[derive(Debug, Serialize)]
pub struct SseParseResponse {
    pub ok: bool,
    pub events: Vec<SseEventOut>,
    pub remainder: String,
}

fn push_openai_delta(v: &Value, events: &mut Vec<SseEventOut>) {
    if let Some(usage) = v.get("usage") {
        let pt = usage
            .get("prompt_tokens")
            .or_else(|| usage.get("input_tokens"))
            .and_then(|x| x.as_u64());
        let ct = usage
            .get("completion_tokens")
            .or_else(|| usage.get("output_tokens"))
            .and_then(|x| x.as_u64());
        if pt.is_some() || ct.is_some() {
            events.push(SseEventOut {
                kind: "usage".into(),
                text: None,
                tool_call: None,
                prompt_tokens: pt,
                completion_tokens: ct,
                finish_reason: None,
            });
        }
    }

    if let Some(err) = v.get("error") {
        let msg = err
            .get("message")
            .and_then(|m| m.as_str())
            .map(|s| s.to_string())
            .unwrap_or_else(|| err.to_string());
        events.push(SseEventOut {
            kind: "error".into(),
            text: Some(msg),
            tool_call: None,
            prompt_tokens: None,
            completion_tokens: None,
            finish_reason: None,
        });
        return;
    }

    // OpenAI Chat Completions format
    if let Some(choices) = v.get("choices").and_then(|c| c.as_array()) {
        for ch in choices {
            if let Some(delta) = ch.get("delta") {
                if let Some(r) = delta
                    .get("reasoning_content")
                    .or_else(|| delta.get("reasoning"))
                    .and_then(|s| s.as_str())
                {
                    if !r.is_empty() {
                        events.push(SseEventOut {
                            kind: "reasoning".into(),
                            text: Some(r.to_string()),
                            tool_call: None,
                            prompt_tokens: None,
                            completion_tokens: None,
                            finish_reason: None,
                        });
                    }
                }
                if let Some(t) = delta.get("content").and_then(|s| s.as_str()) {
                    if !t.is_empty() {
                        events.push(SseEventOut {
                            kind: "text".into(),
                            text: Some(t.to_string()),
                            tool_call: None,
                            prompt_tokens: None,
                            completion_tokens: None,
                            finish_reason: None,
                        });
                    }
                }
                if let Some(tcs) = delta.get("tool_calls").and_then(|a| a.as_array()) {
                    for tc in tcs {
                        let idx = tc.get("index").and_then(|i| i.as_u64()).unwrap_or(0) as usize;
                        let id = tc.get("id").and_then(|s| s.as_str()).map(String::from);
                        let func = tc.get("function");
                        let name = func
                            .and_then(|f| f.get("name"))
                            .and_then(|s| s.as_str())
                            .map(String::from);
                        let args = func
                            .and_then(|f| f.get("arguments"))
                            .and_then(|s| s.as_str())
                            .map(String::from);
                        events.push(SseEventOut {
                            kind: "tool_call".into(),
                            text: None,
                            tool_call: Some(SseToolCallDelta {
                                index: idx,
                                id,
                                name,
                                arguments_delta: args,
                            }),
                            prompt_tokens: None,
                            completion_tokens: None,
                            finish_reason: None,
                        });
                    }
                }
            }
            if let Some(fr) = ch.get("finish_reason").and_then(|s| s.as_str()) {
                if !fr.is_empty() && fr != "null" {
                    events.push(SseEventOut {
                        kind: "done".into(),
                        text: None,
                        tool_call: None,
                        prompt_tokens: None,
                        completion_tokens: None,
                        finish_reason: Some(fr.to_string()),
                    });
                }
            }
        }
        return;
    }

    // Anthropic Messages / OpenAI Responses format
    if let Some(etype) = v.get("type").and_then(|t| t.as_str()) {
        match etype {
            "content_block_delta" => {
                if let Some(delta) = v.get("delta") {
                    let dtype = delta.get("type").and_then(|s| s.as_str()).unwrap_or("");
                    if dtype == "text_delta" {
                        if let Some(t) = delta.get("text").and_then(|s| s.as_str()) {
                            events.push(SseEventOut {
                                kind: "text".into(),
                                text: Some(t.to_string()),
                                tool_call: None,
                                prompt_tokens: None,
                                completion_tokens: None,
                                finish_reason: None,
                            });
                        }
                    } else if dtype == "thinking_delta" {
                        if let Some(t) = delta.get("thinking").and_then(|s| s.as_str()) {
                            events.push(SseEventOut {
                                kind: "reasoning".into(),
                                text: Some(t.to_string()),
                                tool_call: None,
                                prompt_tokens: None,
                                completion_tokens: None,
                                finish_reason: None,
                            });
                        }
                    } else if dtype == "input_json_delta" {
                        let idx = v.get("index").and_then(|i| i.as_u64()).unwrap_or(0) as usize;
                        if let Some(pj) = delta.get("partial_json").and_then(|s| s.as_str()) {
                            events.push(SseEventOut {
                                kind: "tool_call".into(),
                                text: None,
                                tool_call: Some(SseToolCallDelta {
                                    index: idx,
                                    id: None,
                                    name: None,
                                    arguments_delta: Some(pj.to_string()),
                                }),
                                prompt_tokens: None,
                                completion_tokens: None,
                                finish_reason: None,
                            });
                        }
                    }
                }
            }
            "response.output_text.delta" => {
                if let Some(t) = v.get("delta").and_then(|s| s.as_str()) {
                    events.push(SseEventOut {
                        kind: "text".into(),
                        text: Some(t.to_string()),
                        tool_call: None,
                        prompt_tokens: None,
                        completion_tokens: None,
                        finish_reason: None,
                    });
                }
            }
            "message_stop" | "response.completed" => {
                events.push(SseEventOut {
                    kind: "done".into(),
                    text: None,
                    tool_call: None,
                    prompt_tokens: None,
                    completion_tokens: None,
                    finish_reason: Some("stop".into()),
                });
            }
            _ => {}
        }
        return;
    }

    // Gemini generateContent SSE format
    if let Some(cands) = v.get("candidates").and_then(|c| c.as_array()) {
        for cand in cands {
            if let Some(parts) = cand
                .get("content")
                .and_then(|c| c.get("parts"))
                .and_then(|p| p.as_array())
            {
                for part in parts {
                    if let Some(t) = part.get("text").and_then(|s| s.as_str()) {
                        let is_thought = part
                            .get("thought")
                            .and_then(|b| b.as_bool())
                            .unwrap_or(false);
                        events.push(SseEventOut {
                            kind: if is_thought { "reasoning" } else { "text" }.into(),
                            text: Some(t.to_string()),
                            tool_call: None,
                            prompt_tokens: None,
                            completion_tokens: None,
                            finish_reason: None,
                        });
                    }
                }
            }
        }
    }
}

pub fn run_sse_parse(req: SseParseRequest) -> SseParseResponse {
    let mut combined = String::with_capacity(req.carry.len() + req.chunk.len());
    combined.push_str(&req.carry);
    combined.push_str(&req.chunk);

    let mut events = Vec::new();
    let mut last_nl = 0usize;

    for (idx, b) in combined.bytes().enumerate() {
        if b == b'\n' {
            let line = combined[last_nl..idx].trim_end_matches('\r').trim();
            last_nl = idx + 1;
            if let Some(payload) = line.strip_prefix("data:") {
                let data = payload.trim();
                if data.is_empty() {
                    continue;
                }
                if data == "[DONE]" {
                    events.push(SseEventOut {
                        kind: "done".into(),
                        text: None,
                        tool_call: None,
                        prompt_tokens: None,
                        completion_tokens: None,
                        finish_reason: Some("stop".into()),
                    });
                    continue;
                }
                if let Ok(val) = serde_json::from_str::<Value>(data) {
                    push_openai_delta(&val, &mut events);
                }
            }
        }
    }

    let remainder = combined[last_nl..].to_string();
    SseParseResponse {
        ok: true,
        events,
        remainder,
    }
}

// ── 2. LSP / MCP Content-Length JSON-RPC Framer ─────────────────────────────

#[derive(Debug, Serialize)]
pub struct LspFrameExtractResponse {
    pub ok: bool,
    pub messages: Vec<String>,
    pub consumed_bytes: usize,
}

fn find_header_end(buf: &[u8]) -> Option<usize> {
    buf.windows(4).position(|w| w == b"\r\n\r\n")
}

pub fn run_lsp_frame_extract(data: &[u8]) -> LspFrameExtractResponse {
    let mut messages = Vec::new();
    let mut offset = 0usize;

    while offset < data.len() {
        let slice = &data[offset..];
        let Some(hdr_end) = find_header_end(slice) else {
            break;
        };
        let header_str = std::str::from_utf8(&slice[..hdr_end]).unwrap_or("");
        let mut content_len: Option<usize> = None;
        for line in header_str.split("\r\n") {
            if let Some((k, v)) = line.split_once(':') {
                if k.trim().eq_ignore_ascii_case("Content-Length") {
                    content_len = v.trim().parse::<usize>().ok();
                }
            }
        }
        let body_start = hdr_end + 4;
        let Some(len) = content_len else {
            // Skip malformed header
            offset += body_start;
            continue;
        };
        if slice.len() < body_start + len {
            break;
        }
        let body = &slice[body_start..body_start + len];
        messages.push(String::from_utf8_lossy(body).to_string());
        offset += body_start + len;
    }

    LspFrameExtractResponse {
        ok: true,
        messages,
        consumed_bytes: offset,
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn test_sse_parse_openai_and_carry() {
        let chunk = "data: {\"choices\":[{\"delta\":{\"content\":\"Hello \"}}]}\n\ndata: {\"choices\":[{\"delta\":{\"content\":\"world\"}}]}\ndata: [DO";
        let r1 = run_sse_parse(SseParseRequest {
            chunk: chunk.into(),
            carry: String::new(),
        });
        assert!(r1.ok);
        assert_eq!(r1.events.len(), 2);
        assert_eq!(r1.events[0].text.as_deref(), Some("Hello "));
        assert_eq!(r1.remainder, "data: [DO");

        let r2 = run_sse_parse(SseParseRequest {
            chunk: "NE]\n".into(),
            carry: r1.remainder,
        });
        assert_eq!(r2.events.len(), 1);
        assert_eq!(r2.events[0].kind, "done");
    }

    #[test]
    fn test_lsp_frame_extract() {
        let msg1 = r#"{"jsonrpc":"2.0","id":1,"result":{}}"#;
        let msg2 = r#"{"jsonrpc":"2.0","method":"exit"}"#;
        let mut raw = Vec::new();
        raw.extend_from_slice(format!("Content-Length: {}\r\n\r\n{}", msg1.len(), msg1).as_bytes());
        raw.extend_from_slice(format!("Content-Length: {}\r\n\r\n{}", msg2.len(), msg2).as_bytes());
        raw.extend_from_slice(b"Content-Length: 99\r\n\r\n{\"partial\":");

        let out = run_lsp_frame_extract(&raw);
        assert!(out.ok);
        assert_eq!(out.messages.len(), 2);
        assert_eq!(out.messages[0], msg1);
        assert_eq!(out.messages[1], msg2);
        assert!(out.consumed_bytes < raw.len());
    }
}
