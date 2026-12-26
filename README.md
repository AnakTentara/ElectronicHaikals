<div align="center">

# E-Haikal's!

**Aplikasi Android Personal Multifungsi — Produktivitas, Keuangan, Kanvas Ide, Telemetri Perangkat, & Pembaruan Otomatis dalam Satu Ekosistem.**

![Platform](https://img.shields.io/badge/Platform-Android%20(arm64)-3DDC84?style=for-the-badge&logo=android&logoColor=white)
![Framework](https://img.shields.io/badge/Framework-Flutter-02569B?style=for-the-badge&logo=flutter&logoColor=white)
![Version](https://img.shields.io/badge/Version-1.4.3%2B20-2563EB?style=for-the-badge)
![CI](https://img.shields.io/github/actions/workflow/status/AnakTentara/ElectronicHaikals/ci.yml?branch=main&style=for-the-badge&label=CI)
![Architecture](https://img.shields.io/badge/Architecture-MVVM%20%2B%20Repository-8B5CF6?style=for-the-badge)
![Backend](https://img.shields.io/badge/Backend-be.haikaldev.my.id-0EA5E9?style=for-the-badge)

</div>

---

## Daftar Isi

- [Tentang Proyek](#tentang-proyek)
- [Visi & Misi](#visi--misi)
- [Tujuan, Kegunaan & Harapan](#tujuan-kegunaan--harapan)
- [Penjelasan Rinci Per Fitur](#penjelasan-rinci-per-fitur)
  - [0. Splash Loading Screen](#0-splash-loading-screen)
  - [1. Navigasi Utama & Sistem Auto-Update In-App](#1-navigasi-utama--sistem-auto-update-in-app)
  - [2. Tab Home (Beranda)](#2-tab-home-beranda)
  - [3. Tab Keuangan (Finance)](#3-tab-keuangan-finance)
  - [4. Tab Whiteboard (Kanvas Ide v1.3)](#4-tab-whiteboard-kanvas-ide-v13)
  - [5. Tab Statistik (Stats)](#5-tab-statistik-stats)
  - [6. Tab Tools & Shortcuts](#6-tab-tools--shortcuts)
  - [7. Haikaru (Jaringan Neuron 3D + AI)](#7-haikaru-jaringan-neuron-3d--ai)
  - [8. Remote Config Terpusat (Zero-Field UI)](#8-remote-config-terpusat-zero-field-ui)
  - [9. Auto Check & Background APK Update](#9-auto-check--background-apk-update)
- [Arsitektur & Struktur Proyek](#arsitektur--struktur-proyek)
- [Panduan Build, Analisis & Pengujian](#panduan-build-analisis--pengujian)
- [Distribusi & Rilis](#distribusi--rilis)

---

## Tentang Proyek

**E-Haikal's!** (`id.haikaldev.electronichaikal`) adalah aplikasi Android personal berbasis Flutter dengan pendekatan **60-30-10 Warm Claymorphism 2.0** (default **Light Mode** Warm Cream Paper & Dark Mode **Liquid Glass Obsidian** yang identik dengan [`haikaldev.my.id`](https://haikaldev.my.id): `#060814`, `#0D1222`, `#161C30`, `#F8FAFC`, glow `#3B82F6`/`#8B5CF6`, aksen **Biru-Kobalt hangat + 2% gradient ke merah**, tipografi `Outfit` + `Inter` + `JetBrains Mono`, skala **Fibonacci (`Fib`)**, **Golden Ratio (`Phi`)**, dan **Thumb Theory**) yang terhubung langsung dengan backend pribadi [`https://be.haikaldev.my.id`](https://be.haikaldev.my.id) dan layanan Rust `eh_ai_engine`.

Seluruh pengalaman dirancang agar **cepat, bersih dari pengaturan teknis di dalam aplikasi, tetap bekerja secara *offline-first* lewat SQLite**, dan mampu memperbarui dirinya sendiri secara otomatis di latar belakang tanpa perlu debugging manual berulang kali.

---

## Visi & Misi

### Visi
> Menjadi aplikasi pendamping personal yang ringkas, elegan, andal, dan sepenuhnya terkendali secara terpusat—menyatukan produktivitas harian, pencatatan keuangan, pemantauan perangkat, serta distribusi pembaruan mandiri tanpa ketergantungan pada alur publikasi yang rumit.

### Misi
1. **Menyatukan Utilitas Esensial dalam Satu Aplikasi** — Menggabungkan ringkasan harian, manajemen tabungan & utang/piutang, papan catatan bebas, telemetri ponsel & musik, monitor website, kalkulator ilmiah, dan peluncur aplikasi favorit dalam antarmuka yang kohesif.
2. **Menjaga Kesederhanaan UI (*Zero-Clutter Config*)** — Memindahkan seluruh konfigurasi teknis ke dashboard web terpusat (`https://be.haikaldev.my.id/dash`) agar layar aplikasi bebas dari *form* pengaturan yang mengganggu.
3. **Menghadirkan Performa Halus & *Offline-First*** — Menggunakan arsitektur MVVM + Repository dengan penyimpanan lokal SQLite serta sinkronisasi latar belakang agar aplikasi responsif bahkan tanpa internet.
4. **Mewujudkan Siklus Rilis & Pembaruan Mandiri** — Mengotomatiskan pengecekan versi, pengunduhan APK di latar belakang, verifikasi SHA-256, dan instalasi 1-tap langsung dari server pribadi.

---

## Tujuan, Kegunaan & Harapan

| Aspek | Uraian |
| :--- | :--- |
| **Tujuan** | • **Sentralisasi Aktivitas Pribadi**: Mengurangi kebutuhan membuka banyak aplikasi terpisah.<br>• **Distribusi Mandiri Tanpa Ribet**: Menghilangkan ketergantungan pada USB/wireless `adb install` tiap ada pembaruan.<br>• **Single Source of Truth**: Menjaga konfigurasi (lokasi cuaca, sosial media, Spotify Client ID, favorit apps, tema, versi APK) tetap konsisten dari web dashboard.<br>• **Keandalan Lokal**: Data finansial dan kanvas tersimpan aman di SQLite perangkat. |
| **Kegunaan Sehari-hari** | • Cek jam, sapaan waktu, cuaca lokal, metrik media sosial, dan berita terkini di pagi hari.<br>• Mengatur target tabungan dan mencatat siapa yang berutang / kepada siapa kita berutang.<br>• Mencoret-coret ide, diagram, atau catatan teks bebas di kanvas tak terbatas.<br>• Memantau kondisi baterai, *screen time*, lagu Spotify yang paling sering diputar, dan status *uptime* situs `haikaldev.my.id`.<br>• Menghitung cepat lewat kalkulator standar/ilmiah dan membuka aplikasi favorit dari satu tempat. |
| **Harapan** | • Menjadi *daily driver* personal yang stabil, ringan, dan nyaman digunakan setiap hari.<br>• Mempercepat siklus *build → release → update di HP* secara otomatis dan aman.<br>• Arsitektur modular memudahkan penambahan fitur baru di masa mendatang tanpa merusak stabilitas kode, tetap teruji lewat `dart analyze` dan `flutter test`. |

---

## Penjelasan Rinci Per Fitur

### 0. Splash Loading Screen
Komponen: `SplashLoadingView` (`lib/ui/features/splash/splash_view.dart`)

- **Tampilan Terpusat**: Logo aplikasi dibungkus medali clay (`Fib.f89`) tepat di tengah layar dengan efek animasi *breathing* halus, plus status pill `Personal Daily Hub` dan mengikuti tema aktif (default **Light Mode**).
- **Cincin Progres Gradien**: Indikator melingkar (`Fib.f144`) dengan gradien Biru-Kobalt ke 2% merah (`AppColors.accentRingColors`) menampilkan progres *bootstrap* secara *real-time* (`12% → 35% → 72% → 100%`).
- **Tahapan Bootstrap (`main.dart`)**:
  1. Memuat preferensi tema tersimpan (`loadSavedPreference()`) dan sinkronisasi remote config dari `/api/ehaikal/config`.
  2. Inisialisasi beranda (`HomeViewModel`), pemuatan data lokal Keuangan (`FinanceViewModel`), dan papan kanvas (`WhiteboardViewModel`).
  3. Inisialisasi layanan perangkat & statistik (`StatsViewModel`, `ToolsViewModel`).
  4. Transisi *fade* halus ke `MainShell`, dilanjutkan sinkronisasi keuangan dan pengecekan update di latar belakang.

---

### 1. Navigasi Utama & Sistem Auto-Update In-App
Komponen: `MainShell` (`lib/ui/features/shell/main_shell.dart`) & `UpdatePromptHost` (`lib/ui/features/update/update_prompt.dart`)

- **`IndexedStack` 5 Tab**: Menjaga state setiap tab tetap hidup saat berpindah tab sehingga kanvas, posisi scroll, atau input tidak hilang.
- **Floating Warm Clay Dock**: Dock navigasi melayang dengan urutan **Beranda → Catatan → orb bulat besar Keuangan di tengah → Statistik → Tools** dalam area jangkauan ibu jari (`ThumbRule`).
- **`UpdatePromptHost` (Modal + Pill Latar Belakang)**: Menampilkan popup catatan rilis (`_UpdateModalOverlay`) saat ada pembaruan APK, dapat diperkecil menjadi pill melayang (`_BackgroundPill`, tombol **Latar Belakang**), serta mendukung **Jeda / Lanjutkan** unduhan dan tombol **Pasang Sekarang** 1-tap.

---

### 2. Tab Home (Beranda)
Komponen: `HomeView` (`lib/ui/features/home/home_view.dart`) & `HomeViewModel`

Beranda dirancang menggunakan *Golden Ratio* (`61.8%` / `38.2%`) dan *Bento Layout* dengan dukungan *pull-to-refresh*:

1. **Hero Card Terpusat & Cuaca Terpadu**: Menampilkan sapaan waktu, jam *real-time* (`_IsolatedCenteredClockGreeting`), tanggal, serta ringkasan cuaca dalam satu kartu terpusat penuh (ketuk untuk membuka *bottom sheet* detail cuaca lengkap).
2. **Essentials & To-Do Strip**: Menampilkan status tugas aktif, alarm/pengingat terdekat, centang cepat 1-tap, dan akses langsung ke **Essentials Hub**.
3. **Social Reach**:
   - Menampilkan metrik dan *handle* **TikTok**, **Instagram**, dan **YouTube** (`@shakaru25`, `@haikal_mabrur`, `@AnakTentaraIDN` atau sesuai konfigurasi `/dash`).
   - Dilengkapi tombol **Sync** serta aksi tap langsung menuju profil media sosial terkait.
4. **Overview Tabungan, Baterai & Net Pinjaman**:
   - Kartu portrait **Tabungan** & **Baterai HP** yang memanjang vertikal dengan masing-masing *progress bar*, sisa menuju target, diikuti kartu **Net Saldo Pinjaman** terpisah.
   - *Pull-to-refresh* di beranda menyinkronkan ulang baterai, *social reach*, cuaca, tabungan, essentials, berita, dan ping server secara bersamaan.
5. **Aksi Cepat (`_SquareQuickAction`)**:
   - 5 tombol persegi `1:1` dalam satu baris bebas overflow: **Tabung**, **Hutang**, **Tugas** (buka `EssentialsPage`), **Catatan**, dan **Hitung** (membuka halaman `CalculatorPage`).
6. **Editorial News Feed ("Untuk Kamu")**:
   - Berita terkini dengan pembersihan tag/entitas HTML (`AppFormatters.cleanHtml`), timestamp relatif, *filter pill* kategori, dan ketuk artikel untuk membuka di browser.

---

### 3. Tab Keuangan (Finance)
Komponen: `FinanceView` (`lib/ui/features/finance/finance_view.dart`) & `FinanceViewModel`

Dibagi menjadi **2 halaman yang dapat digeser kanan-kiri (`PageView` + indikator tab halus tanpa tombol bawah)** dengan penyimpanan lokal SQLite (*offline-first*), tombol **Sync** ke backend, dan form `ClaySheetFrame` + `ClayTextField`:

1. **Sub-Tab Target Tabungan (`SavingsGoal` & `SavingsDetailPage`)**:
   - Tambah/edit target tabungan melalui menu titik tiga (**Edit** / **Hapus** dengan popup konfirmasi).
   - Setiap kartu menampilkan progres bar, sisa rupiah menuju 100%, serta tombol **"Selesaikan Tabungan (Tercapai!)"** otomatis saat target terpenuhi 100% untuk mengarsipkan pencapaian.
   - Ketuk kartu tabungan untuk membuka halaman penuh `SavingsDetailPage` berisi riwayat mutasi khusus tabungan tersebut; mutasi terakhir pada tab utama Keuangan dibatasi maksimal 3 entri.
2. **Sub-Tab Hutang / Piutang (`DebtEntry`)**:
   - Dua tombol persegi `1:1` di kiri & kanan (**Simpan Hutang Orang** & **Simpan Hutang Saya**) yang memanjang saat diketuk pertama untuk konfirmasi verifikasi 2 langkah.
   - Menu titik tiga pada setiap kartu mendukung **Edit**, **Tandai Lunas** (konfirmasi + keterangan opsional), dan **Hapus** dengan konfirmasi.

---

### 4. Tab Whiteboard (Kanvas Ide v1.3)
Komponen: `WhiteboardView` (`lib/ui/features/whiteboard/whiteboard_view.dart`) & `WhiteboardViewModel`

Kanvas kreatif portabel berbasis *vector stroke*, objek teks bebas, serta media lokal yang seluruhnya tersimpan di SQLite:

- **Multi-Board, Last Position View & Branding**: Tahan papan di bar atas untuk menyeret urutan kiri/kanan (`ReorderableListView`), simpan & pulihkan posisi kamera terakhir (`lastViewX/Y/Scale`) per papan, ganti nama/hapus papan, serta atur **warna logo** atau **gambar logo custom**.
- **Media di Papan (Foto, Video, Voice Note & Audio)**: Sisipkan foto, video (thumbnail + durasi + putar di player Android), **rekam Voice Note `.m4a`** (`RECORD_AUDIO`), dan audio dengan pemutar inline.
- **Idle Controls (2 Detik), Clear View & Fullscreen Landscape**: Tombol **Reset View**, **Clear View**, dan **Fullscreen** otomatis tersembunyi saat menggambar/drag dan muncul kembali setelah idle 2 detik. Clear View membutuhkan tahan **5 detik** untuk kembali ke mode edit; Fullscreen mendukung orientasi landscape dengan bar mengambang di tepi layar.
- **Bar Bawah & Popup Warna Besar**: Popup warna/kuas besar untuk mengganti warna goresan, ketebalan kuas, warna teks, dan warna latar sticky note.
- **Free-Transform Text Control**: Atur skala (`Slider`), rotasi (`-π` s.d. `+π`), edit teks, atau hapus teks langsung pada kanvas.

---

### 5. Tab Statistik (Stats)
Komponen: `StatsView` (`lib/ui/features/stats/stats_view.dart`) & `StatsViewModel`

Menyajikan telemetri perangkat dan layanan web dalam **2 sub-tab** dengan 1 tombol persegi `1:1` di kanan bawah (ikon ponsel ↔ ikon website) serta grafik batang Kobalt-ke-2%-merah:

#### A. Sub-Tab Ponsel & Spotify
1. **Kartu Telemetri Baterai (`ClayCard` + `GoldenSplitRow`)**:
   - Membaca data perangkat asli melalui `MethodChannel`: persentase baterai, status pengisian (*Charging/Discharging*), sumber daya (*Battery/USB/AC*), suhu (`°C`), voltase (`mV`), status kesehatan (*Health*), dan teknologi baterai (`Li-ion`, dll.).
2. **Spotify Tracker & Leaderboard**:
   - Mendukung dua sumber data: **Android Notification Listener** (membaca lagu yang diputar di HP secara lokal) dan **Spotify Web API** (menggunakan `spotifyClientId` dari `/dash`).
   - Menampilkan durasi mendengarkan **Hari Ini**, **Total Tercatat**, kartu lagu yang sedang/terakhir diputar (*Now Playing*), serta **Leaderboard Top 7 Lagu** lengkap dengan jumlah putar dan durasi.
3. **Penggunaan Ponsel (*Screen Time & App Leaderboard*)**:
   - Terintegrasi dengan izin **Usage Access** Android.
   - Menyediakan filter rentang waktu **Hari Ini (`1 hari`)** dan **7 Hari**.
   - Menampilkan total *screen time* serta **Top 10 Aplikasi** paling sering digunakan beserta ikon aplikasi asli dan bar rasio pemakaian.

#### B. Sub-Tab Web `haikaldev.my.id`
- **Status Server Real-Time**: Menampilkan indikator `ONLINE / OFFLINE`, kode status HTTP, dan tombol buka situs langsung.
- **Metrik Kinerja**: Menampilkan persentase **On-Time (%)**, **Latency (ms)**, **API Uptime** backend, serta riwayat cek latensi rata-rata (`recentChecks`).

---

### 6. Tab Tools & Shortcuts
Komponen: `ToolsView` (`lib/ui/features/tools/tools_view.dart`) & `AestheticCalculator` (`lib/ui/features/tools/calculator_widget.dart`)

1. **Shortcut Apps Favorit**:
   - Grid 4 kolom yang memuat daftar aplikasi favorit dari backend (`/dash`), lengkap dengan ikon asli aplikasi yang terpasang di Android dan aksi langsung meluncurkan aplikasi tersebut.
   - Dilengkapi tombol pintasan **Web Dash** menuju `https://be.haikaldev.my.id/dash`.
2. **All-in-One Essentials (`EssentialsPage` & `ReminderAlarmReceiver.kt`)**:
   - Halaman khusus **To-Do List**, **Pengingat Push Notification**, dan **Alarm Android** dengan navigasi geser kanan-kiri + indikator tab.
   - Menjadwal notifikasi & alarm presisi melalui `AlarmManager` native (`Matikan` / `Tunda 5m`, persisten saat restart via `BOOT_COMPLETED`, serta sinkronisasi ke backend).
3. **Utilitas Cepat: Kalkulator, Kurs & Tanggal (`CalculatorPage`)**:
   - Tombol **Kalkulator** dan **Kurs Mata Uang** membuka halaman penuh `CalculatorPage`.
   - Tahan tombol `=` lalu geser kiri/kanan pada switcher **liquid 3 mode**: **`Math`** (Standar & Scientific), **`Curs`** (Kurs Mata Uang Realtime, default `USD > IDR`), dan **`Tanggal`** (Selisih Hari, hari kerja, & Tambah/Kurang hari).
   - Ditenagai *parser* matematika *recursive-descent* (`MathEvaluator`), `DateGapCalculator`, serta riwayat 6 hasil terakhir.
4. **Kartu Pembaruan E-Haikal's!**:

---

### 7. Haikaru (Jaringan Neuron 3D + AI)
Komponen: `RelationPage`, `NeuronNetworkView`, `RelationChatPage`, `RelationViewModel` (`lib/ui/features/relation/`), `AppMarkdownText` (`lib/ui/core/markdown_text.dart`), backend `relation.js` + `geminiRotator.js` + Rust `eh_ai_engine` (`127.0.0.1:25101`).

- **Jaringan Sel Otak Neuron 3D Mengambang (Default Dark Terpisah)**: Memancar 360° dari **Soma pusat (`Haikaru`)** dengan **default Dark Mode independen** dari tema global (dilengkapi toggle tersendiri), ukuran card fleksibel via `TextPainter` (bebas crop teks), micro-float node super tenang (`1–2,8 px`), efek **kedalaman fokus tengah layar** (card jauh mengecil & memudar), serta kabel akson & sinapsis lintas kategori dengan **comet pulse sparks** hidup. Gestur: **1× tap** fokus (`1,16×`), **2× tap** lalu drag untuk memindahkan posisi node, **3× tap / tahan lama** untuk membuka popup blurry (`BackdropFilter`).
- **AI Chatbot Anti-Halusinasi + Gemini Helium Rotator**: Pool API key terenkripsi AES-256-GCM di `/dash` (limit ketat `RPM 4 / TPM 245.000 / RPD 19` per key, reset exact `America/Los_Angeles`), konteks **25-slot** dengan ringkasan otomatis di pesan ke-25, dukungan **model fallback opsional** (`GEMINI_FALLBACK_MODEL`), dan pencarian hybrid BM25/fuzzy berbahasa Indonesia.
- **AI Tree Reorganization + Riwayat & Undo 1-Tap**: AI dapat menganalisa, memberi saran, dan langsung merapikan tree (gabung kategori, ganti nama, pindah aturan, gabung aturan duplikat sambil mempertahankan seluruh bukti WA). Dilengkapi snapshot `rel_reorg_history` dan tombol **Urungkan** baik di bubble chat maupun langsung dari ikon riwayat di top bar `RelationPage`.
- **Media Multimodal, Kamera & Voice Note**: Tombol kirim berubah menjadi **ikon Mic (rekam Voice Note `.m4a`)** saat kolom teks kosong. Mendukung **Kamera** (dengan rotasi **EXIF** otomatis), **Foto**, **Video**, **Audio**, **Voice Note**, serta **File Lain** (PDF, TXT, MD, CSV, JSON, DOC/DOCX, XLS/XLSX, PPT/PPTX, ZIP, dll. hingga 16 MB), seek bar interaktif VN/audio, serta penyimpanan persisten di server.
- **UX Chat Lengkap**: Penyimpanan draft & tombol **Coba Lagi** saat gagal kirim, hapus sesi chat (dengan pembersihan media yatim di backend), impor **Screenshot Chat WhatsApp** ke aturan, serta rendering **Markdown** penuh (`AppMarkdownText` + `SelectionArea`).

---

### 8. Remote Config Terpusat (Zero-Field UI)
Komponen: `RemoteAppConfig` (`lib/data/models/remote_config_model.dart`)

Aplikasi menganut prinsip **tanpa *field* konfigurasi di dalam UI mobile**. Seluruh pengaturan dinamis dikelola dari web dashboard [`https://be.haikaldev.my.id/dash`](https://be.haikaldev.my.id/dash) dan disinkronkan via `GET /api/ehaikal/config`:

- **Cuaca**: `weatherCity`, `weatherLat`, `weatherLon`
- **Sosial Media**: `socialTiktok`, `socialInstagram`, `socialYoutube`
- **Integrasi Spotify**: `spotifyClientId`
- **Peluncur Favorit**: `favoriteApps` (daftar `packageName` Android)
- **Tampilan**: `appThemeDark` (sinkronisasi mode gelap/terang; default `false` / Light Mode)
- **Rilis APK**: `apkAvailable`, `apkVersionCode`, `apkVersionName`, `apkSizeBytes`, `apkSha256`, `apkDownloadUrl`, `apkReleaseNotes`

---

### 9. Auto Check & Background APK Update
Komponen: `AppUpdateService` (`lib/data/services/app_update_service.dart`), `UpdatePromptHost` (`lib/ui/features/update/update_prompt.dart`) & `MainActivity.kt`

Aplikasi memeriksa dan mengunduh pembaruan secara otomatis di latar belakang maupun manual melalui tab **Tools**, lengkap dengan kontrol **Unduh di Latar Belakang** dan **Jeda / Lanjutkan** berbasis HTTP `Range` pada berkas `.part`:

```mermaid
flowchart LR
    A["_bootstrap() / Cek Update"] --> B["Cek apkLatest.versionCode > versionCode lokal"]
    B -- "Sudah terbaru" --> C["Status: idle"]
    B -- "Ada versi baru" --> D["Cek cache APK & SHA-256"]
    D -- "Valid di cache" --> F["Status: readyToInstall"]
    D -- "Belum ada / berbeda" --> E["Stream / HTTP Range resume ke temp .part + progress %"]
    E -- "Jeda" --> P["Status: paused (simpan .part)"]
    P -- "Lanjutkan" --> E
    E --> G{"Verifikasi SHA-256"}
    G -- "Cocok" --> F
    G -- "Gagal" --> H["Hapus .part, status: error"]
    F --> I["UpdatePromptHost (Modal / Pill): Pasang Sekarang"]
    I --> J{"Izin Install Unknown Apps?"}
    J -- "Belum" --> K["Buka Settings Izin Android"]
    J -- "Sudah" --> L["Install via FileProvider Intent"]
```

- **Integrasi Native Android**:
  - `MainActivity.kt` menyediakan method `getAppVersionCode`, `canRequestPackageInstalls`, `openInstallUnknownAppsSettings`, dan `installApk`.
  - `AndroidManifest.xml` mendeklarasikan izin `REQUEST_INSTALL_PACKAGES` serta `androidx.core.content.FileProvider` yang dipetakan melalui `res/xml/file_paths.xml`.

---

## Arsitektur & Struktur Proyek

```text
lib/
├── main.dart                           # Entry point, bootstrap & inisiasi AppUpdateService
├── data/
│   ├── models/                         # Model domain & serialisasi JSON (termasuk Haikaru & Relation)
│   ├── repositories/                   # Abstraksi sumber data lokal & remote
│   └── services/                       # Layanan API, SQLite, platform channel, updater & Haikaru
└── ui/
    ├── core/                           # Design system, background, formatters & AppMarkdownText
    └── features/                       # Modul UI & ViewModel per fitur
        ├── essentials/                 # To-Do, Pengingat Push & Alarm Android
        ├── finance/                    # Tabungan, Detail Mutasi & Hutang/Piutang
        ├── haikaru/                    # Haikaru Jarvis Assistant
        ├── home/                       # Beranda Golden-Ratio & Berita
        ├── relation/                   # Jaringan Neuron 3D, Chat AI & Import WA
        ├── shell/                      # MainShell & Floating Warm Clay Dock
        ├── splash/                     # SplashLoadingView
        ├── stats/                      # Telemetri HP, Spotify & Monitor Web
        ├── tools/                      # Shortcuts & Kalkulator 3 Mode (Math/Curs/Tanggal)
        ├── update/                     # UpdatePromptHost (Modal & Pill latar belakang)
        └── whiteboard/                 # Papan Kanvas Ide v1.3

rust/
├── eh_core/                            # Search hybrid BM25/fuzzy, WA stitcher, context packer, layout
└── eh_ai_engine/                       # Sidecar AI engine & Gemini Helium API-rotator

docs/
├── HAIKARU_JARVIS.md                   # Dokumentasi fase awal Haikaru Jarvis
└── RANCANGAN_V2_RUST_RELATIONSHIP_AI.md # RFC arsitektur Rust & Relationship AI
```

---

## Panduan Build, Analisis & Pengujian

### Prasyarat Lingkungan
- **Flutter SDK** (`>= 3.6.2` Dart SDK)
- **Android SDK** & **Gradle `8.14.1`** / **AGP `8.5.1`** / **Kotlin `1.9.22`**
- **Rust Toolchain (stable)** untuk workspace `rust/`

### Perintah Pengembangan

```powershell
# 1. Resolve dependency (gunakan --offline jika cache pub sudah tersedia)
flutter pub get --offline

# 2. Analisis statis kode Dart
dart analyze

# 3. Jalankan unit & widget tests (pastikan NO_PROXY diatur bila memakai proxy lokal)
$env:NO_PROXY = "localhost,127.0.0.1,::1"
flutter test --no-pub

# 4. Jalankan unit tests workspace Rust
Push-Location rust
cargo test --locked
Pop-Location

# 5. Build APK release arm64 (APP_SYNC_KEY wajib diisi dari server/.env)
flutter build apk --release --target-platform android-arm64 --no-pub --dart-define=APP_SYNC_KEY=$env:APP_SYNC_KEY
```

> Hasil build release tersimpan di `build/app/outputs/flutter-apk/app-release.apk`. Jangan pernah menyimpan `APP_SYNC_KEY`, `VAULT_MASTER_KEY`, `.env`, keystore, maupun APK di dalam Git — lihat [SECURITY.md](SECURITY.md).

---

## Distribusi & Rilis

Rilis APK terbaru dipublikasikan ke backend `Portofolio-2.0` (`backend/releases/E-Haikals-latest.apk`) dan disinkronkan melalui PM2 (`haikaldev-api`):

| Saluran | Akses / Endpoint | Keterangan |
| :--- | :--- | :--- |
| **Web Dashboard** | `https://be.haikaldev.my.id/dash` | Mengelola seluruh konfigurasi remote dan tombol download APK manual. |
| **Config API** | `GET https://be.haikaldev.my.id/api/ehaikal/config` | Mengembalikan konfigurasi remote serta `apkLatest` (`versionCode`, `sizeBytes`, `sha256`, `downloadUrl`). |
| **Direct APK Stream** | `GET https://be.haikaldev.my.id/api/ehaikal/apk/download` | Endpoint unduhan langsung APK yang digunakan oleh `AppUpdateService`. |

---

## Repositori & Status

- **GitHub**: [`AnakTentara/ElectronicHaikals`](https://github.com/AnakTentara/ElectronicHaikals)
- **CI**: GitHub Actions otomatis menjalankan `dart analyze`, `flutter test`, dan `cargo test --locked` pada setiap push/PR ke `main`.
- **Riwayat Perubahan**: Lihat [CHANGELOG.md](CHANGELOG.md).
- **Lisensi**: Proyek personal (All Rights Reserved — hubungi pengelola sebelum distribusi ulang).
