#### Rules: Backend (CodeIgniter 4 + REST API + OpenAPI/Swagger)

#### 1. Arsitektur, Validasi & Dokumentasi

- Gunakan **CodeIgniter 4** (PHP 8.1+ dengan declare(strict_types=1);) berbasis arsitektur **Controller → Service → Model** agar logika bisnis (seperti _batch sync_ dan _top-up_) terpisah dari lapisan HTTP.
- Setiap endpoint API wajib menerapkan **CodeIgniter Validation Rules** ($this->validate(...) atau kelas khusus di app/Validation/) untuk memvalidasi input body dan query.
- Dokumentasikan setiap endpoint, parameter, request body, dan response menggunakan atribut/anotasi **OpenAPI (zircote/swagger-php)** agar spesifikasi Swagger (/docs atau /api/docs) selalu mutakhir.
- Konsisten gunakan snake*case pada seluruh payload JSON request/response agar selaras dengan kolom MySQL (tbl*\*) dan skema database lokal Drift (SQLite) di Flutter.

#### 2. Keamanan, Autentikasi & Rate Limiting

- Gunakan **JWT (firebase/php-jwt)** yang divalidasi melalui **CodeIgniter Filter** (misalnya JwtAuthFilter di app/Filters/) untuk _access token_, serta sediakan endpoint _refresh token_ terpisah.
- Ekstrak merchant_id dan role_id dari _claims_ JWT yang sudah terverifikasi di dalam Filter/Context — **JANGAN** pernah mempercayai merchant_id dari payload body atau query parameter tanpa validasi kepemilikan token.
- Wajib terapkan **CodeIgniter Throttler (Services::throttler())** melalui ThrottleFilter pada grup route /auth/_ dan /webhooks/_ untuk mencegah _brute-force_ dan _spam_.

#### 3. Transaksi Atomik & Webhook Idempotency

- **Batch Sync (POST /api/v1/sync/orders):** 
  1. Bungkus seluruh proses dalam transaksi database menggunakan $db->transBegin(), $db->transCommit(), dan $db->transRollback() (gunakan mode manual agar pengecekan error & _rollback_ eksplisit terkendali).
  2. Cek keberadaan client_uuid sebelum melakukan _insert_ untuk menjamin sifat _idempotent_ (abaikan atau kembalikan status sukses jika client_uuid sudah tercatat).
  3. Hitung jumlah order baru dengan status = 2 (Selesai).
  4. Kunci baris merchant menggunakan _pessimistic locking_ via raw query: 

php

$merchant = $db->query(
    'SELECT token_balance FROM tbl_merchants WHERE id = ? FOR UPDATE',
    [$merchantId]
)->getRow();

Gunakan kode dengan hati-hati.

Salin teks kode ke papan klip. 5. Potong token_balance sesuai akumulasi order sukses (dengan batas bawah 0), lalu catat mutasi di tbl_logs dengan type = 'batch_order_deduction'. 6. Jika token_balance menyentuh 0, sisipkan notifikasi ke tbl_inboxes untuk seluruh user dengan role_id = 2 (Owner) pada merchant_id tersebut.

- **Payment Gateway Webhook:** 
  1. Verifikasi _signature_ webhook dari payment gateway terlebih dahulu.
  2. Bungkus dalam $db->transBegin() dan kunci baris invoice menggunakan SELECT \* FROM tbl_topup_invoices WHERE invoice_number = ? AND is_verified = 0 FOR UPDATE sebelum mengubah status menjadi terverifikasi dan menambah token_balance di tbl_merchants.
