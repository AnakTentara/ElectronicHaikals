# Haikaru Jarvis — fase pertama

## Yang sudah diaktifkan

`E-Haikal's!` sekarang memiliki jalur baru untuk **Haikaru sebagai personal command center**:

```text
Samsung / mic / voice recognition
        ↓
Flutter Haikaru Assistant UI
        ↓  X-App-Key (compile-time)
https://be.haikaldev.my.id/api/haikaru
        ↓
Gemini Helium pool milik e-Haikal's
        ↓
SQLite session log + tool audit + Rust quota rotator
```

### API baru

- `GET /api/haikaru/status`
- `GET /api/haikaru/sessions`
- `POST /api/haikaru/sessions`
- `GET /api/haikaru/sessions/:id/messages`
- `DELETE /api/haikaru/sessions/:id`
- `POST /api/haikaru/chat`

Semua endpoint dilindungi `X-App-Key` jika `APP_SYNC_KEY` di backend diisi.

### Tool awal

- `get_time`
- `get_weather`
- `get_dashboard_snapshot`
- `list_reminders`
- `create_reminder`
- `remember_place`
- `navigate_to`
- `search_memory`

Contoh alur navigasi tanpa Map Grounding:

1. `Haikaru, sekolahku adalah SMAN ...` → tool `remember_place`.
2. `Haikaru, arahkan aku ke sekolahku` → tool `navigate_to`.
3. Backend menghasilkan Google Maps Directions URL.
4. Flutter membuka URL itu di Google Maps/browser.

Jadi kita tidak berpura-pura memiliki Map Grounding di AI Studio; fallback-nya transparan dan tetap berguna.

## Voice command Android

- Tombol mic di halaman Haikaru memakai `RecognizerIntent` native Android (`id-ID`).
- Prefix diterima: `Haikaru,`, `Hei Haikaru,`, atau `Halo Haikaru,`.
- Deep link automation tersedia: `haikaru://listen`.
- Deep link dapat dipanggil dari automation/accessibility workflow Samsung untuk membuka aplikasi dan langsung memulai listening.

Catatan: Samsung Accessibility Button tidak selalu mengirim custom intent ke aplikasi pihak ketiga. Fallback yang stabil adalah menambahkan E-Haikal's ke shortcut/accessibility atau memakai automation Samsung yang membuka `haikaru://listen`.

## Kuota & keamanan

Untuk fase ini **tidak dibuat rotator baru**. Haikaru memakai rotator terbaru milik e-Haikal's:

- API key disimpan di server dan dienkripsi AES-256-GCM.
- Reservasi kuota dilakukan oleh Rust sidecar bila tersedia, dengan fallback lokal.
- Default per key: `4 RPM`, `245.000 TPM`, `19 RPD`.
- Reset harian mengikuti `America/Los_Angeles`.
- APK tidak memuat API key Gemini; APK hanya membawa app-sync gate.

`X-App-Key` tetap bukan secret sempurna karena APK dapat diinspeksi. Untuk hardening berikutnya, ganti menjadi device enrollment + token pendek yang dapat dicabut dari `/dash`.

## Roadmap Live API

Fase pertama sengaja memakai HTTP text + native speech recognition agar dapat diuji sekarang tanpa mengunci aplikasi pada nama model Live yang belum tentu tersedia di akun gratis.

Fase berikutnya:

1. Backend WebSocket `/api/haikaru/live` sebagai proxy Live API.
2. PCM microphone stream dari Android.
3. Audio response Gemini kembali ke mini-earphone.
4. Barge-in, VAD, interrupt, dan session resumption.
5. Tool-calling yang sama dipakai di jalur Live.

Model Live harus diisi dari katalog resmi Google yang benar-benar aktif pada project/account saat deployment; jangan hardcode nama futuristik ke APK. Saat verifikasi dokumentasi resmi pada 26 Desember 2026, katalog menampilkan keluarga `gemini-4-live`, `gemini-4-live-translate`, `gemini-3.8-live`, `gemini-3.8-live-extended-thinking`, dan `gemini-3.1-flash-live-preview`. Ketersediaan dan kuota tetap harus diuji dengan `models.list` pada API key/project yang akan dipakai.

## 2026-12-26 — Implementasi yang selesai

- Flutter UI baru `HaikaruAssistantPage` dengan visual orb/nebula sci-fi, chat bubble, status thinking, voice button, dan action launcher.
- Native Android `RecognizerIntent` Bahasa Indonesia.
- Deep link `haikaru://listen` untuk workflow Samsung/Accessibility; trigger pending disimpan sampai Flutter siap.
- Backend gateway personal di `backend/src/routes/haikaru.js` memakai pool Gemini Helium e-Haikal's, bukan API key di APK.
- Session/message/tool logs terpisah dari `relation` agar memori Relationship Advisor tidak tercampur dengan Jarvis.
- Gap waktu antarpesan ditandai dalam konteks; pesan lama dibatasi 30 pesan terbaru, plus summary hook database.
- Prefix enforcement backend aktif: `HAIKARU_REQUIRE_PREFIX=true`.
- AI-Haikaru WhatsApp: Griphub/OhhMyAgent disable flags, auto-reaction dan subscription disable flags.
- Paket `ourin-baileys` yang tidak lagi tersedia dari registry diganti local compatibility bridge `AI-Haikaru/vendor/ourin-baileys` berbasis `@whiskeysockets/baileys`; rich-message code sudah memiliki text fallbacks.

## Known limitation

WebSocket Gemini Live/PCM streaming belum diaktifkan di fase ini. Voice command sudah bekerja dengan native Android speech recognition lalu mengirim teks ke backend. Audio response dan always-listening hotword memerlukan jalur Live/WebSocket terpisah pada fase berikutnya.
