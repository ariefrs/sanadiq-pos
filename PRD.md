# Product Requirements Document (PRD): **Sanadiq POS**

- **Product Name:** Sanadiq POS
- **Android Application ID:** `org.pexita.sanadiq.pos`
- **Program / Ecosystem:** UMKM Kuliner Binaan **Pexita**
- **Tech Stack:** Flutter (Mobile/Tablet POS & PWA) · CodeIgniter 4 REST API · MySQL/MariaDB (Hostinger)
- **Visual Identity:** Primary Deep Navy (`#0B1749`), Accent Crimson Red (`#960807`), Canvas (`#F6F7FB`), Surface (`#FFFFFF`)

---

## 1. Executive Summary

**Sanadiq POS** adalah aplikasi Point of Service (POS) berbasis Cloud dan SaaS (_Software as a Service_) multi-merchant yang dikembangkan untuk pelaku usaha mikro hingga menengah (UMKM)—khususnya di sektor kuliner binaan **Pexita**—dengan model monetisasi berbasis token (_credit/token-based feature gating_).

Aplikasi ini mengusung pendekatan _mobile-first_ (Android/iOS/Tablet via Flutter) dan arsitektur **_offline-first_ dengan sinkronisasi berkala setiap 30 menit**. Seluruh transaksi kasir disimpan terlebih dahulu di penyimpanan lokal perangkat dan dikirimkan secara _batch_ ke server pusat (CodeIgniter 4 di Hostinger) secara otomatis maupun manual, sehingga operasional kedai/restoran tetap berjalan cepat dan tanpa hambatan meski koneksi internet tidak stabil.

---

## 2. Target Users & Roles

- **Super Admin (Admin Pusat Pexita):** Mengelola keseluruhan ekosistem SaaS, memantau daftar _merchant_ binaan, melakukan verifikasi/injeksi _top-up_ token global, mengatur master fitur & tarif token (`tbl_settings`), serta memantau audit log sistem.
- **Owner (Tenant Admin):** Pemilik usaha kuliner yang mendaftarkan _merchant_, mengelola paket/saldo token, mengaktifkan modul fitur tambahan (Manajemen Stok/Resep, Multi-Outlet, Laporan Laba Rugi), mengatur katalog menu, serta memantau performa penjualan tiap cabang.
- **Cashier (Staff Kasir):** Mengoperasikan layar POS harian, mencatat pesanan (_Dine-In / Takeaway_), menerima pembayaran tunai maupun QRIS mandiri _merchant_, mencetak struk Bluetooth/thermal, memicu sinkronisasi manual bila perlu, dan melakukan tutup shift (_closing_).

---

## 3. Core Features & Functional Requirements

### A. Sistem Autentikasi & Multi-Tenant Isolation

- **Registrasi & Login:** Pendaftaran akun _merchant_ menggunakan email dan kata sandi terenkripsi (`password_hash` / Bcrypt) dengan autentikasi sesi berbasis **Stateless JWT** dan identifikasi perangkat kasir (`OUT_2` & `DEV_2`).
- **Auto-Generated Merchant Code:** Sistem secara otomatis mengekstrak **Merchant Code (4 Karakter Konsonan Kapital, `[A-Z]{4}`)** dari nama _merchant_ saat registrasi (dengan _fallback_ vokal/angka urut bila terjadi duplikasi).
- **Strict Tenant Isolation:** Seluruh tabel operasional wajib menyertakan `merchant_id` (dan `merchant_code` pada dokumen referensi) untuk menjamin pemisahan data mutlak antar-_tenant_.

### B. Sistem Token & Feature Gating (Pay-Per-Use)

- **Manajemen Saldo Token:** Saldo kredit _merchant_ disimpan pada kolom `token_balance` di tabel `tbl_merchants`.
- **Top-Up Token (`tbl_topup_invoices`):** Permintaan penambahan token dicatat dengan format nomor referensi **`SNDQ-{MC}-TOP-{YYMMDD}-{RAND_4}`** (contoh: `SNDQ-KPKN-TOP-261203-8F2A`), yang dapat diverifikasi secara manual oleh Super Admin Pexita atau melalui kanal konfirmasi resmi platform.
- **Aktivasi Fitur Modular (ACID Transaction):** Saat Owner mengaktifkan modul berbayar berdasarkan tarif (`cost`) pada `tbl_settings`, backend CodeIgniter 4 mengeksekusi transaksi database atomik (`transBegin` / `FOR UPDATE`) untuk memotong `token_balance`, mengaktifkan status fitur di `tbl_merchants_settings`, dan mencatat riwayat mutasi di `tbl_logs`.

### C. Modul Transaksi Kasir (POS), Pembayaran & Offline Batch Sync

- **Penomoran Struk Unik Lintas Perangkat:** Setiap pesanan (`tbl_orders`) menggunakan format `order_no` standar **`{MC}-ORD-{YYMMDDHHMMSS}-{OUT_2}-{DEV_2}-{SEQ_4}`** agar tidak terjadi tabrakan nomor struk meski beberapa kasir beroperasi _offline_ secara bersamaan dalam satu outlet.
- **Metode Pembayaran Tanpa Payment Gateway Kasir:**
  - Aplikasi **tidak** terhubung ke _payment gateway_ pihak ketiga pada alur pembayaran kasir.
  - Kasir mendukung pencatatan pembayaran **Tunai (`CASH`)** (dengan kalkulator uang diterima & kembalian) serta **QRIS Mandiri Merchant (`QRIS_MERCHANT`)** (menampilkan gambar QRIS statis milik _merchant_ masing-masing dan mencatat konfirmasi pembayaran di struk).
- **Offline-First Local Storage (Drift SQLite):** Setiap transaksi yang selesai langsung disimpan ke database lokal perangkat dengan `sync_status = 0` dan pengenal unik `client_uuid` berformat **`{MC}-{OUT_2}-{UUID_V4}`**.
- **30-Minute Periodic Batch Sync Engine:**
  - _Background worker_ (`WorkManager`) mengirimkan maksimal `50–100` transaksi (`sync_status = 0`) secara _batch_ ke endpoint `POST /api/v1/sync/orders` setiap **30 menit** dengan tambahan _random jitter_ (`± 1–5 menit`) per perangkat untuk menjaga stabilitas _shared hosting_ Hostinger.
  - Endpoint bersifat **idempotent** berbasis `client_uuid` sehingga pengiriman ulang akibat gangguan jaringan tidak akan menggandakan data transaksi di server.
  - Tersedia tombol **Sync Sekarang** beserta indikator status antrean pada _AppBar_ aplikasi.

### D. Manajemen Menu, Inventori & Resep Kuliner (BOM)

- **Katalog Kategori & Produk:** Pengelolaan kategori (`tbl_categories`) dan menu/produk (`tbl_products`) dengan standar SKU **`{MC}-PRD-{CAT_3}-{SEQ_4}`** (contoh: `KPKN-PRD-COF-0015`).
- **Manajemen Bahan Baku & Resep (`tbl_product_recipes`):** Mendukung karakteristik bisnis kuliner UMKM melalui pemetaan komposisi bahan baku (`{MC}-INV-{CAT_3}-{SEQ_4}`) per porsi menu, sehingga stok bahan baku otomatis terpotong saat transaksi terjual (dan tersinkronisasi saat _batch sync_).
- **Kontrol Pergerakan Stok:** Pencatatan kartu stok / mutasi keluar-masuk (`tbl_stock_mutations`), penyesuaian _stock opname_ (`tbl_stock_opnames`), serta transfer stok antar cabang (`tbl_stock_transfers`).

---

## 4. Non-Functional Requirements & Guardrails

1. **Keandalan Offline & Integritas Data:** Aplikasi kasir harus tetap dapat melakukan _login_ sesi tersimpan, membuka katalog produk, dan menyelesaikan transaksi selama minimal 7 hari penuh tanpa koneksi internet.
2. **Efisiensi Resource Hosting:** Ukuran _payload_ sinkronisasi dan kueri backend CodeIgniter 4 harus dioptimalkan (_indexed columns_, _batch upsert_, tanpa proses latar belakang berat terus-menerus) agar berjalan stabil di lingkungan **Hostinger Premium Web Hosting**.
3. **Konsistensi Antarmuka (UX Kasir):** Seluruh komponen UI mengikuti token warna merek (`#0B1749` sebagai _Primary_ dan `#960807` khusus untuk tombol aksi utama seperti **Bayar / Checkout**) dengan target sentuh minimal `48x48 dp` untuk kecepatan operasi kasir kuliner.
