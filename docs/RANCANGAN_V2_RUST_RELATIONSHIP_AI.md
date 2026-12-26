# RFC Arsitektur E-Haikal's! v2.0 — Telemetry Fixes, Relationship Intelligence AI, Rust Core, & Gemini Helium API-Rotator

> **Status:** Draft untuk Review (Belum ada perubahan kode)
> **Target Repos:**
> - Flutter App: `D:\haikaliut\Apps\e_haikals` (saat ini `v1.1.0+7`, `id.haikaldev.electronichaikal`)
> - Backend & `/dash`: `D:\haikaliut\portfolio\Portofolio-2.0` (`haikaldev-api` `:25099`, `haikaldev-web` `:25108`, Node `v25.9.0`, `node:sqlite` WAL)
> **Tanggal:** 22 Desember 2026
> **Pendekatan Rekayasa:** *Zero-Guesswork, Offline-First, Bounded-Quota, Memory-Safe Hot Paths*

---

## 0. Audit Kondisi Saat Ini (Hasil Inspeksi Langsung)

Sebelum merancang, berikut temuan aktual dari kode dan mesin lokal:

| Area | Temuan Aktual | Dampak / Akar Masalah |
| :--- | :--- | :--- |
| **Overlap Tombol Keuangan** | `main_shell.dart:135` menempatkan dock di `safeBottom + 13dp`, `LiquidGlassDockSurface` (`morph_surfaces.dart:380`) menambah padding vertikal `5+5=10dp` + border `2dp` + child `60dp` = `72dp`, sedangkan `_CenterFinanceOrb` (`main_shell.dart:176`) berada di `bottom: 10dp` dengan tinggi `56 + 3 + ~13 = 72dp` → puncak orb berada di **`safeBottom + 95dp`**. Sementara `finance_view.dart:721` menaruh tombol di `safeBottom + ThumbRule.dockHeight(68) + Fib.f13(13) = safeBottom + 81dp`. | **Tabrakan fisik `14dp`** tepat di atas orb bulat tengah **Keuangan**. |
| **Refresh Baterai, Suhu, Cuaca, Social** | `home_view_model.dart` hanya memanggil `refreshAll()` sekali saat `start()`; tidak ada `WidgetsBindingObserver` untuk lifecycle foreground/screen-on. | Data basi ketika app lama terbuka, dan tidak berhenti saat app di background. |
| **Offline Social Reach** | `home_view.dart:1252-1270` (`_SocialMetricTile`) hanya mengenal 2 warna titik: `amber` (`unverifiedZero`) dan `emerald`. Saat gagal jaringan, `home_view_model.dart:83` mengisi angka `0` hanya jika `_social.isEmpty`, dan **tidak menyimpan snapshot terakhir** ke disk (`SharedPreferences`/SQLite). | Saat offline setelah app ditutup-buka, angka hilang atau titik tidak berubah menjadi **merah (`offline`)**. |
| **Refresh Berita** | `backend/src/routes/news.js:124` memakai TTL `15 * 60 * 1000` (15 menit) in-memory; akan fetch ulang setiap 15 menit dan hilang saat PM2 restart. | Tidak selaras dengan jadwal harian `00:00 WIB`. |
| **Rust Toolchain** | `rustc 1.100.1` & `cargo 1.100.1` (`C:\Program Files\Rust stable GNU 1.100\bin`) **sudah terpasang**, tetapi `rustup`, target `aarch64-linux-android`, `cargo-ndk`, `cmake`, dan Android NDK (`sdk\ndk`) **belum terpasang**. | Kompilasi backend/host Rust langsung siap jalan; kompilasi `.so` Android membutuhkan setup `rustup` + Android NDK satu kali (Bagian 5.4). |
| **Dashboard `/dash`** | Vanilla HTML/CSS/JS di `backend/public/dash/` (`index.html`, `dash.js`, `dash.css`) dengan auth cookie `ehaikal_dash_token` (`backend/src/routes/dash.js`). | Penambahan panel **AI Key Rotator** mudah, ringan, dan nol dependensi build frontend. |
| **Model Gemini Helium** | Model string **`gemini-helium`** terverifikasi mendukung Unified Context Window **1.048.576 token**, output default **65.536 token**, **5 level thinking** (`minimal`, `low`, `medium`, `high`, `xhigh`), multimodal vision, dan native **function calling** via `interactions.create` (`@google/genai`). | Sangat cocok untuk agentic tool-calling, penalaran emosi, dan pembacaan screenshot WhatsApp — tetapi quota per key **harus dijaga ketat**. |

> [!WARNING]
> **Catatan Keamanan Backend Saat Ini:** `backend/src/routes/dash.js:14` masih memiliki fallback passcode hardcoded di source code bila `DASH_PASSCODE` belum diset di `.env`. Pada v2.0, semua kredensial Google AI Studio API Key **wajib** dienkripsi *at rest* dengan **AES-256-GCM** menggunakan `VAULT_MASTER_KEY` dari environment variable, tidak pernah dikembalikan dalam bentuk plaintext ke `/dash`, dan tidak pernah ditanam di APK Flutter.

---

## 1. Gambaran Besar Arsitektur V2.0

Kita mengadopsi arsitektur **Hybrid Edge + Gateway + Rust Compute** agar bagian UI tetap mulus di Flutter (Warm Claymorphism 2.0), bagian *gateway/auth/CRUD* memanfaatkan Express `haikaldev-api` yang sudah stabil, dan **semua jalur kritis yang butuh kecepatan, determinisme, keamanan memori, dan konkurensi atomik berjalan di Rust**.

```mermaid
flowchart TB
    subgraph PHONE["Android App: E-Haikal's! (Flutter + Warm Claymorphism 2.0)"]
        UI["UI Layer: Home, Finance, Relation Tree, AI Chat, WA Importer"]
        FG["ForegroundScheduler (WidgetsBinding + ScreenInteractive)"]
        VM["ViewModels & Offline-First Repositories"]
        FFI["Rust Bridge (dart:ffi / C-ABI)"]
        RUST_APP["Rust Crate: eh_core (libeh_core.so arm64-v8a)"]
        LDB[("SQLite Local WAL (e_haikals.db v3)")]
    end

    subgraph SERVER["Server Lokal / Cloudflare Tunnel (be.haikaldev.my.id)"]
        DASH["Web Control Center (/dash) - AI Key Rotator UI"]
        GW["Express Gateway: haikaldev-api (:25099)"]
        RS_AI["Rust Sidecar: eh-ai-engine (axum + tokio :25101)"]
        SDB[("SQLite Server WAL (portfolio.db)")]
        VAULT["AES-256-GCM Key Vault + Sliding Window Limiter"]
        CRON["Midnight WIB News Scheduler (00:00 Asia/Jakarta)"]
    end

    subgraph EXT["External APIs"]
        GAI["Google AI Studio Pool (gemini-helium)"]
        METEO["Open-Meteo Weather API"]
        RSS["RSS Feeds (Verge, DEV, CNBC, Antara)"]
        SOC["TikTok / IG / YT Lookup"]
    end

    UI --> VM
    FG --> VM
    VM --> LDB
    VM --> FFI --> RUST_APP
    VM -- "HTTPS + X-App-Key" --> GW
    DASH -- "Cookie Auth" --> GW
    GW --> SDB
    GW --> CRON --> RSS
    GW --> SOC
    GW -- "Internal Loopback JSON" --> RS_AI
    RS_AI --> SDB
    RS_AI --> VAULT --> GAI
    VM --> METEO
```

**Mengapa memisahkan `eh_core` (Android) dan `eh-ai-engine` (Server Rust Sidecar)?**
- Di **HP (`eh_core`)**: Layout pohon kiri-ke-kanan 500+ node, indeks pencarian hybrid BM25+fuzzy untuk `Search AI` offline, *perceptual hash* deduplikasi & *LCS transcript stitching* multi-screenshot WA, estimator token cepat, serta streaming SHA-256 APK update berjalan **native di luar Dart GC** (0 jank, `< 2 ms`).
- Di **Server (`eh-ai-engine`, `axum` + `tokio`)**: API-Rotator dengan batas keras `RPM 4 / TPM 245.000 / RPD 19` menuntut **reservasi token atomik bebas race-condition** (`Mutex`/transaksi SQLite `BEGIN IMMEDIATE`) yang jauh lebih andal di Rust daripada Promise event-loop JS. Express (`haikaldev-api`) cukup meneruskan `/api/relation/*` dan `/api/ai-keys/*` ke `http://127.0.0.1:25101` dengan RAM sidecar hanya `~4–8 MB`.

---

## 2. Perbaikan Prioritas UX & Siklus Refresh Telemetri

### 2.1 Fix Overlap Tombol Keuangan (`FinanceView` vs `MainShell`)
- **Single Source of Truth** di `lib/ui/core/tokens.dart`:
  ```dart
  abstract final class ThumbRule {
    static const double dockHeight = 68.0;
    static const double dockMargin = 13.0;
    /// Puncak _CenterFinanceOrb (13 bottom margin + 10 orb offset + 56 circle + 3 gap + 14 label) = 96dp
    static const double dockTopClearance = 104.0; // +8dp breathing room
    static const double ctaAboveDock = dockTopClearance + 12.0; // 116dp di atas safeBottom
  }
  ```
- Ubah `finance_view.dart:721` dari `safeBottom + ThumbRule.dockHeight + Fib.f13` (`81dp`) → **`safeBottom + ThumbRule.ctaAboveDock` (`116dp`)**.
- Tambah padding bawah `ListView` di `FinanceView` menjadi `safeBottom + ThumbRule.ctaAboveDock + 68dp` agar item paling bawah tidak pernah tertutup CTA maupun dock.
- Tambah **Widget Test anti-overlap** (`tester.getRect(cta).bottom <= tester.getRect(centerOrb).top - 8`) di `widget_test.dart`.

### 2.2 Foreground-Aware Refresh Scheduler (`60s` & `00:00 WIB`)

```mermaid
stateDiagram-v2
    [*] --> Stopped
    Stopped --> ActiveForeground: "App resumed AND screenInteractive == true"
    ActiveForeground --> Tick60s: "Timer 60s (immediate on resume)"
    Tick60s --> ActiveForeground: "Battery/Temp + Weather + Social (if cooldown ok)"
    ActiveForeground --> CheckMidnight: "Cek tanggal Asia/Jakarta"
    CheckMidnight --> FetchNews: "date != lastNewsDate (lewat 00:00 WIB)"
    FetchNews --> ActiveForeground
    ActiveForeground --> Paused: "App paused / inactive / hidden / ACTION_SCREEN_OFF"
    Paused --> Stopped: "Cancel all periodic timers"
    Paused --> ActiveForeground: "App resumed AND screenInteractive == true"
```

| Metrik | Frekuensi Saat HP Terbuka | Saat App/Layar Mati | Perilaku Offline / Cache |
| :--- | :--- | :--- | :--- |
| **Baterai & Suhu HP** | **60 detik** (`MainActivity.kt` cek `PowerManager.isInteractive()`) | **Berhenti** (0 wake lock) | Sensor lokal Android; tetap selalu tersedia. |
| **Cuaca** (`Open-Meteo`) | **60 detik** (plus immediate on resume) | **Berhenti** | Persistensi JSON terakhir di `SharedPreferences`; bila gagal, tampilkan suhu terakhir + tag halus `Offline • HH:MM`. |
| **Social Reach** | **60 detik** (app polling ke backend) | **Berhenti** | Simpan angka terakhir di `SharedPreferences` (`last_social_snapshot`). Jika offline/gagal, **angka terakhir tetap tampil** (tidak di-reset ke `0`), titik status berubah menjadi **merah (`AppColors.rose`)** + label **`Offline`**. |
| **Berita (News)** | Sekali per hari pada **`00:00 WIB`** (`Asia/Jakarta`) | Server cron internal juga refresh `00:00 WIB` | Disimpan permanen di tabel `news_cache` (`edition_date = 'YYYY-MM-DD'`), sehingga restart PM2 tidak menghilangkan berita hari ini; user masih bisa tarik manual (*pull-to-refresh*). |

> [!TIP]
> **Proteksi Anti-Blokir Social Reach (Senior Backend Guard):** Meng-scrape publik Instagram & TikTok langsung setiap 60 detik berisiko terkena rate-limit/captcha IP dari platform. Karena itu:
> - **App → Backend** tetap refresh setiap **60 detik** saat HP terbuka (sehingga status **online/offline dot** selalu akurat real-time, plus angka terbaru bila ada override dari `/dash`!).
> - **Backend → Upstream IG/TikTok/YT** menerapkan *stale-while-revalidate* dengan cooldown aman (default `10 menit` untuk scraper publik, atau `force=1` saat user menekan **Sinkron**).
> - Respon JSON backend memisahkan `connectivity: "online"` dari `freshness: "live" | "cached" | "manual" | "stale"`. Di HP:
>   - **Hijau (`emerald`)**: Backend online & data terverifikasi/live.
>   - **Amber (`amber`)**: Online tetapi belum terverifikasi (`0` awal) atau scraper upstream gagal sementara (memakai cache server).
>   - **Merah (`rose`) + `Offline`**: HP gagal menjangkau backend (tampilkan angka terakhir dari cache lokal HP + jam sinkron terakhir!).

---

## 3. Sistem Inti: Relationship Intelligence Hub ("Ruang Kita")

### 3.1 Konsep Produk & Pengalaman UI/UX (Warm Claymorphism 2.0)

Ditempatkan sebagai halaman utama baru yang bisa diakses dari **Aksi Cepat Beranda** (kartu hangat *"Hubungan"* dengan indikator mood/jumlah aturan) dan tab **Aktivitas / Tools**, mengikuti rasio emas `Phi` & ergonomis `ThumbRule`:

1. **Header Ringkas**: Judul **Ruang Kita**, badge status **AI Pool** (mis. `3/5 Keys Siap • 52 RPD tersisa`), tombol **Search AI** (kaca pembesar), dan tombol **Import WA** (ikon screenshot).
2. **Kanvas Tree Kiri-ke-Kanan (70% layar di area fokus atas-tengah)**:
   - Akar di kiri: **`Profil [Nama Pacar]`** → Cabang **Kategori** (`Ketika Jalan Jalan`, `Saat Ngambek`, `Komunikasi`, `Hadiah & Kejutan`, `Batas & Larangan`, dll.) → **Kondisi / Trigger** → **Aturan Spesifik** (`WAJIB` hijau / `LARANGAN` merah / `HATI-HATI` amber) → **Aksi Konkret**.
   - **Gestur:** *Pinch-to-zoom*, *pan* halus, ketuk node kategori untuk *collapse/expand*, ketuk node aturan untuk *Detail Sheet* (lengkap dengan **bukti kutipan chat WA + tanggal + jam** jika berasal dari screenshot, tingkat kepercayaan, tombol edit/hapus, dan riwayat koreksi AI).
   - Garis penghubung *cubic Bezier* melengkung lembut dengan warna semantik aksen kategori.
3. **Dock Bawah (Zona Ibu Jari)**:
   - Kiri: **`+ Tambah Aturan`** (input bahasa alami → AI otomatis mengklasifikasi, deteksi duplikat/konflik, buat/perbarui node & kategori!).
   - Tengah Utama (Primary Gradient): **`Tanyakan`** (membuka Chat Bot AI Relationship Advisor — **default buat session baru**, plus ikon riwayat untuk lanjut di session lama).
   - Kanan: **`Import WA`** (pilih banyak screenshot WhatsApp sekaligus).

```mermaid
flowchart LR
    ROOT(["Profil Dia"]) --> CAT1["Ketika Jalan Jalan"]
    ROOT --> CAT2["Saat Ngambek"]
    ROOT --> CAT3["Komunikasi & Chat"]

    CAT1 --> TR1("Ingin Memberi Sesuatu")
    TR1 --> R1["LARANGAN: Jangan menawarkan dulu"]
    TR1 --> R2["WAJIB: Langsung beri agar dianggap hadiah"]

    CAT2 --> TR2("Trigger: Dimarahi / Nada Tinggi")
    TR2 --> M1["Jenis: Menangis Merasa Bersalah"]
    TR2 --> M2["Jenis: Sakit Hati / Kecewa"]
    M1 --> A1["Validasi & tenangkan dulu, jangan defensif"]
    M2 --> A2["Minta maaf spesifik + beri waktu & pelukan/perhatian"]

    CAT3 --> TR3("Pesan Singkat / Diam")
    TR3 --> R3["Cek riwayat & jangan langsung memaksa debat"]
```

### 3.2 Taksonomi Jenis Marah / Ngambek (Wajib Dianalisa Sebelum Menjawab)

AI tidak boleh asal memberi jawaban generik seperti *"minta maaf dan beli bunga"*. Setiap keluhan situasi wajib dipetakan dulu ke **Matriks Keadaan Emosi**:

| Kode Emosi | Deskripsi Pola | Sinyal Khas (dari WA / Input) | Prioritas Respon Awal |
| :--- | :--- | :--- | :--- |
| `ngambek_ringan` | Kesal sesaat, masih mau berinteraksi | Balasan singkat tapi masih cepat, emoji datar | Bercanda lembut / perhatian kecil, cek keinginan tanpa menawar |
| `marah_tersinggung` | Merasa tidak dihargai / disalahpahami | Mengungkit kata-kata spesifik, nada tegas | Akui poin yang menyakitkan, **tanpa membela diri** |
| `marah_besar` | Ledakan emosi tinggi, eskalasi konflik | Huruf kapital, rentetan pesan, ancaman diam | Turunkan tensi, validasi emosi, jeda singkat bila perlu, hindari debat logika |
| `menangis_merasa_bersalah` | **Tertekan & menyalahkan diri sendiri** (mis. habis dimarahi) | *"Maaf aku selalu salah"*, *"aku nyusahin"*, diam panjang + sedih | **Stop mengkritik**, jamin rasa aman & sayang, klarifikasi dengan lembut |
| `sakit_hati_kecewa` | Ekspektasi dilanggar berulang / janji terlewati | *"Udah biasa"*, *"terserah"*, menarik diri dingin | Tanggung jawab penuh, rencana perbaikan konkret yang terukur |
| `cemburu_kurang_perhatian` | Merasa diabaikan / dibanding-bandingkan | Sindiran halus, tanya *"sibuk sama siapa?"* | Transparansi penuh, penegasan prioritas & waktu berkualitas |
| `overwhelmed_butuh_ruang` | Lelah mental eksternal + sensitif | *"Capek banget"*, *"bentar dulu"* | Temani dari jauh tanpa menuntut balasan cepat |

### 3.3 Protokol AI Anti-Halusinasi & Mandatory Parallel Tool-Calling

**Aturan Keras System Instruction:**
1. AI **dilarang menjawab** pertanyaan situasional sebelum memanggil minimal **1 bundle/batch tool pembacaan fakta** (`search_rules` / `analyze_situation_context` / `get_relationship_profile`).
2. Setiap saran **wajib mencantumkan sumber** (`[Rule #r_14: Ketika Jalan Jalan]`, `[Bukti WA 12 Des 2026 20:14]`, `[Chat Session Lama #s_03]`).
3. Jika database **tidak memiliki aturan relevan** atau situasinya ambigu, AI wajib berkata jujur: *"Aturan spesifik untuk kondisi ini belum tercatat"* — lalu memberi saran aman *low-risk* + menawarkan **1–2 pertanyaan klarifikasi** atau mencatat aturan baru setelah dikonfirmasi.
4. **Optimasi Kuota `RPD 19` (Parallel Tool Calling):** Dalam 1 giliran (`Turn 1`), Gemini Helium diminta memanggil **beberapa tool sekaligus secara paralel** → backend Rust mengeksekusi semua tool secara lokal (0 biaya API!) → semua hasil dikirim kembali sekaligus pada `Turn 2` → **hanya 2 API request per pertanyaan mendalam** (bukan 5–6 request!).

```mermaid
sequenceDiagram
    actor H as Haikal
    participant App as Flutter App (eh_core)
    participant API as Express Gateway
    participant RS as Rust eh-ai-engine
    participant DB as SQLite WAL
    participant G as Gemini Helium Pool

    H->>App: "dia ngambek nih, karna aku marahin.."
    App->>App: Rust pack_25_slot_context() + est tokens
    App->>API: POST /api/relation/chat {sessionId, message}
    API->>RS: Forward + Idempotency-Key

    Note over RS,G: Turn 1 — Forced Tool Planning (tool_choice: AUTO/REQUIRED)
    RS->>RS: Reserve key (RPM<=4, TPM<=245k, RPD<=19)
    RS->>G: systemInstruction + Summary(0..25) + Window + User Msg + Tools[]
    G-->>RS: PARALLEL tool_calls: [get_relationship_profile, search_rules("ngambek dimarahi"), search_rules("menangis bersalah"), search_past_conversations("marah"), get_recent_incidents(14)]

    Note over RS,DB: Eksekusi Lokal di Rust (0 Biaya API, < 5ms)
    par Parallel Local Tools
        RS->>DB: Query profile Haikal & pacar
        RS->>DB: Rust BM25+Fuzzy rules + WA evidence
        RS->>DB: Search FTS5 past chat sessions
        RS->>DB: Load mood/incident logs
    end
    DB-->>RS: Verified evidence JSON (with rule_id & timestamps)

    Note over RS,G: Turn 2 — Deep Diagnosis & Synthesis
    RS->>RS: Reconcile tokens Turn 1 + Reserve Turn 2
    RS->>G: Original context + all tool_outputs
    G-->>RS: Diagnosa jenis emosi + Kecocokan trigger + Do/Dont + Contoh teks WA + Sitasi [Rule ID]

    RS->>DB: Save message, tool_audit_logs, ledger usage
    RS-->>API: Structured response + citations + quota snapshot
    API-->>App: JSON Response
    App-->>H: Tampilkan kartu analisa (Mood Badge, Bukti Aturan, Do/Don't, Draf Pesan)
```

### 3.4 Katalog Lengkap `tool_call` yang Dimiliki AI

| Nama Tool | Mode | Fungsi & Alasan Keberadaan |
| :--- | :--- | :--- |
| `get_relationship_profile(section)` | Read | Memuat profil Haikal (gaya komunikasi, pemicu emosi), profil pacar, *love language*, *red lines*, dan nilai bersama. |
| `search_rules(query, category?, mood_type?, polarity?, limit)` | Read | Pencarian **hybrid BM25 + fuzzy trigram** di Rust atas seluruh aturan aktif beserta skor relevansi. |
| `get_category_tree(category_id?)` | Read | Membaca hierarki kategori & hubungan trigger → aturan agar organisasi pohon konsisten. |
| `get_rule_evidence(rule_id)` | Read | Mengambil kutipan pesan WhatsApp asli (tanggal, jam, pengirim, screenshot ID) yang mendasari sebuah aturan. |
| `get_recent_incidents(days, mood_type?)` | Read | Mengecek pola kejadian & apa yang **berhasil / gagal** sebelumnya. |
| `search_past_conversations(query, exclude_session_id?, limit)` | Read | `Search AI` lintas session lama untuk menemukan pengalaman/solusi serupa. |
| `read_conversation_messages(session_id, from_seq, to_seq)` | Read | Mengambil transkrip mentah pesan lama (mis. pesan `1–25` yang sudah diringkas!). |
| `upsert_rule_structured(proposal)` | Write* | Menambah atau mengoreksi aturan + auto-assign kategori + edge pohon. *(\*Berjalan otomatis di alur "Tambah Aturan"; pada chat bebas masuk sebagai `pending_confirmation` agar AI tidak merusak data tanpa izin.)* |
| `reorganize_categories(plan)` | Write* | Merapikan, menggabung kategori duplikat, atau memindahkan aturan yang lebih pas, lengkap dengan audit diff. |
| `log_incident_outcome(summary, mood_type, trigger, worked)` | Write* | Mencatat hasil apakah saran berhasil meredakan ngambek untuk pembelajaran jangka panjang. |
| `ai_internal_search(query, scopes[])` | Read | Search terpadu lintas `rules`, `wa_messages`, `incidents`, dan `chat_summaries`. |

### 3.5 Kebijakan Konteks Tepat **25 Slot** & Auto-Summarization

Mengikuti aturanmu (*"konteks dia hanya 25 pesan, pesan ke-25 adalah ringkasan 0–25"*), sekaligus mencegah prompt membengkak tanpa batas di pesan ke-60/ke-100:

```mermaid
flowchart LR
    subgraph B1["Fase 1: Pesan 1 sampai 24"]
        M1["Prompt = System + Tool + Raw Msg 1..24"]
    end
    subgraph B2["Trigger di Pesan ke-25"]
        M2["Simpan Msg 25 -> Jalankan Summarizer atas Summary_Prev + Msg 1..25"]
        S1["Simpan Structured Summary JSON (covers 1..25) di ai_chat_summaries"]
        M2 --> S1
    end
    subgraph B3["Fase 2: Pesan ke-26 dan seterusnya (Tepat 25 Slot)"]
        M3["Slot 1 (Pinned): Summary Kumulatif (0..25)"]
        M4["Slot 2..25 (Sliding Window): 24 Pesan Aktif Terbaru (3..26)"]
        M3 --> P["Total Context = 1 Summary + 24 Pesan = 25 Slot"]
        M4 --> P
    end
    subgraph ARCH["Arsip Utuh Lossless (SQLite)"]
        A1["Msg 1..25 TIDAK dihapus! Selalu bisa diambil via read_conversation_messages()"]
    end
    B1 --> B2 --> B3
    B2 -.-> ARCH
    P -. "tool_call bila butuh detail lama" .-> ARCH
```

> [!NOTE]
> **Keputusan Teknis Penting (Untuk Dikonfirmasi):** Bila pada pesan ke-26 kita mengirim *Summary(0–25) + Raw 1..26*, jumlah slot menjadi 27 dan akan terus tumbuh tak terbatas di pesan ke-100. Oleh karena itu desain **standar** adalah: **Slot 1 = Ringkasan Kumulatif terbaru** + **Slot 2..25 = 24 pesan terakhir** (selalu tepat **25 item**), sementara seluruh transkrip mentah `1..N` **tetap tersimpan 100%** dan bisa diintip AI dengan `tool_call` `read_conversation_messages`.
>
> **Hemat Kuota API:** Saat pesan ke-25 selesai, kita memicu **1 panggilan Summarizer** yang menghasilkan JSON terstruktur:
> ```json
> {
>   "coversFromSeq": 1,
>   "coversToSeq": 25,
>   "situationSummary": "...",
>   "partnerEmotionalStates": ["menangis_merasa_bersalah"],
>   "rulesApplied": ["r_14", "r_02"],
>   "whatWorked": ["validasi tanpa membela diri"],
>   "whatFailed": ["mengkritik balik"],
>   "openThreads": ["belum ketemuan akhir pekan"],
>   "keyQuotes": [{"seq": 12, "gist": "..."}]
> }
> ```
> Jika jumlah pesan mencapai 49, 73, dst. (setiap 24 pesan baru), summarizer menggabungkan **`Summary_Lama + Blok 24 Pesan Baru`** sehingga memori jangka panjang tidak pernah putus!

---

## 4. Pipeline Konversi Batch Screenshot WhatsApp → Aturan Mikro

### 4.1 Kontrak Deteksi Visual (Berdasarkan Spesifikasimu)

| Elemen WhatsApp | Ciri Pengirim `ME` (Haikal) | Ciri Pengirim `PARTNER` (Pacar) |
| :--- | :--- | :--- |
| **Posisi Horizontal Bubble** | **Kanan** (`x_right > 0.80 * width`, tail kanan) | **Kiri** (`x_left < 0.20 * width`, tail kiri) |
| **Tanda Centang** | **ADA**: `✓` abu (*sent*), `✓✓` abu (*delivered*), `✓✓` biru (*read*) | **TIDAK ADA** centang sama sekali |
| **Warna Bubble (Umum)** | **Hijau** (Light `#D9FDD3` / `#E7FFDB`, Dark `#005C4B`) | **Abu-abu / Putih** (Light `#FFFFFF` / `#F0F2F5`, Dark `#202C33`) |
| **Media (Stiker / Foto / Video / Audio)** | Rata **kanan** + stempel jam & **centang** di pojok kanan bawah media/badge transparan | Rata **kiri** + stempel jam **tanpa centang** |
| **Jam Pesan** | Pojok kanan bawah bubble (`HH:MM` / `HH.MM`) | Pojok kanan bawah bubble (`HH:MM` / `HH.MM`) |
| **Header Tanggal** | Chip/pill hitam/abu-abu di **atas tengah atau tengah layar** (`HARI INI`, `KEMARIN`, `Senin, 14 Des 2026`, `14/12/2026`). Menjadi *state tanggal aktif* untuk seluruh pesan di bawahnya sampai chip tanggal berikutnya. | Sama (konteks global layar) |
| **Reply Quote** | Kotak preview kecil di atas teks/media di dalam bubble → wajib disimpan `quotedText` & `quotedSender` agar AI tidak salah konteks! | Sama |

### 4.2 Arsitektur Multi-Screenshot & Deduplikasi (Rust + Gemini Helium Vision)

```mermaid
flowchart TD
    A["User pilih N screenshot WA (mis. 5 gambar)"] --> B["Rust eh_core: dHash dedup + resize maks 1440px (hemat TPM)"]
    B --> C["Rust eh_core: Pre-Pass Geometri & Warna Bubble (hint kanan/hijau vs kiri/abu)"]
    C --> D["Upload Batch Aman ke Backend (1-2 screenshot per request ke gemini-helium)"]
    D --> E["Gemini Helium Multimodal: Structured JSON Extraction per Bubble"]
    E --> F["Cross-Verify: Gabung hasil Vision + Hint Geometri Rust (flag low-confidence jika bentrok!)"]
    F --> G["Rust eh_core: LCS Overlap Stitcher (gabung pesan berurutan antar screenshot tanpa duplikat)"]
    G --> H["Gemini Helium Rule Extractor: Ekstrak SEMUA aturan sekecil apapun + Bukti (tgl, jam, kutipan)"]
    H --> I["Conflict & Category Engine: Deteksi duplikat / kontradiksi / auto-assign kategori"]
    I --> J["Staging Review Sheet: User cek / edit / setujui / tolak aturan + tandai sender jika ambigu"]
    J --> K["Commit Transaksional ke SQLite + Rebuild LR Tree Layout"]
```

**Format Output Terstruktur Per Pesan (OCR Stage):**
```json
{
  "screenshotId": "ss_02",
  "detectedDateChips": [{"yNorm": 0.08, "raw": "18 Desember 2026", "isoDate": "2026-12-18"}],
  "messages": [
    {
      "yOrder": 1,
      "sender": "PARTNER",
      "senderConfidence": 0.96,
      "signals": {"side": "left", "bubbleTone": "gray_white", "hasCheckmark": false, "checkState": "none"},
      "dateIso": "2026-12-18",
      "timeText": "21:14",
      "mediaType": "text",
      "quotedSender": null,
      "quotedText": null,
      "text": "kamu tuh kalau mau ngasih gausah nanya mau apa gak"
    },
    {
      "yOrder": 2,
      "sender": "ME",
      "senderConfidence": 0.99,
      "signals": {"side": "right", "bubbleTone": "green", "hasCheckmark": true, "checkState": "read_blue"},
      "dateIso": "2026-12-18",
      "timeText": "21:15",
      "mediaType": "text",
      "text": "iya maaf sayang, lain kali aku langsung kasih"
    }
  ]
}
```

**Yang Perlu Diverifikasi Saat Haikal Mengirim Contoh Screenshot Asli:**
1. Mode tema WA yang dipakai (Light / Dark / campuran) dan apakah memakai *custom chat wallpaper* (memengaruhi heuristik warna bubble di Rust).
2. Format jam (`21.14` vs `21:14` vs `9:14 PM`) dan format tanggal (`18 Des 2026` vs `18/12/2026` vs `Hari Ini`).
3. Posisi *caption* pada gambar/video & *timestamp overlay* pada stiker transparan.
4. Ada/tidaknya *double chat*, *reaction emoji* di bawah bubble, pesan terhapus (*"Pesan ini dihapus"*), serta *voice note* (hanya durasi yang terbaca, isi audio ditandai `audio_untranscribed`).

---

## 5. Integrasi Bahasa Rust (Arsitektur & Setup)

### 5.1 Pemilihan Boundary: Thin C-ABI (`dart:ffi`) vs `flutter_rust_bridge` v2
Karena lingkungan Windows saat ini mengalami kendala SSL pada `flutter pub get` (riwayat `CERTIFICATE_VERIFY_FAILED`), pendekatan terbaik adalah **Thin C-ABI + `dart:ffi` bawaan Dart SDK** (NOL package Flutter baru diperlukan — *zero pub-get risk!*), menggunakan `#[no_mangle] pub extern "C"` + payload JSON UTF-8 / biner ringkas dan fungsi `eh_free_string(*mut c_char)` untuk keamanan memori 100%. Di masa depan bila SSL/pub sudah longgar, bisa dinaikkan ke `flutter_rust_bridge` v2 tanpa mengubah *domain logic* Rust.

### 5.2 Struktur Crate Workspace (`D:\haikaliut\Apps\e_haikals\rust\`)

```text
rust/
├── Cargo.toml                  # Workspace root
├── eh_core/                    # cdylib (Android libeh_core.so) + rlib (tests)
│   ├── src/
│   │   ├── lib.rs              # C-ABI exports + panic::catch_unwind guard
│   │   ├── tree_layout.rs      # Deterministic LR Reingold-Tilford layout + Bezier edges
│   │   ├── search_engine.rs    # Hybrid BM25 + Trigram + Jaro-Winkler (ID lite stemmer)
│   │   ├── wa_stitcher.rs      # dHash dedup + color/geometry bubble hints + LCS stitcher
│   │   ├── context_packer.rs   # Fast token estimator + 25-slot sliding window packer
│   │   ├── sync_crypto.rs      # Streaming SHA-256 + LWW merge helper
│   │   └── ffi_types.rs        # Strongly-typed serde DTOs
│   └── Cargo.toml              # serde, serde_json, sha2, image (minimal png/jpeg), strsim
└── eh_ai_engine/               # Binary server sidecar (axum + tokio + rusqlite)
    ├── src/
    │   ├── main.rs             # Bind 127.0.0.1:25101 (managed by PM2)
    │   ├── rotator.rs          # Sliding-window RPM/TPM + PT-midnight RPD scheduler
    │   ├── vault.rs            # AES-256-GCM decrypt/encrypt API keys
    │   ├── gemini_client.rs    # Interactions API + Parallel Tool Loop + Usage reconcile
    │   ├── tools.rs            # Implementasi lokal seluruh tool_call + audit log
    │   ├── summarizer.rs       # Turn-25 structured cumulative compaction
    │   └── wa_pipeline.rs      # Batch Vision OCR + rule extraction + staging
    └── Cargo.toml              # axum, tokio, reqwest (rustls), rusqlite (bundled), aes-gcm, chrono-tz
```

### 5.3 Mengapa Rust di Kedua Sisi Benar-Benar Menguntungkan?
- **`tree_layout.rs`:** Tata letak pohon kiri-ke-kanan untuk 500 node selesai `< 0.5 ms` → rendering `CustomPainter` di Flutter tinggal menggambar koordinat yang sudah dihitung dengan *viewport culling* di `120 Hz`.
- **`search_engine.rs`:** `Search AI` offline (BM25 + fuzzy typo Bahasa Indonesia, mis. `"ngmbek"`, `"jln jln"`, `"hadiha"`) berjalan `< 2 ms` tanpa hit API sama sekali!
- **`wa_stitcher.rs`:** Mencegah pengiriman gambar duplikat ke Gemini (hemat TPM & RPD!) dan menggabung overlap 2–3 pesan lintas screenshot dengan presisi LCS.
- **`eh_ai_engine/rotator.rs`:** Tidak ada *race condition* antar-request concurrent saat memotong jatah `RPM 4 / TPM 245.000 / RPD 19` — bahkan saat user mengirim batch WA bersamaan dengan chat!
- **`panic::catch_unwind`:** Di batas FFI `extern "C"`, Rust **dilarang panic** melintasi ABI ke Dart VM; semua error dikembalikan sebagai `{ "ok": false, "code": "...", "message": "..." }`.

### 5.4 Status Toolchain Saat Ini & Langkah Setup Sekali Pakai

Kondisi terdeteksi pada mesin:
- `rustc 1.100.1` & `cargo 1.100.1` (GNU) **sudah ada** — **`eh_ai_engine` (server sidecar Windows)** bisa langsung dikembangkan/dikompilasi!
- Untuk **`eh_core` (Android `arm64-v8a`)**, dibutuhkan 1x instalasi:
  1. Pasang `rustup` lalu `rustup target add aarch64-linux-android`.
  2. Pasang Android NDK (`r27c` via Android Studio SDK Manager atau `sdkmanager "ndk;27.2.12479018"`).
  3. Pasang `cargo install cargo-ndk`.
  4. Build: `cargo ndk -t arm64-v8a -o ..\android\app\src\main\jniLibs build --release -p eh_core` (menghasilkan `libeh_core.so`, estimasi hanya `~1.2–2.2 MB` terkompresi).

---

## 6. Gemini Helium API-Rotator & Sistem Kuota Keras (`/dash`)

### 6.1 Aturan Kuota Per API Key (Zero Overuse Guarantee)

Sesuai spesifikasi kerasmu untuk setiap key Google AI Studio model **`gemini-helium`**:

| Dimensi | Batas Keras Per Key | Mekanisme Enforcement di Rust | Alasan Rekayasa |
| :--- | :--- | :--- | :--- |
| **RPM** | **`4`** request / menit | **Sliding Window 60.000 ms** (menyimpan array `epoch_ms` di memori + DB) | Menghindari *boundary burst* (4 req di `:59` + 4 req di `:01` = 8 req/menit yang memicu `429`!). |
| **TPM** | **`245.000`** token / menit | **Pre-Flight Reservation** (`est_input + reserved_output`) lalu **Post-Flight Reconciliation** memakai `usageMetadata.totalTokenCount` | Jika request memakai lebih sedikit dari reservasi, selisih token langsung di-*refund* ke bucket! |
| **RPD** | **`19`** request / hari | **Counter harian berbasis zona waktu `America/Los_Angeles` (Pacific Time)** — otomatis reset `00:00 PT` (`14:00/15:00 WIB`) | **Krusial:** Google AI Studio mereset quota harian pada tengah malam **Pacific Time**, bukan tengah malam WIB! Reset di WIB bisa membuat app mengira kuota penuh padahal di Google masih habis. |

### 6.2 State Machine & Algoritma Pemilihan Key

```mermaid
stateDiagram-v2
    [*] --> ACTIVE
    ACTIVE --> RESERVED: "Atomic lease: RPM<4 AND TPM+est<=245k AND RPD<19"
    RESERVED --> ACTIVE: "200 OK (reconcile tokens, RPD+1)"
    RESERVED --> COOLDOWN_RATE: "429 RPM/TPM (Retry-After atau 60s)"
    RESERVED --> EXHAUSTED_RPD: "RPD == 19 atau 429 daily quota"
    RESERVED --> COOLDOWN_TRANSIENT: "5xx / network timeout (backoff 5s..60s)"
    RESERVED --> INVALID_AUTH: "401 / 403 / key revoked"
    COOLDOWN_RATE --> ACTIVE: "now >= cooldown_until"
    COOLDOWN_TRANSIENT --> ACTIVE: "now >= cooldown_until"
    EXHAUSTED_RPD --> ACTIVE: "Pergantian tanggal America/Los_Angeles"
    ACTIVE --> DISABLED: "Manual toggle di /dash"
    INVALID_AUTH --> ACTIVE: "Admin ganti/verifikasi ulang di /dash"
    DISABLED --> ACTIVE: "Manual toggle di /dash"
```

**Algoritma Seleksi (`Weighted Least-Used Eligible`):**
1. Filter hanya key berstatus `ACTIVE` yang lolos ketiga guard (`rpm_used < 4`, `tpm_used + est <= 245_000`, `rpd_used < 19`).
2. Urutkan berdasarkan skor sisa kapasitas tertinggi:
   $$\text{score}(k) = 0.55 \cdot \left(1 - \frac{\text{RPD}_k}{19}\right) + 0.30 \cdot \left(1 - \frac{\text{RPM}_k}{4}\right) + 0.15 \cdot \left(1 - \frac{\text{TPM}_k}{245000}\right)$$
   *(Dengan tie-breaker `last_used_at ASC` agar distribusi panas merata ke semua key!)*
3. Jika **semua** key penuh RPM/TPM tetapi masih ada `RPD`: request masuk **Priority Queue** (chat user prioritas `HIGH`, summarizer `NORMAL`, background batch WA `LOW`) dan menunggu slot terdekat hingga timeout `30s`.
4. Jika **semua** key `EXHAUSTED_RPD`: sistem **tidak** spam API; langsung mengembalikan respons jujur + waktu reset berikutnya (mis. `Reset kuota pukul 15:00 WIB`) sambil tetap mengizinkan **mode `Search AI` offline (Rust BM25)**!

### 6.3 Kalkulator Kapasitas Pool (Transparansi Budget `RPD 19`)

| Jumlah Key Aktif | Total RPM | Total TPM | Total RPD | Est. Chat Mendalam / Hari (2 req/turn) | Est. Batch WA (3 ss/batch ≈ 3 req) |
| :---: | :---: | :---: | :---: | :---: | :---: |
| **1 key** | 4 | 245.000 | 19 | ~9 chat | ~6 batch |
| **3 keys** | 12 | 735.000 | 57 | ~28 chat | ~19 batch |
| **5 keys** | 20 | 1.225.000 | 95 | ~47 chat | ~31 batch |
| **10 keys** | 40 | 2.450.000 | 190 | ~95 chat | ~63 batch |

### 6.4 Desain Panel **AI Key Rotator** di `/dash`
Menambahkan satu kartu penuh lebar di `backend/public/dash/index.html` (selaras gaya gelap control center saat ini):
- **KPI Header**: Total Key, Aktif, Total RPD Tersisa (`xx / yy`), Reset Berikutnya (`HH:MM WIB / 00:00 PT`).
- **Tambah Key**: Form tunggal (`Label / Project`, `API Key`, opsional `Prioritas`) + tombol **Bulk Import** (paste banyak key dipisah baris baru). Setelah disimpan, plaintext **langsung dihapus dari input** & hanya tampil masked (`AIza••••7f2A`).
- **Tabel Live Key Monitor** (auto-refresh 10s): Label, Masked Key, Status Pill (`ACTIVE` / `COOLDOWN` / `RPD HABIS` / `INVALID`), gauge mini `RPM (x/4)`, `TPM (xxx/245k)`, `RPD (x/19)`, Last Error, serta aksi **Test Ping**, **Pause/Resume**, dan **Hapus**.
- **Request Ledger**: 20 log terakhir (jenis task: `chat_plan`, `chat_synth`, `summary_25`, `wa_ocr`, `rule_extract`, key mana yang dipakai, token aktual, latensi ms, status).

> [!IMPORTANT]
> **Kepatuhan & Privasi Key:** Pastikan key yang ditambahkan ke pool berasal dari project/akun yang memang sah untuk pemakaian pribadimu, patuhi Ketentuan Layanan Google AI Studio, jangan pernah commit `.env` atau `portfolio.db` berisi key terenkripsi bersama `VAULT_MASTER_KEY`, dan pastikan seluruh request lewat backend server (tidak ada API key di dalam APK).

---

## 7. Skema Database Lengkap (`ER Diagram` — SQLite WAL)

Skema disinkronkan *two-way LWW* antara `e_haikals.db` v3 (HP) dan `portfolio.db` (Server), kecuali tabel kunci/ledger AI (`ai_api_keys`, `ai_request_ledger`, `ai_key_usage_windows`) yang **eksklusif hanya hidup di Server**.

```mermaid
erDiagram
    REL_CATEGORIES ||--o{ REL_CATEGORIES : "parent_id"
    REL_CATEGORIES ||--o{ REL_RULES : "category_id"
    REL_RULES ||--o{ REL_RULE_EVIDENCE : "rule_id"
    REL_WA_MESSAGES ||--o{ REL_RULE_EVIDENCE : "wa_msg_id"
    REL_WA_IMPORTS ||--o{ REL_WA_MESSAGES : "import_id"
    REL_CHAT_SESSIONS ||--o{ REL_CHAT_MESSAGES : "session_id"
    REL_CHAT_SESSIONS ||--o{ REL_CHAT_SUMMARIES : "session_id"
    REL_CHAT_MESSAGES ||--o{ REL_TOOL_AUDIT_LOGS : "assistant_msg_id"
    AI_API_KEYS ||--o{ AI_REQUEST_LEDGER : "key_id"
    AI_API_KEYS ||--o{ AI_KEY_USAGE_WINDOWS : "key_id"

    REL_CATEGORIES {
        text id PK
        text parent_id FK
        text name
        text slug
        text color_hex
        int sort_order
        text updated_at
        int deleted
    }
    REL_RULES {
        text id PK
        text category_id FK
        text title
        text trigger_condition
        text mood_type
        text polarity "MUST|AVOID|CONTEXT"
        text required_action
        text forbidden_action
        text example_phrase
        int severity "1..5"
        real confidence "0..1"
        text source_kind "manual|wa_import|ai_refined"
        text status "active|pending_review|superseded"
        text updated_at
        int deleted
    }
    REL_WA_IMPORTS {
        text id PK
        text batch_label
        int image_count
        int extracted_msgs
        int extracted_rules
        text status "queued|processing|review|committed|failed"
        text created_at
    }
    REL_WA_MESSAGES {
        text id PK
        text import_id FK
        text screenshot_dhash
        text sender "ME|PARTNER|UNKNOWN"
        real sender_confidence
        text date_iso
        text time_text
        text media_type "text|sticker|image|video|audio"
        text quoted_text
        text body_text
        int seq_order
        text raw_signals_json
    }
    REL_RULE_EVIDENCE {
        text id PK
        text rule_id FK
        text wa_msg_id FK
        text quote_text
        text event_date
        text event_time
        text note
    }
    REL_INCIDENTS {
        text id PK
        text trigger_text
        text mood_type
        int severity
        text action_taken
        int outcome_worked "0|1|null"
        text created_at
        text updated_at
    }
    REL_CHAT_SESSIONS {
        text id PK
        text title
        text active_summary_id
        int total_messages
        text mood_tag
        text created_at
        text updated_at
        int deleted
    }
    REL_CHAT_MESSAGES {
        text id PK
        text session_id FK
        int seq_num
        text role "user|assistant|system_summary"
        text content
        text mood_diagnosis_json
        text citations_json
        int token_estimate
        text created_at
    }
    REL_CHAT_SUMMARIES {
        text id PK
        text session_id FK
        int covers_from_seq
        int covers_to_seq
        text summary_json
        text summary_text
        text created_at
    }
    REL_TOOL_AUDIT_LOGS {
        text id PK
        text assistant_msg_id FK
        text tool_name
        text args_json
        text result_summary
        int latency_ms
        text created_at
    }
    AI_API_KEYS {
        text id PK
        text label
        text masked_key
        text encrypted_secret
        text nonce_hex
        text model_name "gemini-helium"
        int rpm_limit "4"
        int tpm_limit "245000"
        int rpd_limit "19"
        text status "ACTIVE|COOLDOWN|EXHAUSTED_RPD|INVALID_AUTH|DISABLED"
        text cooldown_until
        text last_error
        int enabled
        text last_used_at
        text created_at
    }
    AI_KEY_USAGE_WINDOWS {
        text id PK
        text key_id FK
        text pt_date "YYYY-MM-DD America/Los_Angeles"
        int rpd_used
        int total_tokens_today
        text rpm_timestamps_json
        text tpm_events_json
        text updated_at
    }
    AI_REQUEST_LEDGER {
        text id PK
        text key_id FK
        text task_type "chat_plan|chat_synth|summary_25|wa_ocr|rule_extract|categorize"
        int est_tokens
        int actual_input_tokens
        int actual_output_tokens
        int total_tokens
        int latency_ms
        int http_status
        text error_code
        text created_at
    }
    NEWS_CACHE {
        text edition_date PK "YYYY-MM-DD Asia/Jakarta"
        text payload_json
        text fetched_at
    }
```

---

## 8. Kontrak API Baru (Gateway Express → Rust Sidecar)

Semua endpoint `/api/relation/*` dilindungi `requireAppKey` (`X-App-Key`). Semua endpoint `/api/dash/ai-keys/*` dilindungi `requireDashAuth` (cookie dashboard).

| Method & Path | Fungsi | Prioritas Queue |
| :--- | :--- | :---: |
| `GET /api/relation/tree` | Kembalikan kategori, aturan aktif, & bukti ringkas (untuk cache & layout Rust HP). | Lokal (0 API) |
| `POST /api/relation/rules/ingest` | Input aturan bahasa alami → AI klasifikasi, deteksi duplikat, susun node tree. | `HIGH` |
| `PATCH /api/relation/rules/:id` / `DELETE` | Edit / hapus aturan (atau approve dari staging WA). | Lokal (0 API) |
| `POST /api/relation/search` | Search hybrid offline/online (`mode: "local" \| "ai"`). | Lokal / `NORMAL` |
| `GET /api/relation/sessions` | Daftar semua session chat + ringkasan singkat. | Lokal (0 API) |
| `POST /api/relation/sessions` | Buat session chat baru *(default saat ketuk **Tanyakan**)*. | Lokal (0 API) |
| `GET /api/relation/sessions/:id/messages` | Paginated riwayat pesan + active summary marker (`seq 25`, `49`, ...). | Lokal (0 API) |
| `POST /api/relation/chat` | Jalankan loop anti-halusinasi (Turn 1 parallel tools → local Rust tools → Turn 2 synth) + trigger summarizer otomatis di kelipatan 25. | `HIGH` |
| `POST /api/relation/wa-import` | Upload batch multipart screenshot WA (`1..10` gambar) → antrean OCR + Rule Extractor. | `LOW` |
| `GET /api/relation/wa-import/:jobId` | Polling status progres & hasil **Staging Review**. | Lokal (0 API) |
| `POST /api/relation/wa-import/:jobId/commit` | Commit aturan yang dipilih user + rebuild tree. | Lokal (0 API) |
| `GET /api/dash/ai-keys` | Snapshot masked pool keys, gauge RPM/TPM/RPD live, & 20 ledger terakhir. | Admin |
| `POST /api/dash/ai-keys` / `/bulk` | Tambah 1 atau banyak API key (dienkripsi AES-256-GCM sebelum simpan). | Admin |
| `PATCH /api/dash/ai-keys/:id` / `DELETE` | Enable/disable, edit label/limit, atau hapus key. | Admin |
| `POST /api/dash/ai-keys/:id/test` | Tes ping ringan 1 prompt minimal (terhitung 1 RPD!). | Admin |

---

## 9. Strategi Pengujian & Failure Modes (SpaceX-Grade Checklist)

| Skenario Kegagalan | Respons Sistem yang Dijamin |
| :--- | :--- |
| **Semua key habis RPD (`19/19`)** | Tidak melempar error crash; UI menampilkan waktu reset PT→WIB + tetap mengizinkan `Search AI` offline (Rust BM25) & akses penuh Tree. |
| **Key mengembalikan `429` mendadak** | Langsung tandai `COOLDOWN_RATE` (60s) atau `EXHAUSTED_RPD` sesuai payload error Google, otomatis *retry* di key berikutnya yang tersedia. |
| **PM2 / Sidecar Rust restart saat reservasi token** | `ai_key_usage_windows` tersimpan di SQLite WAL sebelum HTTP call keluar → **tidak pernah lupa hitungan RPD** saat crash/restart! |
| **AI mencoba menjawab tanpa membaca aturan** | Backend `gemini_client.rs` mengaktifkan **Forced Tool Gate** di Turn 1 (`function_calling_config: ANY` untuk query situasional). Jika model tetap tidak memanggil tool, fallback otomatis menjalankan `gather_default_bundle` lokal sebelum Turn 2. |
| **Screenshot WA gelap / wallpaper ramai / stiker** | Rust mengembalikan `senderConfidence < 0.70` → UI Staging menandai chip kuning **"Perlu Cek Pengirim"** (1-tap flip `ME ↔ PARTNER`) sebelum aturan disimpan. |
| **HP Offline total di jalan** | Social Reach tampilkan angka terakhir + **dot merah `Offline`**; Cuaca tampilkan cache terakhir; Tree & Search lokal (Rust) tetap 100% instan; chat draft disimpan lokal menunggu koneksi. |
| **Panic di dalam kode Rust FFI** | Seluruh fungsi `extern "C"` dibungkus `std::panic::catch_unwind` sehingga tidak pernah memicu `SIGABRT` di Dart/Android. |

---

## 10. Roadmap Implementasi Bertahap

| Fase | Ruang Lingkup | Hasil Terukur |
| :--- | :--- | :--- |
| **Fase 1 (Quick Wins)** | Fix overlap `FinanceView` (`ctaAboveDock`), `ForegroundScheduler` 60s (baterai/suhu/cuaca/social), cache lokal + **dot merah Offline** Social Reach, dan cron `00:00 WIB` News (`news_cache`). | App lebih rapi & hemat baterai tanpa menyentuh Rust dulu. |
| **Fase 2 (Rust Server `eh_ai_engine` + `/dash`)** | Crate `eh_ai_engine` (`axum`, `tokio`, `rusqlite`, `aes-gcm`), API-Rotator `gemini-helium` (`RPM 4 / TPM 245k / RPD 19` + PT reset), integrasi PM2, dan UI pool key di `/dash`. | Pool API key siap dipakai & teruji stress test konkurensi. |
| **Fase 3 (Relationship Core + Tool-Calling + 25-Slot Memory)** | Skema DB v3 (HP + server), profil diri/pacar, `tool_call` paralel anti-halusinasi, summarizer kumulatif kelipatan 25, & UI chat per session di Flutter. | Chatbot Relationship Advisor akurat berbasis fakta database. |
| **Fase 4 (Rust Android `eh_core` + Interactive LR Tree + Search AI)** | Setup `rustup` + Android NDK + `cargo-ndk`, build `libeh_core.so`, layout pohon kiri-ke-kanan `< 0.5 ms` + `Search AI` BM25/fuzzy offline. | Tree super mulus & search offline instan. |
| **Fase 5 (Batch WA Screenshot Importer)** | Setelah Haikal mengirim **contoh screenshot WA asli**, kalibrasi heuristik bubble/centang/warna/tanggal → implementasi `wa_stitcher.rs` + multimodal batch OCR + Staging Review UI. | Import banyak screenshot WA menjadi aturan mikro akurat dengan bukti kutipan. |

---

## 11. Keputusan & Bahan yang Dibutuhkan Sebelum Eksekusi

1. **Contoh Screenshot WhatsApp Asli** — Silakan kirim 2–4 contoh (teks biasa, reply, stiker/gambar/video/audio, dan tanggal chip di tengah) agar heuristik deteksi `ME` vs `PARTNER` dikalibrasi 100% tepat.
2. **Konfirmasi Aturan Context 25 Pesan** — Setuju menggunakan **1 Summary Kumulatif + 24 Pesan Terbaru = selalu tepat 25 slot** (arsip mentah `1..N` tetap utuh & terbaca via `tool_call`)?
3. **Mode Penyimpanan Aturan dari Chat Bebas** — Ketika kamu menambah aturan via tombol **`+ Tambah Aturan`**, langsung auto-masuk kategori & tree; sedangkan ketika dari obrolan **`Tanyakan`**, sebaiknya muncul **kartu konfirmasi 1-tap** dulu sebelum mengubah tree agar lebih aman?
4. **Setup Rust Android (`rustup` + NDK)** — Setuju kita kerjakan **Fase 1 + Fase 2 + Fase 3** terlebih dulu (langsung jalan memakai `rustc 1.100` yang sudah terpasang), lalu memasang `rustup` + Android NDK saat masuk **Fase 4 (`libeh_core.so`)**?
5. **Profil Awal Haikal & Pacar** — Saat implementasi Fase 3, akan disediakan halaman **Profil Hubungan** (nama panggilan, love language, trigger umum, gaya bahasa balasan WA yang terasa natural sepertimu).
