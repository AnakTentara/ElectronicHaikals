use serde::{Deserialize, Serialize};
use std::collections::{HashMap, HashSet};

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct SearchDocument {
    pub id: String,
    pub doc_type: String,
    pub title: String,
    pub body: String,
    #[serde(default)]
    pub category: String,
    #[serde(default)]
    pub mood_type: String,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct SearchHit {
    pub id: String,
    pub doc_type: String,
    pub title: String,
    pub score: f32,
    pub matched_terms: Vec<String>,
}

fn normalize_id_text(raw: &str) -> String {
    let lower = raw.to_lowercase();
    let mut out = String::with_capacity(lower.len());
    for ch in lower.chars() {
        if ch.is_alphanumeric() || ch.is_whitespace() {
            out.push(ch);
        } else {
            out.push(' ');
        }
    }
    // Lightweight Indonesian colloquial normalization
    let tokens: Vec<String> = out
        .split_whitespace()
        .map(|t| match t {
            "yg" => "yang",
            "gak" | "ga" | "ngga" | "nggak" | "g" | "gx" => "tidak",
            "jd" | "jdi" => "jadi",
            "dgn" | "sm" | "ama" => "dengan",
            "bgt" => "banget",
            "klo" | "kl" | "kalau" => "kalau",
            "trs" => "terus",
            "udh" | "udah" => "sudah",
            "krn" | "krna" | "karna" => "karena",
            "ngmbek" | "ngambeknya" => "ngambek",
            "marahin" | "dimarahin" => "marah",
            "nangis" | "menangis" => "menangis",
            "hadiahin" => "hadiah",
            "jln" => "jalan",
            other => other,
        })
        .map(|s| s.to_string())
        .collect();
    tokens.join(" ")
}

fn trigrams(text: &str) -> HashSet<String> {
    let s = format!("  {}  ", text.trim());
    let chars: Vec<char> = s.chars().collect();
    let mut set = HashSet::new();
    if chars.len() < 3 {
        if !text.trim().is_empty() {
            set.insert(text.trim().to_string());
        }
        return set;
    }
    for win in chars.windows(3) {
        set.insert(win.iter().collect());
    }
    set
}

fn trigram_jaccard(a: &str, b: &str) -> f32 {
    let ta = trigrams(a);
    let tb = trigrams(b);
    if ta.is_empty() || tb.is_empty() {
        return 0.0;
    }
    let inter = ta.intersection(&tb).count() as f32;
    let uni = ta.union(&tb).count() as f32;
    if uni == 0.0 { 0.0 } else { inter / uni }
}

/// Hybrid BM25 + Trigram fuzzy ranking tailored for Indonesian relationship rules & chat logs.
pub fn hybrid_search(query: &str, docs: &[SearchDocument], limit: usize) -> Vec<SearchHit> {
    if docs.is_empty() || query.trim().is_empty() {
        return vec![];
    }
    let q_norm = normalize_id_text(query);
    let q_terms: Vec<String> = q_norm
        .split_whitespace()
        .filter(|t| t.len() >= 2)
        .map(|s| s.to_string())
        .collect();
    if q_terms.is_empty() {
        return vec![];
    }

    let doc_texts: Vec<String> = docs
        .iter()
        .map(|d| normalize_id_text(&format!("{} {} {} {}", d.title, d.category, d.mood_type, d.body)))
        .collect();
    let doc_tokens: Vec<Vec<&str>> = doc_texts
        .iter()
        .map(|t| t.split_whitespace().collect::<Vec<&str>>())
        .collect();

    let n_docs = docs.len() as f32;
    let avg_dl = (doc_tokens.iter().map(|t| t.len()).sum::<usize>() as f32 / n_docs).max(1.0);

    let mut df: HashMap<&str, usize> = HashMap::new();
    for term in &q_terms {
        let mut count = 0;
        for toks in &doc_tokens {
            if toks.iter().any(|tok| *tok == term.as_str() || tok.contains(term.as_str())) {
                count += 1;
            }
        }
        df.insert(term.as_str(), count);
    }

    let k1 = 1.5_f32;
    let b = 0.75_f32;
    let mut hits: Vec<SearchHit> = Vec::new();

    for (idx, doc) in docs.iter().enumerate() {
        let toks = &doc_tokens[idx];
        let dl = toks.len() as f32;
        let mut bm25 = 0.0_f32;
        let mut matched: Vec<String> = Vec::new();
        let title_norm = normalize_id_text(&doc.title);

        for term in &q_terms {
            let mut tf = 0.0_f32;
            for tok in toks {
                if *tok == term.as_str() {
                    tf += 1.0;
                } else if tok.contains(term.as_str()) || term.contains(*tok) && tok.len() >= 3 {
                    tf += 0.55;
                }
            }
            if title_norm.contains(term.as_str()) {
                tf += 1.3; // title boost
            }
            if tf > 0.0 {
                matched.push(term.clone());
                let df_t = *df.get(term.as_str()).unwrap_or(&0) as f32;
                let idf = ((n_docs - df_t + 0.5) / (df_t + 0.5) + 1.0).ln().max(0.1);
                let num = tf * (k1 + 1.0);
                let den = tf + k1 * (1.0 - b + b * (dl / avg_dl));
                bm25 += idf * (num / den);
            }
        }

        let fuzzy = trigram_jaccard(&q_norm, &doc_texts[idx]) * 3.0;
        let title_fuzzy = trigram_jaccard(&q_norm, &title_norm) * 2.2;
        let total = bm25 + fuzzy + title_fuzzy;

        if total >= 0.45 {
            hits.push(SearchHit {
                id: doc.id.clone(),
                doc_type: doc.doc_type.clone(),
                title: doc.title.clone(),
                score: (total * 1000.0).round() / 1000.0,
                matched_terms: matched,
            });
        }
    }

    hits.sort_by(|a, b| b.score.partial_cmp(&a.score).unwrap_or(std::cmp::Ordering::Equal));
    hits.truncate(limit.max(1));
    hits
}
