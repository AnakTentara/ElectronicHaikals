use serde::{Deserialize, Serialize};

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct ChatSlot {
    pub seq_num: usize,
    pub role: String,
    pub content: String,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct PackedContext {
    pub slots: Vec<ChatSlot>,
    pub total_slots: usize,
    pub needs_summary: bool,
    pub summary_range_start: Option<usize>,
    pub summary_range_end: Option<usize>,
    pub estimated_tokens: usize,
}

/// Fast BPE-approximate token count tuned for Indonesian/English mixed chat.
pub fn estimate_tokens(text: &str) -> usize {
    let chars = text.chars().count();
    if chars == 0 {
        return 0;
    }
    ((chars as f32) / 3.6).ceil() as usize + 4
}

/// Enforces strict 25-slot rolling context:
/// - Before turn 25: raw messages [1..=N].
/// - At turn 25 (or every 24 new messages after last_summary_end): flags needs_summary = true.
/// - Turn 26+: Slot 1 = cumulative summary, Slots 2..=25 = latest 24 messages (total <= 25).
pub fn pack_25_slot_context(
    summary_text: Option<&str>,
    last_summary_end: usize,
    messages: &[ChatSlot],
) -> PackedContext {
    let latest_seq = messages.last().map(|m| m.seq_num).unwrap_or(0);
    let unsummarized_count = latest_seq.saturating_sub(last_summary_end);
    let needs_summary = (last_summary_end == 0 && latest_seq >= 25)
        || (last_summary_end > 0 && unsummarized_count >= 24);

    let (summary_range_start, summary_range_end) = if needs_summary {
        (Some(if last_summary_end == 0 { 1 } else { last_summary_end + 1 }), Some(latest_seq))
    } else {
        (None, None)
    };

    let mut slots: Vec<ChatSlot> = Vec::with_capacity(25);
    if let Some(s) = summary_text {
        if !s.trim().is_empty() {
            slots.push(ChatSlot {
                seq_num: 0,
                role: "system_summary".to_string(),
                content: s.trim().to_string(),
            });
        }
    }

    let remaining = 25usize.saturating_sub(slots.len());
    let start_idx = messages.len().saturating_sub(remaining);
    for msg in &messages[start_idx..] {
        slots.push(msg.clone());
    }

    let estimated_tokens: usize = slots.iter().map(|s| estimate_tokens(&s.content)).sum();
    let total_slots = slots.len();

    PackedContext {
        slots,
        total_slots,
        needs_summary,
        summary_range_start,
        summary_range_end,
        estimated_tokens,
    }
}
