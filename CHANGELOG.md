# Changelog

## [1.4.3+20] - 2026-12-26

### Fixed & Optimized
- **Perbaikan Teks Gelap di Dark Mode (`RuangKita` / `Haikaru`)**:
  - Memperbaiki *context shadowing* pada `RelationPage` agar tombol dock bawah (`Aturan`, `Tanyakan`, `WA`), status kosong, header, ikon, serta dialog proses Import WA selalu memakai tema Dark Mode lokal Haikaru — bukan tema Light Mode global.
  - Membungkus seluruh `showModalBottomSheet` dan `showDialog` di `RelationChatPage` (Lampiran, Preview Gambar, Sesi Percakapan AI, konfirmasi hapus sesi) dengan tema lokal Haikaru agar tidak jatuh ke Light Mode pada root `Navigator`.
  - Memperkuat `AppTypography.buildTheme(Brightness.dark)` (`onSurface`, `iconTheme`, `dialogTheme`, `popupMenuTheme`, `chipTheme`, `textButtonTheme`, `checkboxTheme`, `switchTheme`, `snackBarTheme`).
  - Meningkatkan kontras warna tautan, label memori/reorganisasi, dan subtitle aturan di dalam popup kategori berlatar custom.
- **Optimasi Performa `NeuronNetworkView` (Anti Lag / Patah-Patah)**:
  - Menghapus seluruh `BackdropFilter` pada setiap node neuron dan 3 pill overlay di atas kanvas serta menggantinya dengan gradient kaca obsidian solid-transparan ringan.
  - Menghapus seluruh `MaskFilter.blur` di `_NeuronFilamentPainter.paint()`, menggantinya dengan stroke berlapis & halo konsentris, serta menggunakan ulang objek `Paint`/`Path`.
  - Memisahkan animasi sinyal kabel & *micro-float* (`Transform.translate`) dari rebuild widget tree: card node kini di-cache, tidak lagi memicu rebuild atau merestart `AnimatedOpacity`/`AnimatedScale` setiap frame, dan depth fokus hanya dihitung ulang saat kamera berpindah signifikan.
  - Mematikan animasi `AuroraMeshBackground` tersembunyi di belakang kanvas `RelationPage` dan `RelationChatPage`.
- **Versi**: Memperbarui `pubspec.yaml` menjadi `1.4.3+20`.

## [1.4.2+19] - 2026-12-26

### Added & Changed
- **Haikaru Jarvis Personal Assistant**: Menambahkan UI assistant sci-fi baru dengan chat session, voice command native Android, deep link `haikaru://listen`, prefix `Haikaru,`, serta action launcher untuk tool eksternal.
- **Gemini Helium Priority**: Backend E-Haikal's tetap menggunakan `gemini-helium` sebagai model pool utama; jalur Live disiapkan dengan `gemini-4-live`.
- **Personal Mode**: AI-Haikaru lama dikonfigurasi agar hanya melayani prefix Haikaru, sementara Griphub, OhhMyAgent, auto-reaction, dan subscription mode dinonaktifkan.
- **Backend Release**: APK versi `1.4.2+19` dipublikasikan ke backend portfolio agar mekanisme auto-update E-Haikal's dapat mendeteksinya.


Semua perubahan penting pada proyek **E-Haikal's!** (`id.haikaldev.electronichaikal`) dicatat di dokumen ini.

## [1.4.1+18] - 2026-12-25

### Changed & Fixed
- **Penyempurnaan `Haikaru` 3D Neuron Network (`NeuronNetworkView`, `RelationPage`)**:
  - **Card Fleksibel Tanpa Teks Terpotong**: Mengukur ukuran setiap node kategori & aturan secara akurat memakai `TextPainter` (lebar fleksibel & tinggi bebas tanpa batas potong) sehingga tidak ada lagi teks yang ter-crop.
  - **Gerakan Node Tenang (1–3 px) & Kabel Lebih Hidup**: Mengurangi goyangan node menjadi micro-float halus (`1,0–2,8 px`) agar nyaman dibaca, sembari memperkuat animasi sinyal berjalan (*comet trail* ganda & dasbor aliran sinapsis) pada kabel akson dan sinapsis lintas kategori.
  - **Efek Kedalaman Fokus Layar (Center Focus Depth)**: Node di luar titik tengah layar otomatis mengecil (`~0,79×`) dan agak memudar (`~0,42` opasitas), sedangkan node di tengah layar tetap tajam penuh (`1,0×`).
  - **Tata Gestur Baru**:
    - **1× Tap**: Fokus saja — memperbesar node secara halus (`1,16×`) & menerangi kabel terkait (tanpa membuka popup).
    - **2× Tap Cepat**: Mengaktifkan **Mode Geser (Drag)** — seret node bebas ke posisi mana pun (tersimpan permanen di `SharedPreferences`). Tahan tombol *re-center* untuk mereset semua posisi.
    - **3× Tap Cepat** atau **Hold / Tekan Lama**: Membuka popup detail berlatar blur (`BackdropFilter`).
  - **Default Dark Mode Terpisah**: `Haikaru` (termasuk `RelationChatPage`) kini **default Dark Mode** independen dari tema global aplikasi, lengkap dengan tombol toggle matahari/bulan tersendiri di header `Haikaru` (`haikaru_dark_mode_v1`).
- **Versi**: Memperbarui `pubspec.yaml` menjadi `1.4.1+18`.

## [1.4.0+17] - 2026-12-25

### Changed & Added
- **Beranda Bersih & Minimalis (`HomeView`)**:
  - Menghapus kartu besar **Tugas & Pengingat** dan **Ruang Kita (AI)** dari Beranda agar kembali bersih dan lapang.
  - Memindahkan akses **Tasks** ke dalam baris tombol persegi **`Aksi Cepat`** (lengkap dengan badge jumlah tugas aktif yang sangat ringkas).
  - Mengganti badge status **`(Web)` / `ms`** di kanan atas dengan tombol teks bersih **`Haikaru`** (tanpa kotak pill, tanpa titik berkedip, dan tanpa subtitle generik `"Personal Daily Hub"`).
  - Merapikan elemen visual berlebih: baris cuaca langsung menyatu tanpa pill ganda, ikon `Tabungan`/`Baterai` lebih bersih, metadata berita `Untuk Kamu` disederhanakan (`Kategori · Sumber · waktu`), dan tombol `Refresh`/`Offline` Social Reach lebih minimalis.
- **Jaringan Sel Otak Neuron 3D Mengambang (`Haikaru` / `NeuronNetworkView`)**:
  - Mengganti pohon kiri-ke-kanan kaku dengan **jaringan sel neuron 3D organik yang memancar 360° dari tengah** (soma **`Haikaru`** bercahaya dengan efek bernapas & pantulan 3D lensa).
  - Node kategori & aturan mengambang dengan **efek paralaks kedalaman Z-axis**, urutan gambar berdasarkan kedalaman (*painter's algorithm*), partikel debu saraf halus, serta **kilatan sinyal (action-potential sparks)** yang berjalan di sepanjang akson.
  - **Sinapsis Lintas Kategori Otomatis (`NeuronGraphBuilder`)**: aturan yang saling berkaitan (kesamaan kata kunci berakar/sinonim atau kode emosi non-`umum`) meskipun berbeda kategori kini dihubungkan oleh lengkungan sinapsis bergradasi warna + sparks, dan tampil pada popup detail aturan (*"Terhubung Lintas Kategori"*).
  - Mendukung pan/pinch-zoom bebas, tombol re-center ke soma, serta tetap mempertahankan popup blurry (`BackdropFilter`) + edit teks tanpa batas + warna card custom.
- **Versi**: Memperbarui `pubspec.yaml` menjadi `1.4.0+17`.

## [1.3.7+16] - 2026-12-23

### Added & Security
- **Kalkulator 3 Mode dengan Switcher Liquid (`AestheticCalculator` & `CalculatorPage`)**:
  - Menahan tombol **`=`** kini memunculkan popup switcher **3 mode**: **`Math`** | **`Curs`** | **`Tanggal`** dengan indikator aktif **`isActive` bergaya liquid** (peregangan/squish fluid mengikuti geseran jari kiri-kanan, baik langsung saat menahan & menggeser `=` maupun menggeser/mengetuk pill pada popup).
  - Menambahkan mode **`Tanggal`** (`DateGapCalculator`) dengan 2 sub-mode:
    - **Selisih Hari**: Menghitung selisih tanggal secara akurat (total hari, tahun/bulan/hari, minggu + sisa hari, hari kerja Sen–Jum, total jam, serta nama hari Indonesia).
    - **Tambah / Kurang**: Menghitung tanggal hasil dengan tombol cepat (`7`, `30`, `90`, `100`, `365` hari) atau keypad angka langsung.
- **Pengamanan Server & Kunci Sinkronisasi (`VAULT_MASTER_KEY` & `APP_SYNC_KEY`)**:
  - Mengaktifkan `VAULT_MASTER_KEY` (identik dengan `.vault_key`, mendukung format 64-hex langsung di `geminiRotator.js` sehingga 7/7 API key tetap terbaca) dan `APP_SYNC_KEY` acak 256-bit di `backend/.env`.
  - Menyertakan header `X-App-Key` saat build rilis (`--dart-define=APP_SYNC_KEY=...`) termasuk pada `downloadMediaToCache` dan `Image.network` di `Ruang Kita`. Endpoint `/api/ehaikal/config` dan `/api/ehaikal/apk/download` tetap publik agar auto-update berjalan lancar.
- **Versi**: Memperbarui `pubspec.yaml` menjadi `1.3.7+16`.

## [1.3.6+15] - 2026-12-23

### Added, Fixed & Optimized
- **Perapian UX Chat & Tree `Ruang Kita`**:
  - **Simpan Draft & Tombol Coba Lagi (`Retry`)**: Jika pengiriman chat gagal (`503`/timeout), bubble sementara dihapus agar tidak duplikat, teks & lampiran otomatis dikembalikan ke kolom input, dan tombol **Coba Lagi** muncul langsung di kartu error.
  - **Hapus Sesi Chat**: Menambahkan tombol hapus sesi (dengan dialog konfirmasi) pada sheet *Sesi Percakapan AI* serta pembersihan file media yatim di backend saat sesi dihapus.
  - **Riwayat Reorganisasi dari Layar Tree**: Menambahkan ikon riwayat di top bar `RelationPage` agar daftar perubahan tree (`GET /api/relation/reorg-history`) dan tombol **Urungkan** selalu mudah dijangkau tanpa harus mencari sesi chat lama.
  - **Kamera Langsung, EXIF Rotation & Seek Bar Audio/VN**: Menambahkan opsi **Kamera** pada `+` Lampiran (`MediaStore.ACTION_IMAGE_CAPTURE` via `FileProvider`), pembacaan orientasi **EXIF** di `MainActivity.kt` agar foto portrait tidak miring/terbalik, serta **`Slider` interaktif** untuk menggeser durasi Voice Note/audio.
  - **Seleksi Teks AI (`SelectionArea`)**: Output `AppMarkdownText` kini bisa diblok dan disalin sebagian dari dalam bubble AI.
- **Kesiapan Auth Opsional (`X-App-Key`)**: `BackendApiService` dan `RelationViewModel` kini mendukung `--dart-define=APP_SYNC_KEY=...` (default kosong agar kompatibel dengan server saat ini).
- **Backend & Data Hygiene (`Portofolio-2.0`)**:
  - Menambahkan cache SHA-256 APK (`backend/src/utils/apkMeta.js`) berbasis `size + mtimeMs` sehingga `/api/ehaikal/config` dan `/dash` tidak lagi membaca ulang 20 MB APK ke RAM di setiap poll.
  - Menaikkan batas JSON Express dari `25mb` ke `32mb` agar lampiran 16 MB Base64 tidak terkena HTTP `413`.
  - Menambahkan dukungan model fallback opsional (`GEMINI_FALLBACK_MODEL` / `app_preferences.ai_fallback_model`) serta jeda jitter backoff di `geminiRotator.js` saat terjadi lonjakan `503`.
  - Membersihkan sesi yatim timeout lama (`sess_ba9eace7-9d3`) serta merapikan kapitalisasi & `mood_type` aturan yang belum rapi.
  - Menambahkan template `backend/.env.example`.
- **Dokumentasi**: Memperbarui `README.md` dari `1.1.0+7` ke `1.3.6+15` (tema Dark Mode Liquid Glass Obsidian, `Ruang Kita`, Rust `eh_ai_engine`, Gemini Helium Rotator, Papan Catatan v1.3, Media/VN/File/Kamera, dan Markdown renderer).
- **Versi**: Memperbarui `pubspec.yaml` menjadi `1.3.6+15`.

## [1.3.5+14] - 2026-12-22

### Added
- **Format Markdown Lengkap pada Output AI (`AppMarkdownText`)**:
  - Menambahkan widget `AppMarkdownText` tanpa dependensi eksternal di `lib/ui/core/markdown_text.dart`.
  - Mendukung `**bold**`, `__bold__`, `*italic*`, `_italic_` (aman untuk ID snake_case seperti `cat_039f0b5e` dan `ngambek_ringan`), `***bold italic***`, `~~strikethrough~~`, `` `inline code` ``, blok kode (` ``` `), heading (`#`–`####`), bullet list (`-`, `*`, `•`), numbered list (`1.`), blockquote (`>`), garis pemisah (`---`), tabel Markdown sederhana, serta tautan `[teks](https://...)` yang bisa diketuk.
  - Diterapkan pada seluruh output AI di `RelationChatPage` (isi balasan, `triggerMatch`, poin `LAKUKAN`/`HINDARI`, draf pesan, dan ringkasan memori 25-slot) serta ringkasan **Search AI** di `RelationPage`.
- **Versi**: Memperbarui `pubspec.yaml` menjadi `1.3.5+14`.

## [1.3.4+13] - 2026-12-22

### Added & Fixed
- **Media, File & Voice Note di Chat `Ruang Kita` (`RelationChatPage`, `relation.js`, `MainActivity.kt`)**:
  - Tombol kirim di kanan kini berubah menjadi **ikon Mikrofon (rekam Voice Note)** saat kolom teks kosong & belum ada lampiran, dan otomatis kembali menjadi **ikon Kirim** saat ada teks draft atau lampiran.
  - Menambah tombol **`+` Lampiran** untuk memilih **Foto**, **Video**, **Audio**, **Voice Note (`.m4a`)**, dan **File Lain** (`PDF`, `TXT`, `MD`, `CSV`, `JSON`, `DOC/DOCX`, `XLS/XLSX`, `PPT/PPTX`, `ZIP`, dll. hingga 16 MB).
  - Menambahkan strip pratinjau lampiran sebelum kirim, rendering bubble kaya (preview foto fullscreen berlatar blur, video player eksternal, audio/VN play/pause inline dengan progress bar, dan kartu file yang bisa dibuka di perangkat), serta penyimpanan persisten di server (`GET /api/relation/media/:fileName` + kolom `media_json`).
  - Konteks multimodal dikirim langsung ke `gemini-helium` (gambar, video, audio/VN, PDF inline; file teks dibaca langsung hingga 24 KB) dengan estimasi token media yang akurat di `geminiRotator.js`.
- **Perbaikan Timeout Reorganisasi Tree (`relation.js`, `geminiRotator.js`, `RelationViewModel`)**:
  - Menemukan penyebab error *"Timeout menghubungi Gemini Helium."* saat meminta organisir/rapikan tree: panggilan Turn 1 + Turn 2 berturut-turut dengan `thinkingLevel: low/medium` & timeout `45s` melewati batas waktu.
  - Permintaan reorganisasi/audit tree kini mengambil `get_category_tree` + profil langsung di server (0 ms, menghemat 1 RPD!), memanggil `gemini-helium` **1 kali saja** dengan `thinkingLevel: low` (`timeoutMs: 28s`), serta menurunkan Turn 1 chat biasa ke `thinkingLevel: minimal` (`timeoutMs: 18s`) dengan fallback lokal otomatis.
  - Mencatat timeout jaringan ke `ai_request_ledger` (`408 TIMEOUT`) dan menambahkan pesan error `TimeoutException` yang ramah di aplikasi.
- **Versi**: Memperbarui `pubspec.yaml` menjadi `1.3.4+13`.

## [1.3.3+12] - 2026-12-22

### Added
- **AI Chatbot Reorganisasi Tree Aturan (`Ruang Kita`)**:
  - Chatbot AI (`POST /api/relation/chat`) kini dapat **menganalisa, memberi saran, dan langsung merapikan struktur tree** (menggabungkan kategori yang terbagi, mengganti nama kategori, memindahkan aturan antar kategori, serta menggabungkan aturan duplikat tanpa memotong teks dan tetap mempertahankan seluruh bukti WA `rel_rule_evidence`).
  - Tetap hemat kuota Gemini Helium (**2 panggilan API per giliran**) karena tool `get_category_tree` dipanggil paralel/otomatis di server dan eksekusi perubahan tree dilakukan atomik secara lokal (0 kuota tambahan).
  - Menambahkan tabel snapshot `rel_reorg_history`, kolom `reorg_json` pada `rel_chat_messages`, serta endpoint `GET /api/relation/reorg-history`, `POST /api/relation/reorg/apply`, dan `POST /api/relation/reorg/:id/revert`.
  - Menambahkan **Kartu Audit Perubahan Tree** dengan tombol **Urungkan (Undo) 1-tap**, **Kartu Usulan Reorganisasi** dengan tombol **Terapkan ke Tree**, chip starter *"Coba koreksi & rapikan tree aturan kita"*, dan refresh pohon otomatis setelah perubahan diterapkan/diurungkan.
- **Versi**: Memperbarui `pubspec.yaml` menjadi `1.3.3+12`.

## [1.3.2+11] - 2026-12-22

### Changed & Added
- **Popup Blurry Ruang Kita (`RelationPage`)**:
  - Menghapus perilaku sembunyikan/collapse saat mengetuk node kategori di pohon.
  - Mengetuk **node kategori** maupun **node aturan** kini membuka **popup mengambang dengan latar belakang blur** (`BackdropFilter`) yang menampilkan seluruh isi teks secara utuh.
  - Menambahkan tombol **menu garis tiga (`≡`)** di popup untuk:
    - **Edit Teks Penuh** (tanpa batas karakter — juga menghapus pemotongan `<= 48 karakter` pada AI prompt dan fallback lokal di `relation.js`).
    - **Edit Warna Card** dengan pemilih terpisah untuk **Warna Background** dan **Warna Stroke / Garis Tepi**, tersimpan permanen di SQLite (`rel_categories` & `rel_rules` kolom `bg_color_hex` & `stroke_color_hex`).
    - **Hapus Aturan** langsung dari menu popup.
  - Node pada pohon kini menggunakan tinggi dinamis & warna background/stroke custom masing-masing tanpa memotong teks.
- **Versi**: Memperbarui `pubspec.yaml` menjadi `1.3.2+11`.

## [1.3.1+10] - 2026-12-22

### Fixed
- **Double Keyboard Padding (`RelationPage`)**: Menghapus `Padding(bottom: viewInsetsOf)` ganda pada sheet **Tambah Aturan**, **Search AI**, dan **Profil Hubungan** (karena `ClaySheetFrame` sudah menangani `viewInsetsOf`), sehingga kolom teks tidak lagi terdorong terlalu ke atas saat keyboard muncul.
- **Timeout Tambah Aturan AI (`relation.js`, `geminiRotator.js`, `RelationViewModel`)**:
  - Menyetel `thinkingConfig.thinkingLevel` yang tepat per task (`minimal` untuk klasifikasi aturan & `search_ai`, `low` untuk `chat_plan`/`summary_25`/`wa_ocr`, `medium` untuk `chat_synth`/`rule_extract`) — sebelumnya default `high` membuat `gemini-helium` memakan ~40 detik & ~1.700 token hanya untuk 1 aturan pendek.
  - Mempercepat failover pada `rules/ingest` (`maxRetries: 2`, `timeoutMs: 18000`) agar otomatis beralih ke fallback lokal saat Google `503` high-demand tanpa menggantung.
  - Tidak memotong kuota RPD pada HTTP `400`, serta menaikkan client timeout `ingestRule` menjadi `65s`.
- **Versi**: Memperbarui `pubspec.yaml` menjadi `1.3.1+10`.

## [1.3.0+9] - 2026-12-22

### Added & Changed
- **Pembaruan Besar Papan Catatan (`WhiteboardView`, `WhiteboardViewModel`, `WhiteboardNote`)**:
  - **Last Position View**: Posisi kamera (`x`, `y`, `scale`) kini disimpan otomatis per papan dan dipulihkan saat papan dibuka kembali.
  - **Branding, Rename, Reorder & Delete Papan**: Tambah tombol pengaturan papan (`tune`) & menu titik tiga di daftar **Semua Papan Ide** untuk ganti nama, pilih **warna logo papan**, unggah **gambar logo custom**, serta hapus papan (dengan konfirmasi). Urutan slide papan tetap bisa diatur via drag kiri/kanan.
  - **Media di Papan (Gambar, Video, Voice Note & Audio)**: Native Android bridge di `MainActivity.kt` untuk menyisipkan gambar, video (thumbnail + durasi + putar di player Android), **rekam Voice Note `.m4a`** (`RECORD_AUDIO`), dan file audio (playback langsung dengan progress bar).
  - **Idle Controls (2 Detik)**: Tombol **Reset View**, **Clear View**, dan **Fullscreen** otomatis tersembunyi saat menggeser/menggambar/drag dan muncul kembali setelah idle 2 detik.
  - **Clear View (Tahan 5 Detik)** & **Fullscreen Landscape**: Clear View menyembunyikan seluruh bar UI dan meminta tahan layar **5 detik** (lengkap dengan progress ring) untuk kembali ke mode edit. Fullscreen mendukung orientasi **landscape/portrait** dengan UI bar mengambang di ujung tepi layar.
  - **Bar Bawah & Popup Warna Besar**: Bar bawah diringkas dan ditambah popup **Warna & Kuas** besar untuk mengganti warna goresan, ketebalan kuas, warna teks, dan warna latar sticky.
- **Dark Mode Identik dengan Website `haikaldev.my.id`**:
  - Mengganti palet Warm Espresso dengan **Liquid Glass Obsidian** (`#060814`, `#090D1A`, `#0D1222`, `#161C30`, `#F8FAFC`, `#94A3B8`, glow biru `#3B82F6` & ungu `#8B5CF6`).
- **Versi**: Memperbarui `pubspec.yaml` menjadi `1.3.0+9`.

## [1.2.0+8] - 2026-12-22

### Added
- **Ruang Kita (Relationship Intelligence Hub)**:
  - Menambahkan halaman **Ruang Kita** (`RelationPage`, `RelationChatPage`, `RelationViewModel`) yang terhubung ke backend & **Rust engine `eh_ai_engine.exe`**.
  - Visualisasi **Pohon Aturan Kiri-ke-Kanan** (Reingold-Tilford Rust layout + cubic Bezier edges, pinch-to-zoom, collapse/expand kategori, detail aturan beserta bukti chat WA).
  - Tombol **Tanyakan** membuka chatbot AI per session (default sesi baru, bisa lanjut sesi lama) dengan **parallel `tool_call` anti-halusinasi**, klasifikasi emosi/marah, Do/Don't, draf balasan WA, dan memori bergulir **tepat 25 slot** (ringkasan kumulatif di slot 1 + 24 pesan terbaru, arsip mentah lossless).
  - **Search AI** hybrid BM25 + fuzzy trigram Bahasa Indonesia (Rust) dan **Batch Import Screenshot WhatsApp** (`MainActivity.kt` native multi-picker + Rust LCS overlap stitcher + Staging Review).
- **Gemini Helium API-Rotator (`/dash` & `eh_ai_engine`)**:
  - Pool banyak API key terenkripsi **AES-256-GCM** dengan batas keras per key **`RPM 4` / `TPM 245.000` / `RPD 19` (reset `00:00 PT`)**.
- **Berita Harian `00:00 WIB`**: Cache SQLite `news_cache` berbasis tanggal `Asia/Jakarta` agar bertahan saat restart server.

### Fixed & Improved
- **Clearance Tombol Keuangan (`FinanceView`)**: Menaikkan CTA bawah ke `ThumbRule.ctaAboveDock` (`118dp` di atas safeBottom) agar bebas tabrakan dengan orb bulat tengah **Keuangan**.
- **Foreground Refresh 1 Menit**: Baterai, suhu HP (`PowerManager.isInteractive`), cuaca, dan Social Reach kini otomatis refresh tiap **60 detik hanya saat aplikasi terbuka & layar menyala**.
- **Offline Social Reach**: Menyimpan angka terakhir secara lokal dan menampilkan **titik merah + label `Offline`** saat tidak terhubung ke backend (tidak pernah reset ke `0`).
- **Versi**: Memperbarui `pubspec.yaml` menjadi `1.2.0+8`.

## [1.1.0+7] - 2026-12-19

### Added
- **All-in-One Essentials (`EssentialsPage`, `EssentialsViewModel`, `ReminderAlarmReceiver.kt`)**:
  - Menambahkan fitur lengkap **To-Do List**, **Pengingat Push Notification**, dan **Alarm Android** dengan penjadwalan presisi (`AlarmManager.setAlarmClock` / `setExactAndAllowWhileIdle`), nada alarm + getar, aksi notifikasi **Matikan** & **Tunda 5m** (*Snooze*), serta pemulihan jadwal otomatis saat HP restart (`BOOT_COMPLETED`).
  - Menambahkan tabel SQLite `reminders` (`LocalDbService` v2) beserta sinkronisasi penuh ke backend `Portofolio-2.0` (`GET/POST /api/ehaikal/sync`).
  - Menambahkan ringkasan **Essentials & To-Do** interaktif di `HomeView` dan kartu **All-in-One Essentials** di `ToolsView`.
- **Selesaikan Tabungan Tercapai (`FinanceView` & `SavingsDetailPage`)**:
  - Menambahkan tombol **"Selesaikan Tabungan (Tercapai!)"** secara otomatis saat saldo mencapai atau melampaui target 100%, lengkap dengan sheet konfirmasi catatan pencapaian, arsip **Tercapai & Digunakan**, serta opsi mengaktifkan kembali.
  - Menambahkan kolom `completed`, `completed_at`, dan `completion_note` di SQLite lokal & backend `savings_goals`.

### Changed & Fixed (QA Polish)
- **Navigasi Swipe Tabungan ↔ Hutang (`FinanceView`)**: Menghapus tombol switcher bawah yang memakan tempat dan menggantinya dengan geser kanan/kiri (`PageView`) + indikator tab halus (`_FinanceSwipeIndicator`).
- **QA & Stabilitas UI**:
  - Menambahkan `AppFormatters.parseRupiah` agar input nominal bertitik/koma (`50.000`) selalu terbaca akurat di seluruh form Keuangan.
  - Memperbaiki potensi overflow `HomeView` pada tombol `Aksi Cepat` 1:1 dan tinggi kartu `Tabungan` / `Baterai` dengan `IntrinsicHeight` & `FittedBox`.
  - Memperbaiki posisi orb bulat tengah `Keuangan` di `MainShell` agar sejajar sempurna dengan 4 tab lainnya.
  - Menyesuaikan palet warna default `WhiteboardViewModel` (`#2563EB` Cobalt + tinta espresso `#2A1F17`) agar goresan langsung kontras pada tema terang default.
- **Versi**: Memperbarui `pubspec.yaml` menjadi `1.1.0+7`.

## [1.0.0+6] - 2026-12-10

### Changed
- **Kalkulator Full-Screen (`CalculatorPage` & `AestheticCalculator`)**: Memperluas tampilan display kalkulator mengisi sisa tinggi layar secara fleksibel (`fullScreen: true` + `Expanded` + `Spacer`) dan menyesuaikan tinggi tombol keypad agar nyaman mengisi layar penuh di perangkat 20:9.
- **Versi**: Memperbarui `pubspec.yaml` menjadi `1.0.0+6`.

## [1.0.0+5] - 2026-12-10

### Added
- **Kalkulator Halaman Penuh & Kurs Mata Uang Realtime (`CalculatorPage` & `CurrencyService`)**:
  - Memindahkan kalkulator menjadi halaman penuh (`CalculatorPage`) dari Beranda maupun Tools, serta menambah dua utilitas cepat **Kalkulator** dan **Kurs Mata Uang** di `ToolsView`.
  - Tahan tombol `=` (`onLongPress`) memunculkan popup kecil yang dapat digeser/diketuk untuk beralih ke mode **Kurs Mata Uang Realtime**, default `USD > IDR`, dan mengingat pasangan mata uang terakhir via `SharedPreferences`.
- **Halaman Detail Tabungan (`SavingsDetailPage`)**:
  - Mengetuk kartu tabungan di `FinanceView` membuka `SavingsDetailPage` dengan progres penuh, tombol `+ Setor` / `- Tarik`, serta riwayat mutasi khusus tabungan tersebut.
- **Konfirmasi & Manajemen Pinjaman Gaya Website Absensi**:
  - Menambahkan tombol ganda 1:1 kanan & kiri (**Simpan Hutang Saya** & **Simpan Hutang Orang**) yang memanjang saat diketuk pertama kali untuk verifikasi.
  - Menambahkan menu titik tiga (`Edit`, `Tandai Lunas` dengan konfirmasi & keterangan opsional, dan `Hapus` dengan konfirmasi) pada kartu Tabungan dan Pinjaman.
- **Popup Semua Papan Ide & Drag Reorder di Catatan (`WhiteboardView`)**:
  - Menambahkan `ReorderableListView` horizontal untuk menahan & menyeret papan kiri/kanan beserta tombol grid 4 kotak (**Semua Papan Ide**) dengan pencarian dan filter urutan (`Terakhir Diupdate`, `Waktu Dibuat`, `A - Z`, `Z - A`).
- **Proteksi Anti-Clone (`AndroidManifest.xml` & `MainActivity.kt`)**:
  - Menolak Samsung Dual Messenger / multi-user / app cloner melalui meta-data manifest serta pemeriksaan runtime profil user dan identitas paket pada `MainActivity.onCreate`.

### Changed
- **Bottom Navigation Bar (`MainShell`)**: Mengubah urutan tab menjadi `Beranda` → `Catatan` → orb bulat menonjol **Keuangan** di tengah → `Statistik` → `Tools`.
- **HomePage (`HomeView`)**:
  - Sapaan, jam, tanggal, dan ringkasan cuaca disatukan dalam satu kartu hero terpusat penuh.
  - Kartu **Tabungan** dan **Baterai** dibuat memanjang vertikal dengan progress bar masing-masing, memisahkan **Net Saldo Pinjaman** menjadi kartu tersendiri.
  - Menambahkan resync menyeluruh saat pull-to-refresh (baterai, social reach, cuaca, tabungan, news, dan web ping).
  - Mengubah **Aksi Cepat** menjadi 5 tombol persegi 1:1 agar muat dalam satu baris; serta memformat & membersihkan tag HTML pada berita (`AppFormatters.cleanHtml`).
- **Keuangan (`FinanceView`)**: Membatasi tampilan **Mutasi Terakhir** menjadi maksimal 3 item di halaman utama Keuangan serta menambahkan indikator sisa rupiah (`Kurang Rp ... lagi biar 100%` / `%`) di setiap kartu tabungan.
- **Statistik (`StatsView`)**: Mengganti bar pemilih tab bawah menjadi 1 tombol persegi 1:1 di kanan bawah dengan ikon ponsel yang berubah menjadi ikon website saat diketuk.
- **Versi**: Memperbarui `pubspec.yaml` dari `1.0.0+4` menjadi `1.0.0+5`.

## [1.0.0+4] - 2026-12-09

### Added
- **Sistem Desain 60-30-10 Warm Claymorphism 2.0 (Default Light Mode)**:
  - Menambahkan palet **Warm Cream Paper** (`#F4F1EE` → `#EDE7E1`, clay `#FCF9F6`, tinta `#2A1F17`) sebagai mode default (`AppThemeController`, `_isDark = false`) beserta mode malam **Warm Espresso** (`#1B1714` → `#14110F`) dan persistensi `SharedPreferences` (`loadSavedPreference()`).
  - Menambahkan aksen 10% **Biru-Kobalt hangat** (`#2563EB` / `#1D4ED8` / `#3B82F6`) dengan gradien **2% ke merah** (`#DC2626` / `#EF4444`) pada `AppColors.accentGradient` dan `AppColors.accentRingColors` selaras dengan `icons/haikaldev.png`.
  - Menerapkan skala jarak `Fib` (`2..144`), rasio emas `Phi` (`61.8% / 38.2%`), ergonomi `ThumbRule` (`minTarget: 48`, `comfortable: 55`), dan tipografi `Outfit` + `Inter` + `JetBrains Mono` (`tabularFigures`).
  - Menambahkan komponen permukaan & form baru `ClayTextField` dan `ClaySheetFrame` di `lib/ui/core/morph_surfaces.dart`.
- **Sistem Auto-Update In-App ala Ruang Cerita (`UpdatePromptHost`)**:
  - Menambahkan `UpdatePromptHost` (`lib/ui/features/update/update_prompt.dart`) dengan dialog modal catatan rilis (`releaseNotes`), progres unduhan, tombol **Latar Belakang** (*floating background pill* `_BackgroundPill`), **Jeda / Lanjutkan** (`pauseDownload()` / `resumeDownload()` via HTTP `Range` partial append pada `.part`), serta pemasangan APK 1-tap.
  - Menambahkan kartu **Pembaruan E-Haikal's!** di `ToolsView` yang terhubung ke `AppUpdateService.checkManually()`.
  - Menambahkan `apkReleaseNotes` pada `RemoteAppConfig` (`lib/data/models/remote_config_model.dart`).

### Changed
- **Default Tema Terang**: Mengubah fallback `appThemeDark` di `RemoteAppConfig` dan `DashboardRepository` menjadi `false`.
- **Ergonomi Zona Ibu Jari (*Thumb Theory*) & Desain Ulang Halaman**:
  - Memperbarui `SplashLoadingView`, `AuroraMeshBackground`, `MainShell`, `HomeView`, `FinanceView`, `WhiteboardView`, `StatsView`, `ToolsView`, dan `AestheticCalculator`.
  - Memindahkan switcher tab & aksi utama (`Tabungan | Hutang`, toolbar papan catatan, serta `Ponsel & Spotify | Web haikaldev.my.id`) ke zona jangkauan ibu jari bawah dan mengganti input dialog menjadi `ClaySheetFrame` + `ClayTextField`.
  - Memperbarui `BrandIcon.tiktok` agar kontras di mode terang maupun gelap.
- **Versi**: Memperbarui `pubspec.yaml` dari `1.0.0+3` menjadi `1.0.0+4`.

## [1.0.0+3] - 2026-12-08

### Added
- **Auto Check & Background APK Update**:
  - Menambahkan `AppUpdateService` (`lib/data/services/app_update_service.dart`) untuk mengecek `apkLatest` dari `/api/ehaikal/config`, mengunduh APK di latar belakang ke direktori *cache* (`path_provider`), dan memverifikasi checksum SHA-256.
  - Menambahkan banner update melayang di `MainShell` (`lib/ui/features/shell/main_shell.dart`) yang menampilkan progres unduhan serta tombol **Pasang** 1-tap.
  - Menambahkan method channel `getAppVersionCode`, `canRequestPackageInstalls`, `openInstallUnknownAppsSettings`, dan `installApk` di `MainActivity.kt` dan `AndroidDeviceService`.
  - Menambahkan izin `REQUEST_INSTALL_PACKAGES` serta konfigurasi `FileProvider` (`AndroidManifest.xml` dan `res/xml/file_paths.xml`).
  - Memperluas `RemoteAppConfig` (`lib/data/models/remote_config_model.dart`) dengan `apkSizeBytes`, `apkSha256`, dan `apkDownloadUrl`.
- **Dokumentasi**: Menambahkan `README.md` dan `CHANGELOG.md`.

### Changed
- Memperbarui versi aplikasi di `pubspec.yaml` dari `1.0.0+2` menjadi `1.0.0+3` dan menambahkan `path_provider: ^2.1.5`.
- Memicu `AppUpdateService.checkAndDownloadIfNeeded(remoteCfg)` secara otomatis setelah proses `_bootstrap()` di `lib/main.dart`.

## [1.0.0+2] - Sebelumnya

### Added & Changed
- Redesign UI modern & clean untuk `SplashLoadingView`, `HomeView`, `FinanceView`, `WhiteboardView`, `StatsView`, dan `ToolsView` dengan `AuroraMeshBackground` dan `LiquidGlassDockSurface`.
- Perbaikan posisi logo agar terpusat pada `SplashLoadingView`.
- Menghapus seluruh *field* konfigurasi dari dalam aplikasi; pengaturan dipindahkan sepenuhnya ke dashboard web `https://be.haikaldev.my.id/dash`.
- Publikasi APK release `arm64` ke backend `Portofolio-2.0` (`E-Haikals-latest.apk`).
