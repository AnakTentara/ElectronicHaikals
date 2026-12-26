mod rotator;

use eh_core::{context_packer, search_engine, tree_layout, wa_stitcher};
use rotator::{KeySeedInput, RotatorState};
use serde::Deserialize;
use std::io::{Read, Write};
use std::net::{TcpListener, TcpStream};
use std::sync::{Arc, Mutex};
use std::thread;

fn read_http_request(stream: &mut TcpStream) -> Option<(String, String, String)> {
    let mut buf = Vec::with_capacity(4096);
    let mut temp = [0u8; 4096];
    let mut header_end = None;
    let mut content_length = 0usize;

    loop {
        let n = stream.read(&mut temp).ok()?;
        if n == 0 {
            break;
        }
        buf.extend_from_slice(&temp[..n]);
        if header_end.is_none() {
            if let Some(pos) = buf.windows(4).position(|w| w == b"\r\n\r\n") {
                header_end = Some(pos + 4);
                let hdr = String::from_utf8_lossy(&buf[..pos]);
                for line in hdr.lines() {
                    let lower = line.to_ascii_lowercase();
                    if let Some(val) = lower.strip_prefix("content-length:") {
                        content_length = val.trim().parse::<usize>().unwrap_or(0);
                    }
                }
            }
        }
        if let Some(end) = header_end {
            if buf.len() >= end + content_length {
                break;
            }
        }
        if buf.len() > 25 * 1024 * 1024 {
            return None; // Guard 25MB max
        }
    }

    let end = header_end?;
    let header_str = String::from_utf8_lossy(&buf[..end]).to_string();
    let first_line = header_str.lines().next()?;
    let mut parts = first_line.split_whitespace();
    let method = parts.next()?.to_string();
    let path = parts.next()?.split('?').next().unwrap_or("/").to_string();
    let body_end = (end + content_length).min(buf.len());
    let body = String::from_utf8_lossy(&buf[end..body_end]).to_string();
    Some((method, path, body))
}

fn write_json(stream: &mut TcpStream, status: u16, json: &str) {
    let reason = match status {
        200 => "OK",
        400 => "Bad Request",
        404 => "Not Found",
        _ => "Internal Server Error",
    };
    let resp = format!(
        "HTTP/1.1 {} {}\r\nContent-Type: application/json; charset=utf-8\r\nContent-Length: {}\r\nConnection: close\r\n\r\n{}",
        status,
        reason,
        json.len(),
        json
    );
    let _ = stream.write_all(resp.as_bytes());
    let _ = stream.flush();
}

fn handle(mut stream: TcpStream, state: Arc<Mutex<RotatorState>>) {
    let Some((method, path, body)) = read_http_request(&mut stream) else {
        return;
    };

    if method == "GET" && path == "/health" {
        let now = rotator::now_ms();
        let out = serde_json::json!({
            "ok": true,
            "service": "eh_ai_engine",
            "lang": "rust",
            "version": "0.2.0",
            "ptDate": rotator::pt_date_string(now),
            "nextResetMs": rotator::next_pt_midnight_ms(now)
        });
        write_json(&mut stream, 200, &out.to_string());
        return;
    }

    if method == "GET" && path == "/v1/rotator/status" {
        let mut guard = state.lock().unwrap();
        let (pt_date, next_reset_ms, keys) = guard.snapshot();
        let out = serde_json::json!({
            "ok": true,
            "ptDate": pt_date,
            "nextResetMs": next_reset_ms,
            "keys": keys
        });
        write_json(&mut stream, 200, &out.to_string());
        return;
    }

    if method == "POST" && path == "/v1/rotator/sync" {
        #[derive(Deserialize)]
        struct Req {
            keys: Vec<KeySeedInput>,
        }
        match serde_json::from_str::<Req>(&body) {
            Ok(req) => {
                let mut guard = state.lock().unwrap();
                guard.sync_keys(req.keys);
                let (pt_date, next_reset_ms, keys) = guard.snapshot();
                write_json(
                    &mut stream,
                    200,
                    &serde_json::json!({ "ok": true, "ptDate": pt_date, "nextResetMs": next_reset_ms, "keys": keys }).to_string(),
                );
            }
            Err(e) => write_json(
                &mut stream,
                400,
                &serde_json::json!({ "ok": false, "error": e.to_string() }).to_string(),
            ),
        }
        return;
    }

    if method == "POST" && path == "/v1/rotator/reserve" {
        #[derive(Deserialize)]
        struct Req {
            #[serde(default)]
            est_tokens: u64,
            #[serde(default)]
            exclude_ids: Vec<String>,
        }
        match serde_json::from_str::<Req>(&body) {
            Ok(req) => {
                let mut guard = state.lock().unwrap();
                let res = guard.reserve(req.est_tokens, &req.exclude_ids);
                write_json(&mut stream, 200, &serde_json::to_string(&res).unwrap());
            }
            Err(e) => write_json(
                &mut stream,
                400,
                &serde_json::json!({ "ok": false, "error": e.to_string() }).to_string(),
            ),
        }
        return;
    }

    if method == "POST" && path == "/v1/rotator/reconcile" {
        #[derive(Deserialize)]
        struct Req {
            key_id: String,
            reservation_id: Option<String>,
            #[serde(default)]
            actual_tokens: u64,
            #[serde(default = "default_true")]
            charge_rpd: bool,
            new_status: Option<String>,
            #[serde(default)]
            cooldown_ms: u64,
        }
        fn default_true() -> bool { true }
        match serde_json::from_str::<Req>(&body) {
            Ok(req) => {
                let mut guard = state.lock().unwrap();
                let updated = guard.reconcile(
                    &req.key_id,
                    req.reservation_id.as_deref(),
                    req.actual_tokens,
                    req.charge_rpd,
                    req.new_status.as_deref(),
                    req.cooldown_ms,
                );
                write_json(
                    &mut stream,
                    200,
                    &serde_json::json!({ "ok": updated.is_some(), "key": updated }).to_string(),
                );
            }
            Err(e) => write_json(
                &mut stream,
                400,
                &serde_json::json!({ "ok": false, "error": e.to_string() }).to_string(),
            ),
        }
        return;
    }

    if method == "POST" && path == "/v1/tree/layout" {
        match serde_json::from_str::<Vec<tree_layout::TreeNodeInput>>(&body) {
            Ok(nodes) => {
                let out = tree_layout::compute_lr_layout(&nodes);
                write_json(&mut stream, 200, &serde_json::to_string(&out).unwrap());
            }
            Err(e) => write_json(
                &mut stream,
                400,
                &serde_json::json!({ "ok": false, "error": e.to_string() }).to_string(),
            ),
        }
        return;
    }

    if method == "POST" && path == "/v1/search/hybrid" {
        #[derive(Deserialize)]
        struct Req {
            query: String,
            docs: Vec<search_engine::SearchDocument>,
            limit: Option<usize>,
        }
        match serde_json::from_str::<Req>(&body) {
            Ok(req) => {
                let hits = search_engine::hybrid_search(&req.query, &req.docs, req.limit.unwrap_or(12));
                write_json(
                    &mut stream,
                    200,
                    &serde_json::json!({ "ok": true, "hits": hits }).to_string(),
                );
            }
            Err(e) => write_json(
                &mut stream,
                400,
                &serde_json::json!({ "ok": false, "error": e.to_string() }).to_string(),
            ),
        }
        return;
    }

    if method == "POST" && path == "/v1/wa/stitch" {
        match serde_json::from_str::<Vec<Vec<wa_stitcher::WaMessageItem>>>(&body) {
            Ok(batches) => {
                let out = wa_stitcher::stitch_wa_batches(&batches);
                write_json(&mut stream, 200, &serde_json::to_string(&out).unwrap());
            }
            Err(e) => write_json(
                &mut stream,
                400,
                &serde_json::json!({ "ok": false, "error": e.to_string() }).to_string(),
            ),
        }
        return;
    }

    if method == "POST" && path == "/v1/context/pack" {
        #[derive(Deserialize)]
        struct Req {
            summary_text: Option<String>,
            #[serde(default)]
            last_summary_end: usize,
            messages: Vec<context_packer::ChatSlot>,
        }
        match serde_json::from_str::<Req>(&body) {
            Ok(req) => {
                let out = context_packer::pack_25_slot_context(
                    req.summary_text.as_deref(),
                    req.last_summary_end,
                    &req.messages,
                );
                write_json(&mut stream, 200, &serde_json::to_string(&out).unwrap());
            }
            Err(e) => write_json(
                &mut stream,
                400,
                &serde_json::json!({ "ok": false, "error": e.to_string() }).to_string(),
            ),
        }
        return;
    }

    write_json(&mut stream, 404, r#"{"ok":false,"error":"Not found"}"#);
}

fn main() {
    let port = std::env::var("EH_RUST_PORT").unwrap_or_else(|_| "25101".to_string());
    let addr = format!("127.0.0.1:{}", port);
    let listener = TcpListener::bind(&addr).expect("Failed to bind eh_ai_engine loopback port");
    let state = Arc::new(Mutex::new(RotatorState::default()));
    println!("[eh_ai_engine] Rust engine listening on http://{}", addr);

    for incoming in listener.incoming() {
        if let Ok(stream) = incoming {
            let st = Arc::clone(&state);
            thread::spawn(move || handle(stream, st));
        }
    }
}
