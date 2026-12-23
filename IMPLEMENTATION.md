# Implementation Guide: Sanadiq POS (`org.pexita.sanadiq.pos`)

Dokumen ini menjadi pedoman teknis utama bagi seluruh _agent_ (Backend Agent, Mobile Agent, Admin Agent) dalam membangun ekosistem **Sanadiq POS** untuk UMKM kuliner binaan **Pexita**.

---

## 1. Tech Stack & Architecture

- **Frontend (Kasir & Merchant):** Flutter (Android APK `org.pexita.sanadiq.pos`, iOS, PWA).
  - **State Management:** Riverpod (mengelola keranjang, antrean sinkronisasi, status koneksi, dan saldo token).
  - **Local Database:** Drift (SQLite Wrapper) untuk penyimpanan lokal _offline-first_ (`tbl_products`, `tbl_categories`, `tbl_orders`, `tbl_order_items`).
  - **Network & Background Sync:** Dio (dengan HTTP Interceptors untuk JWT & Auto-Refresh), `connectivity_plus`, serta `workmanager` untuk sinkronisasi otomatis setiap **30 menit** (+ _random jitter_ `1–5 menit`).
  - **UI Design Tokens:** Primary Deep Navy (`#0B1749`), Accent Crimson Red (`#960807`), Canvas (`#F6F7FB`), Surface (`#FFFFFF`).
- **Backend (REST API):** CodeIgniter 4 (PHP 8.1+) di Hostinger Premium Web Hosting.
  - **Database:** MySQL / MariaDB (menggunakan skema DDL tervalidasi).
  - **API Specification:** OpenAPI 3.0 (`docs/api-contract.yaml`) sebagai kontrak tunggal antara Backend dan Frontend.
  - **Authentication:** Stateless JWT (`firebase/php-jwt`) melalui _CodeIgniter Route Filters_.
  - **Deployment:** Pengembangan di WSL → GitHub Repository → Pull via SSH Keys ke direktori di luar `public_html` Hostinger.

---

## 2. Naming Convention Standards

Seluruh entitas transaksional dan dokumen wajib menggunakan **Merchant Code (4 Karakter Konsonan)** yang dihasilkan otomatis saat pendaftaran _merchant_:

- **Merchant Code (`tbl_merchants.code`):** 4 huruf kapital (Contoh: `KPKN` untuk Kopi Kenangan).
- **Order / Struk POS (`tbl_orders.order_no`):** `{MC}-ORD-{YYMMDDHHMMSS}-{OUT_2}-{DEV_2}-{SEQ_4}` (Contoh: `KPKN-ORD-261203101530-01-D1-0042`).
- **Offline UUID (`tbl_orders.client_uuid`):** `{MC}-{OUT_2}-{UUID_V4}` (Contoh: `KPKN-01-550e8400-e29b-41d4-a716-446655440000`).
- **Top-Up Token Invoice (`tbl_topup_invoices.order_id`):** `SNDQ-{MC}-TOP-{YYMMDD}-{RAND_4}` (Contoh: `SNDQ-KPKN-TOP-261203-8F2A`).
- **Product SKU (`tbl_products.sku`):** `{MC}-PRD-{CAT_3}-{SEQ_4}` (Contoh: `KPKN-PRD-COF-0015`).
- **Inventory SKU (`tbl_inventories.sku`):** `{MC}-INV-{CAT_3}-{SEQ_4}` (Contoh: `KPKN-INV-SAU-0008`).

---

## 3. Backend Implementation Guidelines (CodeIgniter 4)

### A. Atomic Token Deduction Pattern (CI4 Database Transaction)

Setiap pengurangan token (aktivasi modul fitur atau pemotongan kuota) **wajib** menggunakan _Database Transaction_ (`transBegin` / `transCommit` / `transRollback`) dan _conditional update_ di MySQL untuk mencegah _race condition_ atau saldo minus:

```php
<?php

namespace App\Services;

use Config\Database;
use RuntimeException;

class TokenBillingService
{
    public function deductToken(int \$merchantId, int userId, int cost, string description, string referenceId): bool
    {
        \(db = Database::connect();\)db->transBegin();

        try {
            // 1. Ambil saldo sebelum pemotongan (dengan row lock FOR UPDATE)
            user = db->query(
                'SELECT token_balance FROM tbl_users WHERE id = ? FOR UPDATE',
                [\$userId]
            )->getRowArray();

            if (!\$user || (int) \(user['token_balance'] <\)cost) {
                throw new RuntimeException('Saldo token tidak mencukupi.');
            }

            \$balanceBefore = (int) \(user['token_balance'];\)balanceAfter  = balanceBefore - cost;

            // 2. Kurangi saldo secara atomik
            \$db->query(
                'UPDATE tbl_users SET token_balance = ?, updated_at = NOW() WHERE id = ? AND token_balance >= ?',
                [\$balanceAfter, userId, cost]
            );

            if (\$db->affectedRows() === 0) {
                throw new RuntimeException('Gagal memotong saldo token (concurrent conflict).');
            }

            // 3. Catat Audit Log
            \$db->table('tbl_logs')->insert([
                'merchant_id'    => \$merchantId,
                'user_id'        => \$userId,
                'type'           => 'TOKEN_DEDUCTION',
                'description'    => \$description,
                'amount'         => -\$cost,
                'balance_before' => \$balanceBefore,
                'balance_after'  => \$balanceAfter,
                'reference_id'   => \$referenceId,
                'created_at'     => date('Y-m-d H:i:s'),
            ]);

            if (\$db->transStatus() === false) {
                throw new RuntimeException('Transaksi database gagal.');
            }

            \$db->transCommit();
            return true;
        } catch (\Throwable \(e) {\)db->transRollback();
            throw \$e;
        }
    }
}
```

### B. Idempotent Offline Batch Sync Endpoint (`POST /api/v1/sync/orders`)

Karena aplikasi kasir mengirim transaksi secara _batch_ setiap 30 menit (dan bisa mengulang pengiriman jika jaringan terputus di tengah proses), endpoint sinkronisasi wajib bersifat **idempotent** dan hemat memori (_shared hosting friendly_):

1. **Batasi Ukuran Batch:** Terima maksimal `50–100` transaksi per _request_ JSON agar tidak menyentuh batas `max_execution_time` dan RAM PHP di Hostinger.
2. **Idempotency Check (`client_uuid` & `order_no`):**
   - Sebelum memasukkan pesanan baru, periksa apakah `client_uuid` sudah ada di `tbl_orders`.
   - Jika sudah ada, **jangan** membuat duplikat; masukkan `client_uuid` tersebut ke array `synced_uuids` sebagai tanda sukses agar aplikasi Flutter tetap mengubah status lokalnya menjadi `sync_status = 1`.
   - Jika belum ada, simpan header (`tbl_orders`) beserta detail item (`tbl_order_items`) di dalam satu transaksi database.
3. **Format Respons Standar:**

```json
{
  "status": "success",
  "message": "Batch sync selesai diproses",
  "data": {
    "synced_uuids": [
      "KPKN-01-550e8400-e29b-41d4-a716-446655440000",
      "KPKN-01-7c9e6679-7425-40de-944b-e07fc1f90ae7"
    ],
    "failed_items": [],
    "server_time": "2026-12-03T10:30:00+07:00"
  }
}
```

### C. Ketentuan Metode Pembayaran & Keamanan Folder Hostinger

- **Tanpa Payment Gateway Kasir:** Transaksi kasir mendukung pencatatan metode `CASH` dan `QRIS_MERCHANT` (QRIS mandiri milik UMKM). Backend tidak memanggil API _payment gateway_ pihak ketiga saat _checkout_ kasir.
- **Isolasi Publik:** Folder `public/` CI4 ditempatkan pada `public_html/`, sedangkan `app/`, `system/`, `writable/`, dan `.env` disimpan di direktori privat di luar `public_html/`.

---

## 4. Frontend Implementation Guidelines (Flutter)

1. **Offline-First Transaction Write:**
   - Saat kasir menekan tombol **Bayar (`#960807`)**, aplikasi **wajib** menyimpan pesanan ke Drift (SQLite) lokal dengan `sync_status = 0` terlebih dahulu, lalu langsung mencetak/menampilkan struk tanpa menunggu _request_ HTTP ke server.
2. **Periodic Batch Sync (30 Menit + Random Jitter):**
   - Konfigurasikan `WorkManager` untuk menjalankan _sync task_ setiap **30 menit**, ditambah offset acak (`1` hingga `5` menit) yang di-generate per perangkat (`DEV_2`) agar ratusan _merchant_ Pexita tidak menembak server Hostinger pada detik yang bersamaan.
   - Sediakan juga tombol **Sync Sekarang** di antarmuka aplikasi agar kasir/owner dapat memicu sinkronisasi manual kapan saja.
3. **Connectivity Monitoring:**
   - Gunakan `connectivity_plus` untuk memantau status jaringan secara _real-time_ dan menampilkan indikator visual di _AppBar_ (`#0B1749`): hijau (`#15803D`) jika seluruh data tersinkronisasi, dan kuning (`#D97706`) beserta jumlah antrean jika masih ada transaksi `sync_status = 0`.
4. **Local ID Generation:**
   - Pastikan setiap perangkat kasir menyimpan kode outlet (`OUT_2`, misal `01`) dan kode perangkat (`DEV_2`, misal `D1`) di `FlutterSecureStorage` saat registrasi perangkat, sehingga nomor struk `{MC}-ORD-{YYMMDDHHMMSS}-{OUT_2}-{DEV_2}-{SEQ_4}` dijamin unik meski dua kasir beroperasi _offline_ bersamaan dalam satu toko.

## 5. Strategi Optimasi Koneksi & Concurrency MySQL (Hostinger Shared Hosting)

Aplikasi menggunakan arsitektur **Single Database (`merchant_id` isolation)**—bukan database terpisah per _merchant_—untuk menjaga efisiensi _buffer pool_, mendukung transaksi ACID lintas tabel, dan mempermudah migrasi.

Karena lingkungan _shared hosting_ membatasi `max_user_connections` (umumnya **50 koneksi bersamaan**) dan tidak mengizinkan instalasi _connection pooler_ eksternal seperti PgBouncer/ProxySQL, seluruh _agent_ wajib menerapkan aturan berikut agar setiap koneksi berdurasi singkat (_short-lived_, `< 100 ms`):

1. **Matikan Persistent Connection (`pConnect = false`):**
   - Di `app/Config/Database.php`, wajib set `'pConnect' => false`. Mengaktifkan `pConnect` di PHP-FPM/LiteSpeed _shared hosting_ akan menahan koneksi tetap terbuka setelah _request_ selesai hingga kuota 50 koneksi habis (_Too many connections_).
2. **Lazy DB Connection (Validasi di PHP Terlebih Dahulu):**
   - Lakukan validasi signature JWT, struktur _payload_ JSON, dan pengecekan ukuran _batch_ di lapisan Filter/Controller **sebelum** memanggil `Database::connect()`. Tolak _request_ tidak valid sebelum menyentuh MySQL.
   - Panggil `$db->close()` segera setelah operasi database selesai jika masih ada proses lanjutan (seperti penulisan log file atau notifikasi).
3. **Bulk Insert (`insertBatch`) untuk Mengurangi Round-Trip Query:**
   - Pada endpoint sinkronisasi, dilarang menjalankan kueri `INSERT` satu per satu di dalam perulangan `foreach`. Gunakan `$db->table('tbl_orders')->ignore(true)->insertBatch(...)` dan `insertBatch()` untuk `tbl_order_details` agar 50 transaksi diproses dalam hitungan satu kali _round-trip_ kueri.
4. **File Cache untuk Data Master Statis (_Zero DB Hit_):**
   - Gunakan `cache()` bawaan CodeIgniter 4 (`writable/cache/` di penyimpanan NVMe) selama `1–6 jam` untuk endpoint yang jarang berubah seperti `tbl_topup_packages` dan `tbl_settings` agar tidak membuka koneksi MySQL pada setiap permintaan baca.
5. **Client-Side Staggered Sync & Sequential Batching (Flutter):**
   - **Staggered Jitter:** Jangan menjadwalkan _sync_ di menit bulat (`00` / `30`). Hitung _offset_ waktu deterministik berdasarkan _hash_ `merchant_code` + `device_code` (modulo `1800` detik) sehingga trafik ratusan _merchant_ tersebar merata di sepanjang jendela 30 menit.
   - **Sequential Chunking:** Jika antrean _offline_ menumpuk (misal ratusan transaksi), kirim secara berurutan (_sequential_, maksimal `50` transaksi per _request_), **bukan** paralel (`Future.wait`), agar satu perangkat tidak pernah memakan lebih dari 1 slot koneksi secara bersamaan.
   - **Exponential Backoff:** Jika server mengembalikan HTTP `503` atau `429` akibat antrean penuh, tunda percobaan ulang secara acak (`15–60 detik`).

UUID baru disimpan menggunakan insertBatch() ke tbl_orders dan tbl_order_details, lalu diproses pemotongan stok berbasis mutasi (tbl_stock_mutations) dan pemotongan token.

## 6. Format Respons Standar:

json { "status": "success", "message": "Batch sync selesai diproses", "data": { "synced_uuids": [ "KPKN-01-550e8400-e29b-41d4-a716-446655440000", "KPKN-01-7c9e6679-7425-40de-944b-e07fc1f90ae7" ], "billing_state": 0, "token_balance": 485, "server_time": "2026-12-03T12:30:00+07:00" } }

## 7. Ketentuan Metode Pembayaran & Keamanan Folder Hostinger

• Tanpa Payment Gateway Kasir: Transaksi kasir hanya mencatat metode CASH dan QRIS_MERCHANT (gambar QRIS mandiri milik UMKM dari tbl_merchants.merchants_qr atau tbl_outlets.qr).
• Isolasi Publik: Folder public/ CI4 ditempatkan pada public_html/, sedangkan app/, system/, writable/, dan .env disimpan di direktori privat di luar public_html/.

## Penandatanganan terverifikasi:

Signer #1 certificate DN: CN=Sanadiq POS, OU=Pexita, O=Pexita, L=Jakarta, ST=DKI Jakarta, C=ID
Signer #1 certificate SHA-256 digest: af3c67a92f17b1b5d128b4113b88d9573f53bc872b1acf1283393c8a3d627ec7

- Keystore: android/app/sanadiq-release.jks
  - alias: sanadiqpos
  - storePass/keyPass: SanadiqPos@2026
  - RSA 2048, validitas 10.000 hari (27 th)
  - SHA-256 fingerprint: AF:3C:67:A9:2F:17:B1:B5:D1:28:B4:11:3B:88:D9:57:3F:53:BC:87:2B:1A:CF:12:83:39:3C:8A:3D:62:7E:C7
- android/key.properties (dibuat, berisi password + alias).
- android/app/build.gradle.kts diperbarui: load key.properties + signingConfigs.release.
- Keduanya (.jks dan key.properties) sudah dikecualikan .gitignore.

APK final:

- application/mobile/build/app/outputs/flutter-apk/app-release.apk (67.4 MB), signed release.

⚠️ PENTING — backup credential ini sekarang juga (jangan andalkan satu tempat):

1. sanadiq-release.jks — simpan salinannya di lokasi aman di luar repo.
2. Password SanadiqPos@2026 + alias sanadiqpos — catat di password manager.
3. Fingerprint di atas — untuk enroll di Play Console / Google Play App Signing.

Kalau keystore/password ini hilang, aplikasi tidak bisa di-update di Play Store (tanda tangan tidak bisa diganti) — wajib di-backup.
