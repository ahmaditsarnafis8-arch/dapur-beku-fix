<div align="center">

<img src="assets/logo/app_logo.png" alt="Logo Dapur Beku" width="112" />

# Dapur Beku

**Asisten Pintar untuk Pelaku Usaha — Aplikasi Manajemen Bisnis & Bot WhatsApp AI**

[![Flutter](https://img.shields.io/badge/Flutter-3.x%20(Stable)-02569B?logo=flutter&logoColor=white)](https://flutter.dev)
[![Dart](https://img.shields.io/badge/Dart-%3E%3D3.4.0-0175C2?logo=dart&logoColor=white)](https://dart.dev)
[![Supabase](https://img.shields.io/badge/Supabase-PostgreSQL%20%7C%20Realtime%20%7C%20Auth-3ECF8E?logo=supabase&logoColor=white)](https://supabase.com)
[![Node.js](https://img.shields.io/badge/Bot%20WA-Node.js%20%2B%20Baileys%20%2B%20Gemini-339933?logo=node.js&logoColor=white)](./wa-bot)
[![Release](https://img.shields.io/github/v/release/ahmaditsarnafis8-arch/dapur-beku-fix?label=APK%20Release&color=0A84FF)](https://github.com/ahmaditsarnafis8-arch/dapur-beku-fix/releases/latest)
[![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)](./LICENSE)

[Unduh APK Android](https://github.com/ahmaditsarnafis8-arch/dapur-beku-fix/releases/latest) • [Fitur Utama](#-key-features) • [Cara Instalasi](#a-instalasi-apk-android-untuk-pengguna--dewan-juri) • [Demo Credentials](#-demo-credentials)

</div>

---

## Ringkasan Tautan Evaluasi & Pengumpulan

| Butir | Keterangan |
| :--- | :--- |
| **Tautan Repositori Kode** | https://github.com/ahmaditsarnafis8-arch/dapur-beku-fix *(public repository)* |
| **Tautan Aplikasi Berjalan (APK Release)** | https://github.com/ahmaditsarnafis8-arch/dapur-beku-fix/releases/latest |
| **Platform** | Android (`.apk`) + pendamping Bot WhatsApp (`wa-bot/`) |
| **Versi Aplikasi** | `1.0.3` (`com.dapurbeku.dapur_beku`) |

---

## Tentang Proyek

**Dapur Beku** adalah aplikasi manajemen bisnis cerdas berbasis **Flutter** dan **Supabase Realtime** yang dirancang untuk membantu berbagai jenis pelaku **UMKM** mengelola operasional usaha secara praktis, efisien, dan terintegrasi. Aplikasi ini mendukung pengelolaan bisnis yang memanfaatkan **WhatsApp** sebagai sarana komunikasi dan penerimaan pesanan pelanggan, mulai dari pemantauan stok secara real-time, rekap pesanan otomatis, verifikasi bukti pembayaran berbasis *Human-in-the-Loop (HITL)*, penjadwalan pengiriman, hingga perencanaan pengisian ulang stok (*restock*).

Aplikasi ini bekerja berdampingan dengan layanan **Bot WhatsApp AI** (di folder [`wa-bot/`](./wa-bot)) yang melayani pertanyaan pelanggan, mengunci stok saat order dikonfirmasi, mengirim struk invoice PNG dan QRIS dinamis, serta memanfaatkan **Gemini Vision** untuk membaca nominal pada bukti transfer.

---

## ✨ Key Features

### Aplikasi Penjual (Android / Flutter)
- **Autentikasi & Multi-Tenant Penjual:** Registrasi, login, lupa password, ubah password, dan hapus akun permanen (`delete_seller_account`) berbasis **Supabase Auth** dengan isolasi data per toko (`seller_id` + Row Level Security).
- **Beranda (*Dashboard*):** Ringkasan pendapatan, order masuk, pesanan perlu dikemas, antrean konfirmasi bukti transfer (HITL), stok perlu perhatian, jadwal kirim hari ini, dan saran isi ulang.
- **Manajemen Stok Atomik:** Pencarian, filter status (`Habis`, `Menipis`, `Aman`), tombol cepat `+`/`−` yang di-*batch* secara atomik (`adjust_product_stock`), tambah menu baru, edit nama/harga/stok secara atomik (`update_product`), kosongkan stok, dan hapus menu.
- **Rekap Pesanan & Verifikasi Pembayaran (HITL):** Filter status (`Dikemas`, `Siap Kirim`, `Selesai`), label progres pengiriman yang jelas (`Pesanan baru masuk`, `Sedang dikemas`, `Akan dikirim`, `Sedang dikirim`), pratinjau foto bukti transfer, tombol **Approve** (memotong stok & mengubah status ke `Lunas` secara atomik via RPC `approve_order_payment`), tombol **Tolak Pesanan** (`reject_order` / `reject_order_payment`) dengan pengembalian stok otomatis, dukungan pembayaran *Cash* / *Transfer*, dan pembaruan status pengiriman.
- **Jadwal Kirim & Saran Restock AI:** Pemantauan jadwal pengiriman harian (termasuk deteksi bentrok jadwal dan tampilan waktu lokal WIB) serta penerapan saran restock AI (`apply_restock_alert`).
- **Pengaturan & Laporan:** Tautkan nomor WhatsApp toko menggunakan **Pairing Code 8 digit** real-time langsung dari aplikasi, atur gaya bahasa (*persona*) & mode respon AI, kelola rekening bank & QRIS statis, lihat **riwayat penjualan bulanan**, dan ekspor laporan ke **Excel (`.xlsx`)**.
- **Notifikasi Real-time & Tema Modern:** Pusat notifikasi real-time (`seller_notifications` + `flutter_local_notifications`) dengan sinkronisasi pesanan masuk tanpa duplikasi, antarmuka *liquid glass*, dukungan Mode Terang & Mode Gelap, serta tombol *Assistive AI* yang dapat digeser (*draggable*).

### Bot WhatsApp AI (Pendamping — [`wa-bot/`](./wa-bot))
- **Multi-Session Pairing Code:** Mendukung penautan perangkat WhatsApp tanpa scan QR (pairing code 8 digit yang disinkronkan melalui Supabase Realtime).
- **CS Otomatis & Penguncian Stok:** Menjawab pertanyaan menu/stok, memproses pesanan teks maupun *voice note*, membuat order, mengunci `booked_stock`, serta otomatis membatalkan pesanan kedaluwarsa.
- **Struk Invoice PNG & QRIS Dinamis:** Membuat gambar struk resmi dengan `@resvg/resvg-js` serta QRIS dinamis berdasarkan nominal tagihan.
- **Verifikasi Bukti Transfer AI Vision:** Mengunggah bukti transfer ke Supabase Storage (`transfer-proofs`) dan membaca nominal otomatis menggunakan **Gemini** untuk ditinjau penjual (HITL).
- **Cek Mutasi GoPay Merchant (Opsional):** Mendukung pengecekan mutasi otomatis untuk mencocokkan pembayaran nominal pas.

---

## 🛠 Tech Stack

| Lapisan | Teknologi & Pustaka Utama |
| :--- | :--- |
| **Mobile App** | Flutter (channel `stable`), Dart `>=3.4.0 <4.0.0`, Material 3 |
| **State & UI** | `ChangeNotifier`, `ListenableBuilder`, `google_fonts`, Custom Liquid Glass UI |
| **Integrasi Backend** | `supabase_flutter ^2.8.4` (Auth, PostgREST, Realtime, Storage, RPC) |
| **Notifikasi & Utilitas** | `flutter_local_notifications ^18.0.1`, `shared_preferences ^2.3.3`, `intl ^0.20.2`, `package_info_plus ^8.0.0` |
| **Ekspor Laporan** | `excel ^4.0.6`, `archive ^3.6.1`, `path_provider ^2.1.5`, `share_plus ^12.0.2` |
| **Backend & Database** | Supabase (PostgreSQL, Row Level Security, PL/pgSQL Triggers & RPC Functions, Storage) |
| **Bot WhatsApp (`wa-bot/`)** | Node.js, `@whiskeysockets/baileys ^6.7.16`, `@google/genai ^0.14.0`, `@supabase/supabase-js ^2.49.1`, `@resvg/resvg-js ^2.6.2`, `dotenv`, `pino` |
| **CI/CD & Distribusi** | GitHub Actions (`flutter analyze`, `flutter test`, `flutter build apk --release`) & GitHub Releases |

---

## 📋 System Prerequisites

### 1. Untuk Pengguna / Dewan Juri (Instalasi APK)
- Perangkat **Android** (minimal Android 7.0 / API 24 ke atas, arsitektur `arm64-v8a` / `armeabi-v7a` / `x86_64`).
- Ruang penyimpanan kosong minimal **~100 MB**.
- Koneksi internet aktif (aplikasi terhubung ke Supabase secara real-time).

### 2. Untuk Developer (Build dari Source Code)
- **Flutter SDK** channel `stable` (disarankan 3.24+ / kompatibel Dart `>=3.4.0 <4.0.0`).
- **Java JDK 17** (Temurin / OpenJDK 17).
- **Android SDK** & Android Studio (atau Command-Line Tools).
- **Proyek Supabase** (PostgreSQL, Auth, Realtime, Storage).
- *(Opsional — hanya untuk menjalankan Bot WA)* **Node.js 18+** & `npm`, serta API key **Google Gemini**.

---

## 🔐 Environment Variables

Berkas konfigurasi sensitif (`env.json` dan `wa-bot/.env`) **tidak disimpan di repositori** dan sudah diabaikan melalui `.gitignore`. Gunakan file template yang tersedia.

### Aplikasi Flutter (`env.json`)
Salin `env.json.example` menjadi `env.json` di root proyek:

| Variabel | Wajib | Deskripsi |
| :--- | :---: | :--- |
| `SUPABASE_URL` | Ya | URL proyek Supabase (contoh: `https://<project-ref>.supabase.co`). |
| `SUPABASE_ANON_KEY` | Ya | *Anon / publishable key* proyek Supabase. |

*(Saat build via GitHub Actions, nilai ini diambil dari GitHub Repository Secrets dengan nama yang sama.)*

### Bot WhatsApp (`wa-bot/.env` — Opsional)
Salin `wa-bot/.env.example` menjadi `wa-bot/.env`:

| Variabel | Wajib | Deskripsi |
| :--- | :---: | :--- |
| `GEMINI_API_KEY` | Ya | API key Google Gemini untuk respon AI & pembacaan bukti transfer (Vision). |
| `WA_PHONE_NUMBER` | Tidak | Nomor WA default format `628xxxxxxxxxx` (tanpa `+`/spasi); dapat juga diisi langsung dari menu *Settings* di aplikasi. |
| `SUPABASE_URL` | Ya | URL proyek Supabase yang sama dengan aplikasi Flutter. |
| `SUPABASE_KEY` | Ya | Key Supabase untuk koneksi database, storage, dan realtime bot. |
| `ORDER_EXPIRE_MINUTES` | Tidak | Batas waktu pembatalan otomatis pesanan belum dibayar (default: `120` menit). |
| `FCM_SERVER_KEY` | Tidak | Server key opsional untuk pengiriman push notification FCM legacy. |

---

## 🚀 Getting Started

### A. Instalasi APK Android (Untuk Pengguna & Dewan Juri)

Berkas APK resmi dirilis melalui **GitHub Releases** dan **dapat diunduh langsung tanpa login GitHub**:

1. Buka halaman rilis terbaru:
   👉 **https://github.com/ahmaditsarnafis8-arch/dapur-beku-fix/releases/latest**
2. Pada bagian **Assets**, unduh berkas `.apk` terbaru (misalnya `dapur-beku-v1.0.3.apk`).
3. Di ponsel Android Anda, buka berkas `.apk` yang sudah diunduh.
4. Jika muncul peringatan **"Untuk keamanan, ponsel Anda tidak diizinkan menginstal aplikasi yang tidak dikenal"**, ketuk **Pengaturan (Settings)** → aktifkan **Izinkan dari sumber ini (Allow from this source)** untuk browser/file manager yang dipakai.
5. Ketuk **Instal (Install)**. *(Jika Google Play Protect menampilkan peringatan pengembang tidak dikenal karena APK lomba ditandatangani dengan debug keystore, pilih **Tetap instal / Install anyway**.)*
6. Setelah selesai, ketuk **Buka (Open)** dan masuk menggunakan akun pada bagian [Demo Credentials](#-demo-credentials) (atau buat akun baru melalui tab **Daftar**).

> **Izin Aplikasi:** Aplikasi meminta izin `INTERNET` (sinkronisasi Supabase) dan `POST_NOTIFICATIONS` (notifikasi pesanan & pembayaran di Android 13+).

### B. Menjalankan dari Source Code (Flutter)

1. **Clone repositori:**
   ```bash
   git clone https://github.com/ahmaditsarnafis8-arch/dapur-beku-fix.git
   cd dapur-beku-fix
   ```
2. **Siapkan konfigurasi Supabase:**
   ```bash
   cp env.json.example env.json
   ```
   Isi `SUPABASE_URL` dan `SUPABASE_ANON_KEY` di `env.json`.
3. **Jalankan migrasi database Supabase:**
   Jalankan skrip SQL di folder [`supabase/migrations/`](./supabase/migrations) secara berurutan melalui **Supabase SQL Editor**:
   - `002_seller_app_support.sql`
   - `003_multi_tenant.sql`
   - `004_ai_persona.sql`
   - `005_qris_gopay.sql`
   - `006_shopeepay_merchant.sql`
   - `007_payment_methods.sql` *(menggantikan versi ringkas `007_payment_method.sql`)*
   - `008_notifications.sql`
   - `009_update_product.sql`
   - `010_delete_account.sql`
   - `011_reject_order.sql`

   Pastikan bucket Storage bernama `transfer-proofs` sudah dibuat (publik baca untuk pratinjau bukti transfer).
4. **Instal dependensi Flutter:**
   ```bash
   flutter pub get
   ```
5. **Jalankan aplikasi:**
   ```bash
   flutter run --dart-define-from-file=env.json
   ```
6. **Build APK Release secara manual:**
   ```bash
   flutter build apk --release --dart-define-from-file=env.json
   ```
   Berkas APK hasil build tersedia di `build/app/outputs/flutter-apk/app-release.apk`.
7. **Verifikasi kode & pengujian:**
   ```bash
   flutter analyze --no-fatal-infos lib test
   flutter test
   ```

### C. Menjalankan Bot WhatsApp AI (`wa-bot/` — Opsional)

```bash
cd wa-bot
npm ci
cp .env.example .env
# Isi GEMINI_API_KEY, SUPABASE_URL, dan SUPABASE_KEY di .env
npm start
```

Kontrak integrasi antara bot WhatsApp dan trigger pembayaran/notifikasi database didokumentasikan di [`docs/bot-contract-payment-and-notifications.md`](./docs/bot-contract-payment-and-notifications.md).

---

## 📱 Usage Example

Berikut alur uji mandiri (*smoke test*) yang dapat langsung dicoba setelah menginstal APK:

1. **Login / Registrasi Toko:**
   Buka aplikasi Dapur Beku → masuk dengan akun demo pada bagian [Demo Credentials](#-demo-credentials), atau ketuk tab **Daftar** untuk membuat toko baru (masukkan *Nama Toko*, *Email*, dan *Password*).
2. **Pantau Ringkasan di Tab *Beranda*:**
   Lihat ringkasan pendapatan, pesanan masuk, status konfirmasi bukti transfer (HITL), stok menipis/habis, jadwal kirim hari ini, dan saran restock.
3. **Kelola Menu & Stok di Tab *Stok*:**
   Ketuk tombol **+** untuk menambah menu baru (nama, harga, satuan, stok awal, batas minimum). Gunakan tombol cepat `+` / `−` untuk mengubah stok secara atomik, atau ketuk kartu produk untuk mengedit, mengosongkan, atau menghapus menu.
4. **Konfirmasi atau Tolak Pesanan di Tab *Order*:**
   Filter pesanan (`Dikemas`, `Siap Kirim`, `Selesai`). Untuk pesanan transfer, ketuk untuk melihat pratinjau bukti bayar lalu tekan **Setujui / Approve** agar stok terpotong otomatis dan status berubah menjadi `Lunas`, atau **Tolak** untuk membatalkan pesanan dan mengembalikan stok secara otomatis. Perbarui status pemenuhan hingga `Selesai`.
5. **Atur Pengiriman & Restock di Tab *Jadwal*:**
   Cek daftar jadwal antar harian (dalam waktu lokal WIB) dan terapkan rekomendasi isi ulang (*restock*) AI langsung ke stok produk.
6. **Konfigurasi Bot WA, Tema, & Ekspor Laporan di Tab *Settings*:**
   - Ubah **Mode Tampilan** (Terang / Gelap / Sistem).
   - Atur **Rekening Pembayaran / Metode Cash & Transfer**, **QRIS Statis**, dan **Persona Bahasa Bot AI**.
   - Untuk menghubungkan WhatsApp (jika server `wa-bot` aktif), masukkan nomor `628xxxxxxxxxx` untuk mendapatkan **Pairing Code 8 digit**.
   - Buka **Riwayat Penjualan** untuk melihat rekap bulanan dan mengekspor laporan ke **Excel (`.xlsx`)**.
7. **Asisten Mengambang (*Assistive AI*):**
   Ketuk tombol mengambang Dapur Beku AI untuk melihat ringkasan cepat hal-hal yang memerlukan tindakan (konfirmasi transfer, stok kritis, dan jadwal kirim).

---

## 🔑 Demo Credentials

Untuk mempermudah proses *smoke test* oleh dewan juri tanpa perlu membuat akun baru, gunakan akun demo berikut:

| Peran | Nama Toko | Email | Password |
| :--- | :--- | :--- | :--- |
| Penjual (Demo) | `Dapur Beku Demo` | `akugklaku@gmail.com` | `tsar160408` |

> **Untuk Dewan Juri:** Aplikasi juga mendukung pendaftaran mandiri melalui tab **Daftar** di halaman login (setiap akun baru otomatis memiliki ruang data toko terisolasi sendiri).

---

## 📁 Struktur Proyek

```text
dapur-beku-fix/
├── .github/workflows/
│   └── build-apk.yml          # CI/CD: analyze, test, build APK, & publish GitHub Release
├── android/                   # Konfigurasi proyek Android (com.dapurbeku.dapur_beku)
├── assets/logo/               # Logo aplikasi & ikon Frost AI
├── docs/                      # Dokumentasi kontrak integrasi bot & pembayaran
├── lib/
│   ├── core/                  # Konfigurasi env/app info, tema, layanan & utilitas
│   ├── data/                  # Model data, repository Supabase, & layanan notifikasi lokal
│   ├── presentation/          # AppShell, layar (Beranda, Stok, Order, Jadwal, Settings, Login), & widget
│   └── state/                 # AppController, NotificationController, & ThemeController
├── supabase/migrations/       # Skrip migrasi SQL berurutan (002–011)
├── test/                      # Unit test & widget test Flutter
├── wa-bot/                    # Layanan Bot WhatsApp AI (Node.js + Baileys + Gemini)
├── env.json.example           # Template konfigurasi environment Flutter
├── LICENSE                    # Lisensi MIT
└── pubspec.yaml               # Dependensi & metadata paket Flutter
```

---

## 📜 License & Acknowledgments

### Lisensi
Proyek ini dilisensikan di bawah **MIT License** — lihat berkas [`LICENSE`](./LICENSE) untuk rincian lengkap.

### Tim Pengembang
- **Ahmad Itsar Nafis Aly** ([@ahmaditsarnafis8-arch](https://github.com/ahmaditsarnafis8-arch))
- **Dimas Rafif Athallah** ([@unknownn1412](https://github.com/unknownn1412))

### Apresiasi & Pustaka Open-Source
Terima kasih kepada seluruh pengembang dan komunitas di balik teknologi yang mendukung Dapur Beku:
- [Flutter](https://flutter.dev) & [Dart](https://dart.dev)
- [Supabase](https://supabase.com) (PostgreSQL, Realtime, Auth, Storage)
- [Baileys (`@whiskeysockets/baileys`)](https://github.com/WhiskeySockets/Baileys)
- [Google Gemini API (`@google/genai`)](https://ai.google.dev)
- [`@resvg/resvg-js`](https://github.com/yisibl/resvg-js) untuk render struk invoice PNG
- [Google Fonts](https://fonts.google.com), [`flutter_local_notifications`](https://pub.dev/packages/flutter_local_notifications), [`excel`](https://pub.dev/packages/excel), [`share_plus`](https://pub.dev/packages/share_plus), dan seluruh pustaka open-source lainnya di [`pubspec.yaml`](./pubspec.yaml) & [`wa-bot/package.json`](./wa-bot/package.json).
