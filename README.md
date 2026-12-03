# org.pexita.sanadiq.pos

**Sanadiq POS**, adalah aplikasi Point of Service (POS) berbasis Cloud dan SaaS (Software as a Service) multi-merchant untuk UMKM kuliner binaan **Pexita** menggunakan model monetisasi berbasis token (_credit/token-based feature gating_). Aplikasi ini dirancang dengan pendekatan _mobile-first_ (Android/iOS via Flutter) dan _offline-first capability_ dengan sinkronisasi berkala setiap 30 menit, memungkinkan operasional kasir tetap berjalan lancar meski tanpa koneksi internet.

---

## Panduan Multi-Agent (Hermes Agent Parallel Workflow)

Agar beberapa _agent_ (Backend Agent, Mobile Agent, Admin/QA Agent) dapat bekerja secara simultan tanpa konflik kode maupun _merge conflict_, patuhi batasan ruang kerja dan kontrak API berikut:

1. **Isolasi Direktori Kerja (_Workspace Ownership_):**
   - **Backend Agent:** Hanya memodifikasi file di dalam `application/backend/` dan migrasi di `sql/`.
   - **Mobile Agent:** Hanya memodifikasi file di dalam `application/mobile/`.
   - **Admin/Web Agent:** Hanya memodifikasi file di dalam `application/admin/`.
   - **Shared Contract:** Perubahan struktur endpoint, _request/response payload_, atau skema tabel wajib didokumentasikan terlebih dahulu di `docs/api-contract.yaml` (OpenAPI 3.0) sebelum masing-masing _agent_ menulis kode implementasi.
2. **Aturan Kunci & Lingkungan:**
   - **Application ID (Android):** `org.pexita.sanadiq.pos` (permanen, jangan diubah).
   - **Color Palette:** Primary Deep Navy (`#0B1749`), Accent Crimson Red (`#960807`), Canvas (`#F6F7FB`), Surface (`#FFFFFF`).
   - **Payment Policy:** Aplikasi tidak menggunakan integrasi _payment gateway_ pihak ketiga di sisi transaksi kasir; _merchant_ menggunakan QRIS statis/dinamis mandiri yang dicatat sebagai metode pembayaran pada POS.
   - **Lingkungan Pengembangan:** Dikerjakan di WSL (Ubuntu), dikelola via GitHub, dan di-_deploy_ ke Hostinger Premium Web Hosting menggunakan SSH Keys.

---

## Arsitektur Infra

Berikut adalah rincian arsitektur infrastruktur Frontend (**Flutter**) dan Backend (**CodeIgniter 4 + MySQL**) yang dioptimalkan untuk berjalan di **Hostinger Premium Web Hosting** serta mendukung operasi kasir _offline-first_:

### 1. Frontend Architecture: Flutter (Android, iOS, PWA)

Struktur Flutter dirancang modular dan _offline-first_ agar kasir tetap beroperasi penuh saat koneksi internet terputus:

- **State Management:**
  - **Riverpod** (atau Bloc) untuk mengelola _state_ kompleks (keranjang belanja, antrean sinkronisasi, status koneksi, dan _token balance_).
- **Local Storage & Offline Mode:**
  - **Drift (SQLite Wrapper):** Menyimpan _cache_ katalog produk, kategori, pengaturan _merchant_, dan antrean transaksi lokal (`tbl_orders` dengan `sync_status = 0`).
  - **Flutter Secure Storage:** Menyimpan kredensial JWT/API token dan _signed license token_ fitur aktif secara terenkripsi.
- **Network & Sync Engine (30-Minute Batch Sync + Jitter):**
  - **Dio + Interceptors:** Menangani injeksi header otorisasi (`Authorization: Bearer <token>`), _automatic token refresh_, dan _retry mechanism_.
  - **Connectivity Plus + WorkManager:** Menjalankan sinkronisasi latar belakang secara berkala setiap **30 menit** (ditambah _random jitter_ `± 1–5 menit` per perangkat untuk mencegah lonjakan trafik bersamaan ke _shared hosting_), serta mendukung tombol _Manual Sync_.
- **Responsive & Adaptive UI:**
  - Menggunakan palet merek **Deep Navy (`#0B1749`)** sebagai struktur utama dan **Crimson Red (`#960807`)** untuk tombol aksi (_Checkout / Bayar_), dengan _Adaptive Layout_ untuk tablet kasir (_Landscape_) maupun ponsel (_Portrait_).

### 2. Backend Architecture: CodeIgniter 4 + MySQL (Hostinger cPanel/hPanel)

Backend dibangun menggunakan **CodeIgniter 4 (PHP 8.1+)** agar ringan, cepat, kompatibel penuh dengan _shared hosting_ Hostinger, dan mudah di-_deploy_ via Git SSH:

- **Core Stack & Framework:**
  - **CodeIgniter 4 (RESTful API Mode):** Menggunakan `ResourceController`, _API Filters_ untuk autentikasi & _CORS_, serta validasi input bawaan CI4.
  - **Composer Autoloading:** Dikonfigurasi dengan `--no-dev --optimize-autoloader` agar hemat memori di lingkungan _shared hosting_.
- **Database & Query Builder:**
  - **MySQL / MariaDB** (menggunakan skema DDL terpusat).
  - **CI4 Database Transactions (`$db->transStart()` / `$db->transComplete()`):** Menjamin operasi atomik saat pemotongan saldo `token_balance`, pencatatan audit log di `tbl_logs`, serta proses _upsert_ sinkronisasi _batch_ transaksi.
- **API Contract & Documentation:**
  - **OpenAPI 3.0 (`docs/api-contract.yaml`):** Menjadi kontrak tunggal (_single source of truth_) antara Backend Agent (CI4) dan Frontend Agent (Flutter).
- **Security & Hosting Hardening:**
  - **JWT (`firebase/php-jwt`) / Personal Access Token:** Autentikasi _stateless_ untuk perangkat kasir.
  - **Idempotency via `client_uuid`:** Setiap transaksi yang dibuat di Flutter memiliki UUID v4 unik sehingga pengiriman ulang (_retry_) saat _batch sync_ tidak menimbulkan duplikasi data di MySQL.
  - **Proteksi Struktur Folder Hostinger:** Folder `public/` CI4 dipetakan ke `public_html/`, sementara `app/`, `system/`, `writable/`, dan file `.env` ditempatkan di luar `public_html/` (atau diproteksi ketat melalui `.htaccess`).

### 3. Gambaran Alur Komunikasi (Data Flow Sanadiq POS)

1. **Autentikasi & Sesi:** Kasir/Owner _login_ via Flutter → Backend CI4 memvalidasi kredensial → Mengembalikan token sesi, profil _merchant/outlet_, dan daftar fitur aktif.
2. **Validasi Fitur (_Token Check_):** Saat Owner mengaktifkan modul tambahan (misal: Manajemen Stok/Multi-Outlet), backend CI4 mengecek `token_balance` pada `tbl_users` terhadap `tbl_settings.cost`. Jika mencukupi, CI4 menjalankan transaksi atomik (potong token + catat `tbl_logs` + aktifkan `tbl_user_settings`).
3. **Transaksi Kasir (_Offline-First_ & _Batch Sync_ 30 Menit):**
   - **Saat Transaksi:** Kasir melakukan _checkout_ (Tunai atau QRIS mandiri _merchant_) → Flutter langsung menyimpan transaksi ke SQLite lokal (Drift) dengan `client_uuid` dan `sync_status = 0` tanpa menunggu respons internet.
   - **Saat Sinkronisasi Berkala (Tiap 30 Menit + Jitter):** _Background worker_ mengumpulkan maksimal 50–100 transaksi dengan `sync_status = 0` → Mengirim _payload_ JSON ke `POST /api/v1/sync/orders` pada backend CI4 → CI4 memvalidasi `client_uuid` secara _idempotent_ (`INSERT ... ON DUPLICATE KEY UPDATE`), menyimpan ke MySQL, dan mengembalikan daftar UUID yang berhasil → Flutter memperbarui `sync_status = 1`.

---

## Naming Convention

Standar penamaan ekosistem SaaS Sanadiq POS untuk menjamin keunikan antar-_tenant_, kemudahan audit, serta konsistensi di mode _offline-first_:

### 1. Aturan Pembentukan Kode Merchant (`tbl_merchants.code`)

Kode _merchant_ terdiri dari 4 karakter huruf kapital (`[A-Z]{4}`) yang diekstrak otomatis dari `tbl_merchants.name` saat registrasi:

- **Langkah 1 (Normalisasi):** Hapus karakter spesial, angka, spasi, serta kata awalan badan usaha umum (`PT`, `CV`, `UD`, `TBK`, `TOKO`, `WARUNG`, `KEDAI`, `CAFE`, `RESTORAN`). Ubah sisa teks menjadi huruf kapital.
- **Langkah 2 (Ekstraksi Konsonan):** Ambil huruf konsonan (`B, C, D, F, G, H, J, K, L, M, N, P, Q, R, S, T, V, W, X, Y, Z`) secara berurutan dari kata pertama hingga terkumpul 4 karakter.
- **Langkah 3 (Fallback jika Konsonan < 4):** Lengkapi sisa karakter menggunakan huruf vokal pertama yang muncul pada nama tersebut, atau tambahkan karakter `X` di akhir jika panjang nama keseluruhan di bawah 4 huruf.
- **Langkah 4 (Collision Handling):** Jika kode 4 huruf sudah terdaftar di database, ubah karakter ke-4 menjadi angka urut (`KPK1`, `KPK2`, dst.).

| Nama Merchant (`tbl_merchants.name`) | Setelah Normalisasi | Ekstraksi Konsonan  | `merchant_code` |
| :----------------------------------- | :------------------ | :------------------ | :-------------- |
| Kopi Kenangan                        | KOPI KENANGAN       | K, P, K, N          | `KPKN`          |
| PT Berkah Abadi Jaya                 | BERKAH ABADI JAYA   | B, R, K, H          | `BRKH`          |
| Warung Soto Betawi                   | SOTO BETAWI         | S, T, B, T          | `STBT`          |
| Bakmi GM                             | BAKMI GM            | B, K, M, G          | `BKMG`          |
| Ayam Geprek                          | AYAM GEPREK         | Y, M, G, P          | `YMGP`          |
| Mie Ibu _(Fallback)_                 | MIE IBU             | M, B + vokal (I, E) | `MBIE`          |

### 2. Standar Penomoran Dokumen & Transaksi Berbasis `merchant_code`

Seluruh nomor referensi dokumen menyertakan `{MERCHANT_CODE}` sebagai _prefix_ utama (contoh: `INV-{MERCHANT_CODE}-{YYYYMMDD}-{SEQ}`) untuk menjamin keunikan global (_globally unique_) lintas _tenant_ sekaligus memudahkan pelacakan log sinkronisasi _offline_.

---

## Struktur Repository

```text
application/
  backend/   PHP 8.1+ · CodeIgniter 4 · MySQL/MariaDB           (REST API - Hostinger)
  mobile/    Flutter 3.47 · Riverpod · Drift (SQLite)          (APK Android/iOS - org.pexita.sanadiq.pos)
  admin/     Flutter Web · Riverpod                            (PWA Super Admin Pexita)
docs/        Kontrak OpenAPI 3.0 (api-contract.yaml) & spesifikasi teknis
sql/         Skema DDL, migrasi, dan seeder awal
design/      Rancangan UI/UX (Google Stitch exports, HTML & token warna)
deploy/      Skrip deployment SSH/Git hook Hostinger & aturan .htaccess
.agents/     PRD, panduan implementasi multi-agent, design system, aturan kode
```

---

## Alur Pengembangan & Deployment (WSL → GitHub → Hostinger)

1. **Pengembangan Lokal (WSL):** Seluruh pengembangan backend CI4 dan build Flutter dilakukan di lingkungan Linux (WSL). File `.env`, `writable/`, dan `build/` wajib tercantum di `.gitignore`.
2. **Integrasi GitHub:** Setiap _agent_ bekerja pada _branch_ fitur masing-masing (`feat/backend-*`, `feat/mobile-*`, `feat/admin-*`) sebelum digabungkan ke `main`.
3. **Deployment Otomatis ke Hostinger:** Repositori GitHub terhubung ke hPanel Hostinger menggunakan **SSH Keys**. Saat _push_ ke `main`, server Hostinger menarik pembaruan terbaru ke direktori aplikasi di luar `public_html` dan menjalankan `composer install --no-dev --optimize-autoloader`.

## Mulai Cepat

Panduan lengkap (setup, akun demo, daftar endpoint, alur billing,
build Android, dan deployment) ada di **[application/README.md](application/README.md)**.
