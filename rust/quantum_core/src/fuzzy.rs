use nucleo_matcher::pattern::{CaseMatching, Normalization, Pattern};
use nucleo_matcher::{Config, Matcher, Utf32Str};
use serde::{Deserialize, Serialize};

#[derive(Debug, Deserialize)]
pub struct FuzzyRequest {
    pub query: String,
    pub items: Vec<String>,
    #[serde(default = "default_limit")]
    pub limit: usize,
    #[serde(default)]
    pub case_sensitive: bool,
}

fn default_limit() -> usize {
    50
}

#[derive(Debug, Serialize)]
pub struct FuzzyHit {
    pub index: usize,
    pub score: u32,
    pub indices: Vec<u32>,
}

#[derive(Debug, Serialize)]
pub struct FuzzyResponse {
    pub ok: bool,
    pub hits: Vec<FuzzyHit>,
}

pub fn run_fuzzy_match(req: FuzzyRequest) -> FuzzyResponse {
    let query = req.query.trim();
    if query.is_empty() {
        let hits = (0..req.items.len().min(req.limit))
            .map(|i| FuzzyHit {
                index: i,
                score: 0,
                indices: Vec::new(),
            })
            .collect();
        return FuzzyResponse { ok: true, hits };
    }

    let mut matcher = Matcher::new(Config::DEFAULT.match_paths());
    let case_mode = if req.case_sensitive {
        CaseMatching::Respect
    } else {
        CaseMatching::Smart
    };
    let pattern = Pattern::parse(query, case_mode, Normalization::Smart);
    let mut buf = Vec::new();
    let mut indices = Vec::new();
    let mut hits: Vec<FuzzyHit> = Vec::new();

    for (idx, item) in req.items.iter().enumerate() {
        buf.clear();
        indices.clear();
        let haystack = Utf32Str::new(item, &mut buf);
        if let Some(score) = pattern.indices(haystack, &mut matcher, &mut indices) {
            indices.sort_unstable();
            indices.dedup();
            hits.push(FuzzyHit {
                index: idx,
                score,
                indices: indices.clone(),
            });
        }
    }

    hits.sort_by(|a, b| b.score.cmp(&a.score).then_with(|| a.index.cmp(&b.index)));
    hits.truncate(req.limit.max(1));

    FuzzyResponse { ok: true, hits }
}
