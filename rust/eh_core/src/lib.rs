pub mod context_packer;
pub mod search_engine;
pub mod tree_layout;
pub mod wa_stitcher;

use std::ffi::{CStr, CString};
use std::os::raw::c_char;
use std::panic;

fn wrap_json_ffi<F>(input: *const c_char, f: F) -> *mut c_char
where
    F: FnOnce(&str) -> Result<String, String> + panic::UnwindSafe,
{
    let result = panic::catch_unwind(|| {
        if input.is_null() {
            return Err("Null input pointer".to_string());
        }
        let cstr = unsafe { CStr::from_ptr(input) };
        let s = cstr.to_str().map_err(|e| format!("Invalid UTF-8: {}", e))?;
        f(s)
    });

    let payload = match result {
        Ok(Ok(data)) => format!(r#"{{"ok":true,"data":{}}}"#, data),
        Ok(Err(err)) => serde_json::json!({ "ok": false, "error": err }).to_string(),
        Err(_) => r#"{"ok":false,"error":"Rust panic caught safely"}"#.to_string(),
    };

    CString::new(payload)
        .unwrap_or_else(|_| CString::new(r#"{"ok":false,"error":"CString failure"}"#).unwrap())
        .into_raw()
}

#[no_mangle]
pub extern "C" fn eh_free_string(ptr: *mut c_char) {
    if !ptr.is_null() {
        unsafe {
            let _ = CString::from_raw(ptr);
        }
    }
}

#[no_mangle]
pub extern "C" fn eh_layout_tree_json(input: *const c_char) -> *mut c_char {
    wrap_json_ffi(input, |raw| {
        let nodes: Vec<tree_layout::TreeNodeInput> =
            serde_json::from_str(raw).map_err(|e| e.to_string())?;
        let out = tree_layout::compute_lr_layout(&nodes);
        serde_json::to_string(&out).map_err(|e| e.to_string())
    })
}

#[no_mangle]
pub extern "C" fn eh_search_hybrid_json(input: *const c_char) -> *mut c_char {
    wrap_json_ffi(input, |raw| {
        #[derive(serde::Deserialize)]
        struct Req {
            query: String,
            docs: Vec<search_engine::SearchDocument>,
            limit: Option<usize>,
        }
        let req: Req = serde_json::from_str(raw).map_err(|e| e.to_string())?;
        let hits = search_engine::hybrid_search(&req.query, &req.docs, req.limit.unwrap_or(10));
        serde_json::to_string(&hits).map_err(|e| e.to_string())
    })
}

#[no_mangle]
pub extern "C" fn eh_stitch_wa_json(input: *const c_char) -> *mut c_char {
    wrap_json_ffi(input, |raw| {
        let batches: Vec<Vec<wa_stitcher::WaMessageItem>> =
            serde_json::from_str(raw).map_err(|e| e.to_string())?;
        let res = wa_stitcher::stitch_wa_batches(&batches);
        serde_json::to_string(&res).map_err(|e| e.to_string())
    })
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn lr_tree_places_children_to_the_right() {
        let nodes = vec![
            tree_layout::TreeNodeInput {
                id: "root".into(),
                parent_id: None,
                kind: "root".into(),
                label: "Profil Dia".into(),
                color_hex: "#2563EB".into(),
                width: 0.0,
                height: 0.0,
            },
            tree_layout::TreeNodeInput {
                id: "cat1".into(),
                parent_id: Some("root".into()),
                kind: "category".into(),
                label: "Ketika Jalan Jalan".into(),
                color_hex: "#16A34A".into(),
                width: 0.0,
                height: 0.0,
            },
        ];
        let res = tree_layout::compute_lr_layout(&nodes);
        assert_eq!(res.nodes.len(), 2);
        assert_eq!(res.edges.len(), 1);
        assert!(res.nodes[1].x > res.nodes[0].x + res.nodes[0].width);
    }

    #[test]
    fn hybrid_search_handles_indonesian_slang_and_typos() {
        let docs = vec![
            search_engine::SearchDocument {
                id: "r1".into(),
                doc_type: "rule".into(),
                title: "Jangan menawarkan saat jalan".into(),
                body: "Langsung kasih agar dianggap hadiah".into(),
                category: "Ketika Jalan Jalan".into(),
                mood_type: "umum".into(),
            },
            search_engine::SearchDocument {
                id: "r2".into(),
                doc_type: "rule".into(),
                title: "Saat menangis merasa bersalah".into(),
                body: "Jangan dimarahi balik, tenangkan dan validasi".into(),
                category: "Saat Ngambek".into(),
                mood_type: "menangis_merasa_bersalah".into(),
            },
        ];
        let hits = search_engine::hybrid_search("dia ngmbek krn dimarahin", &docs, 5);
        assert!(!hits.is_empty());
        assert_eq!(hits[0].id, "r2");
    }

    #[test]
    fn wa_stitcher_deduplicates_overlap_and_checks_sender() {
        let b1 = vec![
            wa_stitcher::WaMessageItem {
                screenshot_index: 0,
                sender: "PARTNER".into(),
                sender_confidence: 0.9,
                date_iso: "2026-12-18".into(),
                time_text: "21:14".into(),
                media_type: "text".into(),
                quoted_text: "".into(),
                body_text: "gausah nawarin".into(),
                side: "left".into(),
                has_checkmark: false,
                bubble_tone: "gray".into(),
            },
            wa_stitcher::WaMessageItem {
                screenshot_index: 0,
                sender: "ME".into(),
                sender_confidence: 0.9,
                date_iso: "2026-12-18".into(),
                time_text: "21:15".into(),
                media_type: "text".into(),
                quoted_text: "".into(),
                body_text: "iya maaf".into(),
                side: "right".into(),
                has_checkmark: true,
                bubble_tone: "green".into(),
            },
        ];
        let b2 = vec![
            b1[1].clone(),
            wa_stitcher::WaMessageItem {
                screenshot_index: 1,
                sender: "PARTNER".into(),
                sender_confidence: 0.9,
                date_iso: "".into(),
                time_text: "21:16".into(),
                media_type: "sticker".into(),
                quoted_text: "".into(),
                body_text: "[stiker]".into(),
                side: "right".into(),
                has_checkmark: true,
                bubble_tone: "".into(),
            },
        ];
        let stitched = wa_stitcher::stitch_wa_batches(&[b1, b2]);
        assert_eq!(stitched.messages.len(), 3);
        assert_eq!(stitched.duplicates_removed, 1);
        assert_eq!(stitched.messages[2].date_iso, "2026-12-18");
        assert!(stitched.messages[2].sender_confidence < 0.70);
    }

    #[test]
    fn context_packer_caps_at_25_slots_and_flags_summary() {
        let msgs: Vec<context_packer::ChatSlot> = (1..=25)
            .map(|i| context_packer::ChatSlot {
                seq_num: i,
                role: if i % 2 == 1 { "user".into() } else { "assistant".into() },
                content: format!("pesan ke-{}", i),
            })
            .collect();
        let p = context_packer::pack_25_slot_context(None, 0, &msgs);
        assert!(p.needs_summary);
        assert_eq!(p.total_slots, 25);

        let mut msgs26 = msgs;
        msgs26.push(context_packer::ChatSlot {
            seq_num: 26,
            role: "user".into(),
            content: "pesan ke-26".into(),
        });
        let p2 = context_packer::pack_25_slot_context(Some("Ringkasan 1-25"), 25, &msgs26);
        assert!(!p2.needs_summary);
        assert_eq!(p2.total_slots, 25);
        assert_eq!(p2.slots[0].role, "system_summary");
        assert_eq!(p2.slots[24].seq_num, 26);
    }
}
