use serde::{Deserialize, Serialize};
use std::collections::HashMap;
use std::time::{SystemTime, UNIX_EPOCH};

pub fn now_ms() -> u64 {
    SystemTime::now()
        .duration_since(UNIX_EPOCH)
        .unwrap_or_default()
        .as_millis() as u64
}

fn is_leap(y: i64) -> bool {
    (y % 4 == 0 && y % 100 != 0) || (y % 400 == 0)
}

/// Converts unix seconds to (year, month 1..=12, day 1..=31, weekday 0=Sun..6=Sat).
fn civil_from_days(z: i64) -> (i64, u32, u32) {
    let z = z + 719468;
    let era = if z >= 0 { z } else { z - 146096 } / 146097;
    let doe = (z - era * 146097) as u64;
    let yoe = (doe - doe / 1460 + doe / 36524 - doe / 146096) / 365;
    let y = yoe as i64 + era * 400;
    let doy = doe - (365 * yoe + yoe / 4 - yoe / 100);
    let mp = (5 * doy + 2) / 153;
    let d = (doy - (153 * mp + 2) / 5 + 1) as u32;
    let m = (if mp < 10 { mp + 3 } else { mp - 9 }) as u32;
    let y = if m <= 2 { y + 1 } else { y };
    (y, m, d)
}

fn days_from_civil(y: i64, m: u32, d: u32) -> i64 {
    let y = y - if m <= 2 { 1 } else { 0 };
    let era = if y >= 0 { y } else { y - 399 } / 400;
    let yoe = (y - era * 400) as u64;
    let m = m as u64;
    let d = d as u64;
    let doy = (153 * (if m > 2 { m - 3 } else { m + 9 }) + 2) / 5 + d - 1;
    let doe = yoe * 365 + yoe / 4 - yoe / 100 + doy;
    era * 146097 + doe as i64 - 719468
}

/// Day of month (1..=31) for the nth Sunday (1-indexed) of (year, month).
fn nth_sunday(year: i64, month: u32, n: u32) -> u32 {
    let days = days_from_civil(year, month, 1);
    // 1970-01-01 was Thursday (4)
    let dow = (days + 4).rem_euclid(7) as u32; // 0 = Sunday
    let first_sun = if dow == 0 { 1 } else { 8 - dow };
    first_sun + (n - 1) * 7
}

/// Exact America/Los_Angeles (US Pacific Time) offset in hours (-7 PDT, -8 PST).
pub fn pacific_offset_hours(unix_secs: i64) -> i64 {
    let days = unix_secs.div_euclid(86400);
    let (year, _, _) = civil_from_days(days);
    let dst_start_day = nth_sunday(year, 3, 2);
    let dst_end_day = nth_sunday(year, 11, 1);
    let dst_start_utc = days_from_civil(year, 3, dst_start_day) * 86400 + 10 * 3600;
    let dst_end_utc = days_from_civil(year, 11, dst_end_day) * 86400 + 9 * 3600;
    if unix_secs >= dst_start_utc && unix_secs < dst_end_utc {
        -7
    } else {
        -8
    }
}

pub fn pt_date_string(unix_ms: u64) -> String {
    let secs = (unix_ms / 1000) as i64;
    let offset = pacific_offset_hours(secs);
    let local_days = (secs + offset * 3600).div_euclid(86400);
    let (y, m, d) = civil_from_days(local_days);
    format!("{:04}-{:02}-{:02}", y, m, d)
}

pub fn next_pt_midnight_ms(unix_ms: u64) -> u64 {
    let secs = (unix_ms / 1000) as i64;
    let offset = pacific_offset_hours(secs);
    let local_days = (secs + offset * 3600).div_euclid(86400);
    let next_local_midnight = (local_days + 1) * 86400;
    let utc_approx = next_local_midnight - offset * 3600;
    let refined_offset = pacific_offset_hours(utc_approx);
    let utc_secs = next_local_midnight - refined_offset * 3600;
    let _ = is_leap;
    (utc_secs.max(0) as u64) * 1000
}

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct TpmEvent {
    pub ts_ms: u64,
    pub tokens: u64,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct KeySeedInput {
    pub id: String,
    pub label: String,
    pub enabled: bool,
    pub status: String,
    pub rpm_limit: u32,
    pub tpm_limit: u64,
    pub rpd_limit: u32,
    pub cooldown_until_ms: u64,
    pub rpd_used: u32,
    pub pt_date: String,
    pub rpm_timestamps: Vec<u64>,
    pub tpm_events: Vec<TpmEvent>,
    pub last_used_ms: u64,
}

#[derive(Debug, Clone)]
pub struct KeySlot {
    pub seed: KeySeedInput,
    pub reservations: HashMap<String, (u64, u64)>, // reservation_id -> (ts_ms, est_tokens)
}

#[derive(Debug, Clone, Serialize)]
pub struct KeyStatusDto {
    pub id: String,
    pub label: String,
    pub enabled: bool,
    pub status: String,
    pub rpm_used: usize,
    pub rpm_limit: u32,
    pub tpm_used: u64,
    pub tpm_limit: u64,
    pub rpd_used: u32,
    pub rpd_limit: u32,
    pub pt_date: String,
    pub cooldown_until_ms: u64,
    pub score: f64,
    pub last_used_ms: u64,
}

#[derive(Debug, Clone, Serialize)]
pub struct ReserveResponse {
    pub granted: bool,
    pub reservation_id: Option<String>,
    pub key_id: Option<String>,
    pub pt_date: String,
    pub next_reset_ms: u64,
    pub wait_ms: u64,
    pub reason: String,
}

#[derive(Debug, Default)]
pub struct RotatorState {
    pub keys: HashMap<String, KeySlot>,
    pub seq: u64,
}

impl RotatorState {
    pub fn sync_keys(&mut self, seeds: Vec<KeySeedInput>) {
        let now = now_ms();
        let today_pt = pt_date_string(now);
        let mut next: HashMap<String, KeySlot> = HashMap::new();

        for mut seed in seeds {
            if seed.rpm_limit == 0 { seed.rpm_limit = 4; }
            if seed.tpm_limit == 0 { seed.tpm_limit = 245_000; }
            if seed.rpd_limit == 0 { seed.rpd_limit = 19; }

            // Rollover harian Pacific Time
            if seed.pt_date != today_pt {
                seed.pt_date = today_pt.clone();
                seed.rpd_used = 0;
                if seed.status == "EXHAUSTED_RPD" {
                    seed.status = "ACTIVE".to_string();
                }
            }

            let existing_res = self
                .keys
                .get(&seed.id)
                .map(|k| k.reservations.clone())
                .unwrap_or_default();

            next.insert(
                seed.id.clone(),
                KeySlot {
                    seed,
                    reservations: existing_res,
                },
            );
        }
        self.keys = next;
    }

    fn prune_slot(slot: &mut KeySlot, now: u64, today_pt: &str) {
        let win_start = now.saturating_sub(60_000);
        slot.seed.rpm_timestamps.retain(|ts| *ts >= win_start);
        slot.seed.tpm_events.retain(|ev| ev.ts_ms >= win_start);
        slot.reservations.retain(|_, (ts, _)| *ts >= win_start);

        if slot.seed.pt_date != today_pt {
            slot.seed.pt_date = today_pt.to_string();
            slot.seed.rpd_used = 0;
            if slot.seed.status == "EXHAUSTED_RPD" {
                slot.seed.status = "ACTIVE".to_string();
            }
        }
        if (slot.seed.status == "COOLDOWN" || slot.seed.status == "COOLDOWN_RATE")
            && now >= slot.seed.cooldown_until_ms
        {
            slot.seed.cooldown_until_ms = 0;
            slot.seed.status = if slot.seed.rpd_used >= slot.seed.rpd_limit {
                "EXHAUSTED_RPD".to_string()
            } else {
                "ACTIVE".to_string()
            };
        }
    }

    pub fn reserve(&mut self, est_tokens: u64, exclude_ids: &[String]) -> ReserveResponse {
        let now = now_ms();
        let today_pt = pt_date_string(now);
        let reset_ms = next_pt_midnight_ms(now);

        let mut best: Option<(f64, u64, String)> = None;
        let mut any_enabled = false;
        let mut any_rpd_left = false;
        let mut min_wait_ms = u64::MAX;

        for (id, slot) in self.keys.iter_mut() {
            Self::prune_slot(slot, now, &today_pt);
            if !slot.seed.enabled || slot.seed.status == "DISABLED" || slot.seed.status == "INVALID_AUTH" {
                continue;
            }
            any_enabled = true;
            if exclude_ids.contains(id) {
                continue;
            }
            if slot.seed.rpd_used >= slot.seed.rpd_limit {
                slot.seed.status = "EXHAUSTED_RPD".to_string();
                continue;
            }
            any_rpd_left = true;

            if slot.seed.cooldown_until_ms > now {
                min_wait_ms = min_wait_ms.min(slot.seed.cooldown_until_ms - now);
                continue;
            }

            let inflight_rpm = slot.reservations.len();
            let rpm_used = slot.seed.rpm_timestamps.len() + inflight_rpm;
            let tpm_committed: u64 = slot.seed.tpm_events.iter().map(|e| e.tokens).sum();
            let tpm_inflight: u64 = slot.reservations.values().map(|(_, t)| *t).sum();
            let tpm_used = tpm_committed + tpm_inflight;

            if rpm_used >= slot.seed.rpm_limit as usize {
                if let Some(oldest) = slot.seed.rpm_timestamps.iter().min() {
                    let wait = oldest.saturating_add(60_000).saturating_sub(now);
                    min_wait_ms = min_wait_ms.min(wait.max(250));
                }
                continue;
            }

            if tpm_used + est_tokens > slot.seed.tpm_limit {
                min_wait_ms = min_wait_ms.min(5_000);
                continue;
            }

            // Weighted Least-Used Eligible score
            let rpd_rem = 1.0 - (slot.seed.rpd_used as f64 / slot.seed.rpd_limit as f64);
            let rpm_rem = 1.0 - (rpm_used as f64 / slot.seed.rpm_limit as f64);
            let tpm_rem = 1.0 - (tpm_used as f64 / slot.seed.tpm_limit as f64);
            let score = 0.55 * rpd_rem + 0.30 * rpm_rem + 0.15 * tpm_rem;

            let replace = match &best {
                None => true,
                Some((best_score, best_last, _)) => {
                    score > *best_score + 1e-6
                        || ((score - *best_score).abs() <= 1e-6 && slot.seed.last_used_ms < *best_last)
                }
            };
            if replace {
                best = Some((score, slot.seed.last_used_ms, id.clone()));
            }
        }

        if let Some((_, _, key_id)) = best {
            self.seq += 1;
            let res_id = format!("res_{}_{}", now, self.seq);
            let slot = self.keys.get_mut(&key_id).unwrap();
            slot.reservations.insert(res_id.clone(), (now, est_tokens));
            slot.seed.last_used_ms = now;
            return ReserveResponse {
                granted: true,
                reservation_id: Some(res_id),
                key_id: Some(key_id),
                pt_date: today_pt,
                next_reset_ms: reset_ms,
                wait_ms: 0,
                reason: "ok".to_string(),
            };
        }

        let (reason, wait_ms) = if !any_enabled {
            ("no_active_keys".to_string(), 0)
        } else if !any_rpd_left {
            ("all_rpd_exhausted".to_string(), reset_ms.saturating_sub(now))
        } else {
            (
                "rate_limited_wait".to_string(),
                if min_wait_ms == u64::MAX { 1000 } else { min_wait_ms },
            )
        };

        ReserveResponse {
            granted: false,
            reservation_id: None,
            key_id: None,
            pt_date: today_pt,
            next_reset_ms: reset_ms,
            wait_ms,
            reason,
        }
    }

    pub fn reconcile(
        &mut self,
        key_id: &str,
        reservation_id: Option<&str>,
        actual_tokens: u64,
        charge_rpd: bool,
        new_status: Option<&str>,
        cooldown_ms: u64,
    ) -> Option<KeyStatusDto> {
        let now = now_ms();
        let today_pt = pt_date_string(now);
        let slot = self.keys.get_mut(key_id)?;
        Self::prune_slot(slot, now, &today_pt);

        if let Some(rid) = reservation_id {
            slot.reservations.remove(rid);
        }
        if charge_rpd {
            slot.seed.rpd_used = slot.seed.rpd_used.saturating_add(1);
            slot.seed.rpm_timestamps.push(now);
            slot.seed.tpm_events.push(TpmEvent {
                ts_ms: now,
                tokens: actual_tokens,
            });
            if slot.seed.rpd_used >= slot.seed.rpd_limit {
                slot.seed.status = "EXHAUSTED_RPD".to_string();
            }
        }
        if let Some(st) = new_status {
            if !st.is_empty() {
                slot.seed.status = st.to_string();
                if st == "COOLDOWN" || st == "COOLDOWN_RATE" {
                    slot.seed.cooldown_until_ms = now.saturating_add(cooldown_ms.max(5_000));
                }
            }
        }
        Some(self.status_of(key_id, now, &today_pt)?)
    }

    fn status_of(&self, id: &str, _now: u64, today_pt: &str) -> Option<KeyStatusDto> {
        let slot = self.keys.get(id)?;
        let rpm_used = slot.seed.rpm_timestamps.len() + slot.reservations.len();
        let tpm_used = slot.seed.tpm_events.iter().map(|e| e.tokens).sum::<u64>()
            + slot.reservations.values().map(|(_, t)| *t).sum::<u64>();
        let rpd_rem = 1.0 - (slot.seed.rpd_used as f64 / slot.seed.rpd_limit.max(1) as f64);
        let rpm_rem = 1.0 - (rpm_used as f64 / slot.seed.rpm_limit.max(1) as f64);
        let tpm_rem = 1.0 - (tpm_used as f64 / slot.seed.tpm_limit.max(1) as f64);
        Some(KeyStatusDto {
            id: slot.seed.id.clone(),
            label: slot.seed.label.clone(),
            enabled: slot.seed.enabled,
            status: slot.seed.status.clone(),
            rpm_used,
            rpm_limit: slot.seed.rpm_limit,
            tpm_used,
            tpm_limit: slot.seed.tpm_limit,
            rpd_used: slot.seed.rpd_used,
            rpd_limit: slot.seed.rpd_limit,
            pt_date: today_pt.to_string(),
            cooldown_until_ms: slot.seed.cooldown_until_ms,
            score: ((0.55 * rpd_rem + 0.30 * rpm_rem + 0.15 * tpm_rem) * 1000.0).round() / 1000.0,
            last_used_ms: slot.seed.last_used_ms,
        })
    }

    pub fn snapshot(&mut self) -> (String, u64, Vec<KeyStatusDto>) {
        let now = now_ms();
        let today_pt = pt_date_string(now);
        let reset_ms = next_pt_midnight_ms(now);
        let ids: Vec<String> = self.keys.keys().cloned().collect();
        for id in &ids {
            if let Some(slot) = self.keys.get_mut(id) {
                Self::prune_slot(slot, now, &today_pt);
            }
        }
        let mut list: Vec<KeyStatusDto> = ids
            .iter()
            .filter_map(|id| self.status_of(id, now, &today_pt))
            .collect();
        list.sort_by(|a, b| b.score.partial_cmp(&a.score).unwrap_or(std::cmp::Ordering::Equal));
        (today_pt, reset_ms, list)
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn pacific_time_dst_and_pst_offsets() {
        // 2026-12-22 12:00 UTC -> PST (-8) -> 2026-12-22 04:00 PST
        let dec_secs = days_from_civil(2026, 12, 22) * 86400 + 12 * 3600;
        assert_eq!(pacific_offset_hours(dec_secs), -8);
        assert_eq!(pt_date_string((dec_secs as u64) * 1000), "2026-12-22");

        // 2026-07-15 02:00 UTC -> PDT (-7) -> 2026-07-14 19:00 PDT
        let jul_secs = days_from_civil(2026, 7, 15) * 86400 + 2 * 3600;
        assert_eq!(pacific_offset_hours(jul_secs), -7);
        assert_eq!(pt_date_string((jul_secs as u64) * 1000), "2026-07-14");
    }

    #[test]
    fn rotator_enforces_rpm_4_and_rotates_least_used() {
        let mut state = RotatorState::default();
        let today = pt_date_string(now_ms());
        state.sync_keys(vec![
            KeySeedInput {
                id: "k1".into(),
                label: "Key 1".into(),
                enabled: true,
                status: "ACTIVE".into(),
                rpm_limit: 4,
                tpm_limit: 245_000,
                rpd_limit: 19,
                cooldown_until_ms: 0,
                rpd_used: 18,
                pt_date: today.clone(),
                rpm_timestamps: vec![],
                tpm_events: vec![],
                last_used_ms: 100,
            },
            KeySeedInput {
                id: "k2".into(),
                label: "Key 2".into(),
                enabled: true,
                status: "ACTIVE".into(),
                rpm_limit: 4,
                tpm_limit: 245_000,
                rpd_limit: 19,
                cooldown_until_ms: 0,
                rpd_used: 0,
                pt_date: today,
                rpm_timestamps: vec![],
                tpm_events: vec![],
                last_used_ms: 50,
            },
        ]);

        // k2 has much higher remaining RPD so it gets picked first
        for _ in 0..4 {
            let r = state.reserve(1000, &[]);
            assert!(r.granted);
            assert_eq!(r.key_id.as_deref(), Some("k2"));
            state.reconcile("k2", r.reservation_id.as_deref(), 500, true, None, 0);
        }
        // Now k2 hit RPM 4 -> next must fail over to k1
        let r5 = state.reserve(1000, &[]);
        assert!(r5.granted);
        assert_eq!(r5.key_id.as_deref(), Some("k1"));
        state.reconcile("k1", r5.reservation_id.as_deref(), 500, true, None, 0);
        // k1 hit RPD 19 and k2 hit RPM 4 -> denied cleanly with wait_ms
        let r6 = state.reserve(1000, &[]);
        assert!(!r6.granted);
        assert_eq!(r6.reason, "rate_limited_wait");
    }
}
