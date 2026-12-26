# Security Policy

## Secret & Build Hygiene

Repository ini **tidak menyimpan** kredensial produksi, API key, keystore rilis, maupun file biner APK:

- `APP_SYNC_KEY` disuntikkan hanya saat build rilis melalui `--dart-define=APP_SYNC_KEY=<KEY>`.
- `VAULT_MASTER_KEY`, API key Gemini, dan file `.env` hanya berada di server backend produksi dan diabaikan oleh `.gitignore`.
- File keystore (`*.jks`, `*.keystore`, `key.properties`), database lokal (`*.db`, `*.sqlite*`), dan artefak build (`build/`, `rust/target/`, `*.apk`) selalu dikecualikan dari version control.

## Reporting a Vulnerability

Jika Anda menemukan celah keamanan atau kebocoran kredensial, silakan hubungi pengelola melalui email pribadi di `me@haikaldev.my.id` atau laporkan secara privat sebelum mempublikasikannya secara terbuka.
