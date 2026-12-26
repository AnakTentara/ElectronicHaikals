use serde::{Deserialize, Serialize};

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct WaMessageItem {
    #[serde(default)]
    pub screenshot_index: usize,
    pub sender: String, // ME | PARTNER | UNKNOWN
    #[serde(default = "default_conf")]
    pub sender_confidence: f32,
    #[serde(default)]
    pub date_iso: String,
    #[serde(default)]
    pub time_text: String,
    #[serde(default = "default_media")]
    pub media_type: String,
    #[serde(default)]
    pub quoted_text: String,
    #[serde(default)]
    pub body_text: String,
    #[serde(default)]
    pub side: String, // left | right
    #[serde(default)]
    pub has_checkmark: bool,
    #[serde(default)]
    pub bubble_tone: String, // green | gray | white
}

fn default_conf() -> f32 { 0.85 }
fn default_media() -> String { "text".to_string() }

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct WaStitchResult {
    pub messages: Vec<WaMessageItem>,
    pub duplicates_removed: usize,
    pub low_confidence_count: usize,
}

fn fingerprint(m: &WaMessageItem) -> String {
    let body = m.body_text.trim().to_lowercase().split_whitespace().collect::<Vec<&str>>().join(" ");
    let time = m.time_text.trim().replace('.', ":");
    format!("{}|{}|{}|{}", m.sender.to_uppercase(), time, m.media_type.to_lowercase(), body)
}

/// Dual-signal verification: Haikal's rule says right + checkmark (even for sticker/img/vid/audio)
/// or green bubble = ME; left + no checkmark (gray/white bubble) = PARTNER.
pub fn verify_sender_signals(mut msg: WaMessageItem) -> WaMessageItem {
    let mut score_me = 0.0_f32;
    let mut score_partner = 0.0_f32;

    match msg.side.to_lowercase().as_str() {
        "right" => score_me += 0.45,
        "left" => score_partner += 0.45,
        _ => {}
    }
    if msg.has_checkmark {
        score_me += 0.45;
    } else if msg.side.eq_ignore_ascii_case("left") {
        score_partner += 0.35;
    }
    match msg.bubble_tone.to_lowercase().as_str() {
        "green" => score_me += 0.25,
        "gray" | "grey" | "white" => score_partner += 0.20,
        _ => {}
    }

    if score_me > 0.0 || score_partner > 0.0 {
        if score_me >= score_partner + 0.15 {
            if msg.sender.eq_ignore_ascii_case("PARTNER") {
                msg.sender_confidence = msg.sender_confidence.min(0.62);
            } else {
                msg.sender = "ME".to_string();
                msg.sender_confidence = score_me.clamp(0.70, 0.99);
            }
        } else if score_partner >= score_me + 0.15 {
            if msg.sender.eq_ignore_ascii_case("ME") {
                msg.sender_confidence = msg.sender_confidence.min(0.62);
            } else {
                msg.sender = "PARTNER".to_string();
                msg.sender_confidence = score_partner.clamp(0.70, 0.99);
            }
        } else {
            msg.sender_confidence = msg.sender_confidence.min(0.58);
        }
    }
    msg
}

/// Stitches overlapping multi-screenshot WhatsApp transcripts into one deduplicated timeline.
pub fn stitch_wa_batches(batches: &[Vec<WaMessageItem>]) -> WaStitchResult {
    let mut merged: Vec<WaMessageItem> = Vec::new();
    let mut duplicates_removed = 0usize;
    let mut last_date = String::new();

    for (batch_idx, batch) in batches.iter().enumerate() {
        let mut normalized: Vec<WaMessageItem> = batch
            .iter()
            .cloned()
            .map(|mut m| {
                m.screenshot_index = batch_idx;
                if !m.date_iso.trim().is_empty() {
                    last_date = m.date_iso.trim().to_string();
                } else if !last_date.is_empty() {
                    m.date_iso = last_date.clone();
                }
                verify_sender_signals(m)
            })
            .collect();

        if merged.is_empty() {
            merged.append(&mut normalized);
            continue;
        }

        // Longest suffix-of-merged == prefix-of-normalized overlap match
        let max_k = merged.len().min(normalized.len()).min(15);
        let mut overlap = 0usize;
        for k in (1..=max_k).rev() {
            let mut all_match = true;
            for i in 0..k {
                let a = fingerprint(&merged[merged.len() - k + i]);
                let b = fingerprint(&normalized[i]);
                if a != b {
                    all_match = false;
                    break;
                }
            }
            if all_match {
                overlap = k;
                break;
            }
        }

        duplicates_removed += overlap;
        for msg in normalized.into_iter().skip(overlap) {
            // Also guard against identical immediate repeats across adjacent screenshots
            if let Some(prev) = merged.last() {
                if fingerprint(prev) == fingerprint(&msg) && prev.date_iso == msg.date_iso {
                    duplicates_removed += 1;
                    continue;
                }
            }
            merged.push(msg);
        }
    }

    let low_confidence_count = merged.iter().filter(|m| m.sender_confidence < 0.70).count();
    WaStitchResult {
        messages: merged,
        duplicates_removed,
        low_confidence_count,
    }
}
