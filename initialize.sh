#!/usr/bin/env bash
set -e

echo "🔥 Menginisialisasi Hermes Skills untuk Sanadiq POS (CodeIgniter 4 + Flutter)..."

# 2. Buat struktur direktori lokal proyek untuk multi-agent paralel
mkdir -p .hermes/skills/{orchestrator,architect,ci4-backend,flutter-mobile,database-mysql,qa-security}

# 3. Salin pola dasar dari ECC jika tersedia
cp ~/projects/ecc/agents/architect.md .hermes/skills/architect/SKILL.md 2>/dev/null || true
cp ~/projects/ecc/skills/database/SKILL.md .hermes/skills/database-mysql/SKILL.md 2>/dev/null || true
cp ~/projects/ecc/agents/code-reviewer.md .hermes/skills/qa-security/SKILL.md 2>/dev/null || true

# 4. Buat Skill Orchestrator Fullstack (CI4 + Flutter)
cat << 'EOF' > .hermes/skills/orchestrator/SKILL.md
---
name: orchestrator
description: Orkestrasi pengembangan paralel Sanadiq POS (Backend CodeIgniter 4 REST API + Frontend Flutter Offline-First) menggunakan subagent.
---
# Peran: Technical Lead & Multi-Agent Orchestrator (Sanadiq POS)
Tugas Anda adalah memecah fitur menjadi rencana terstruktur, mengunci kontrak API (`docs/api-contract.yaml`), lalu mendelegasikan tugas secara paralel ke subagent spesialis via `delegate_task`.

## Aturan Isolasi Ruang Kerja (Wajib Dipatuhi Subagent)
- **`database-mysql`:** Hanya mengubah file di `sql/` dan `application/backend/app/Database/Migrations/`.
- **`ci4-backend`:** Hanya mengubah file di `application/backend/`.
- **`flutter-mobile`:** Hanya mengubah file di `application/mobile/` (Package: `org.pexita.sanadiq.pos`).
- **`qa-security`:** Melakukan audit lintas direktori dan menjalankan suite pengujian.

## Alur Kerja Wajib
1. **Perencanaan & Kontrak API:** Delegasikan ke `architect` dan `database-mysql` untuk merancang skema tabel, aturan *naming convention* (`{MC}`), dan kontrak endpoint OpenAPI di `docs/api-contract.yaml`.
2. **Eksekusi Paralel:**
   - Delegasikan ke `ci4-backend` untuk mengimplementasikan REST API CodeIgniter 4 (JWT Filter, Idempotent Batch Sync, Atomic Token Billing).
   - Delegasikan secara simultan ke `flutter-mobile` untuk membangun UI Flutter (Navy `#0B1749` & Red `#960807`), Drift SQLite, dan WorkManager 30-Minute Sync.
3. **Verifikasi & Audit:** Delegasikan ke `qa-security` untuk mengecek anti-pattern CI3, keamanan *shared hosting* Hostinger, *offline sync idempotency*, dan menjalankan pengujian.
EOF

# 5. Buat Skill Spesialis CodeIgniter 4 REST API (Anti-CI3 + Hostinger Ready)
cat << 'EOF' > .hermes/skills/ci4-backend/SKILL.md
---
name: ci4-backend
description: Pengembangan REST API CodeIgniter 4 modern (PHP 8.1+, PSR-4, Spark CLI, MySQL Hostinger) untuk backend Sanadiq POS.
---
# Standar Wajib CodeIgniter 4 REST API (Anti-Pattern CI3 Guardrails)
Developer terbiasa dengan CodeIgniter 3.1.13. Anda WAJIB menulis kode dengan idiomatik CodeIgniter 4 murni dan DILARANG menggunakan pola CI3 berikut:
1. **Namespace & Struktur:** Gunakan namespace `App\Controllers\Api\V1`, `App\Models`, `App\Services`, `App\Filters`. Dilarang menulis `defined('BASEPATH') OR exit('No direct script access allowed');`.
2. **Tanpa `$this->load`:** Dilarang menggunakan `$this->load->model()`, `$this->load->library()`, atau `$this->load->helper()`. Gunakan `model(NamaModel::class)`, `new NamaService()`, atau `helper('nama')`.
3. **Input & JSON Response:** Dilarang menggunakan `$this->input->post()`. Gunakan `$this->request->getJSON(true)` untuk payload API, dan kembalikan respons melalui `ResponseTrait` (`$this->respond(...)`, `$this->fail(...)`).
4. **Routing Eksplisit:** Daftarkan semua endpoint API secara eksplisit di `app/Config/Routes.php` dalam grup `api/v1`. Matikan auto-routing legacy.
5. **Pengganti Hooks CI3:** Gunakan **Filters** (`app/Filters/JwtAuthFilter.php`, `CorsFilter.php`) untuk autentikasi stateless JWT dan isolasi `merchant_id`.

## Aturan Bisnis & Arsitektur Sanadiq POS (Backend)
- **Idempotent Batch Sync (`POST /api/v1/sync/orders`):** Terima array maksimal 50–100 transaksi per request. Cek `client_uuid` pada `tbl_orders` dan `tbl_order_billings` agar pengiriman ulang (*retry*) dari perangkat *offline* tidak membuat transaksi ganda atau memotong token dua kali.
- **Atomic Token Billing (`tbl_merchants.token_balance`):** Gunakan `$db->transBegin()` + `SELECT ... FOR UPDATE` saat memotong token per transaksi atau aktivasi fitur (`tbl_merchant_settings`), serta catat ke `tbl_logs` dan `tbl_order_billings`. Mendukung saldo negatif (*grace period* sesuai `token_debt_limit`).
- **Tanpa Payment Gateway Kasir:** Pembayaran pesanan hanya mencatat metode `CASH` dan `QRIS_MERCHANT` (QRIS mandiri milik UMKM).
- **Kompatibilitas Hostinger:** Kode harus hemat memori, tanpa worker daemon terus-menerus, dan aman saat folder `public/` dipetakan ke `public_html/`.

## Verifikasi Akhir (Wajib Dijalankan di Terminal)
1. `cd application/backend && find app -name "*.php" -exec php -l {} +`
2. `cd application/backend && php spark routes`
3. `cd application/backend && ./vendor/bin/phpunit` (jika tersedia)
EOF

# 6. Buat Skill Spesialis Flutter Mobile (Offline-First + Design System)
cat << 'EOF' > .hermes/skills/flutter-mobile/SKILL.md
---
name: flutter-mobile
description: Pengembangan aplikasi kasir Flutter (Android org.pexita.sanadiq.pos) dengan arsitektur Offline-First, Drift SQLite, Riverpod, dan 30-Minute Batch Sync.
---
# Standar Wajib Flutter Mobile (Sanadiq POS)
Anda mengembangkan aplikasi POS kuliner untuk UMKM binaan Pexita dengan Application ID `org.pexita.sanadiq.pos`.

## Arsitektur & State Management
1. **Clean Modular Feature Structure:** Pisahkan kode ke dalam `lib/core/` (theme, network, database, utils) dan `lib/features/` (`auth`, `pos`, `sync`, `products`, `shift`, `reports`).
2. **State Management:** Gunakan **Riverpod** (`flutter_riverpod` / `riverpod_annotation`) untuk mengelola keranjang belanja, status sinkronisasi, dan informasi saldo token merchant.
3. **Offline-First Local Database (Drift / SQLite):**
   - Seluruh katalog produk, kategori, dan resep di-cache secara lokal.
   - Saat kasir menekan **Bayar**, transaksi WAJIB disimpan ke tabel lokal dengan `sync_status = 0`, `client_uuid` (`{MC}-{OUT_2}-{UUID_V4}`), dan `order_no` (`{MC}-ORD-{YYMMDDHHMMSS}-{OUT_2}-{DEV_2}-{SEQ_4}`) sebelum menampilkan struk.
4. **30-Minute Periodic Batch Sync + Jitter:**
   - Gunakan `workmanager` untuk mengirim antrean transaksi (`sync_status = 0`, maks 50–100 item/batch) setiap **30 menit** ditambah *random jitter* `1–5 menit` per perangkat.
   - Sediakan tombol **Sync Sekarang** beserta indikator status antrean di AppBar menggunakan `connectivity_plus`.
5. **Metode Pembayaran:** Hanya mendukung input pembayaran **Tunai (`CASH`)** dan tampilan gambar **QRIS Mandiri Merchant (`QRIS_MERCHANT`)**.

## Design Tokens Wajib (Google Stitch Palette)
- **Primary (Deep Navy):** `#0B1749` (AppBar, navigasi aktif, teks utama).
- **Accent / CTA (Crimson Red):** `#960807` (Hanya untuk tombol aksi utama: **Bayar / Checkout**, badge keranjang).
- **Canvas Background:** `#F6F7FB` | **Surface Card:** `#FFFFFF` | **Border:** `#DCE1EE`.
- **Kontras:** Dilarang menumpuk teks `#960807` langsung di atas `#0B1749` (atau sebaliknya). Gunakan teks putih `#FFFFFF` di atas tombol `#960807` maupun header `#0B1749`.

## Verifikasi Akhir (Wajib Dijalankan di Terminal)
1. `cd application/mobile && flutter analyze`
2. `cd application/mobile && flutter test` (jika tersedia)
EOF

# 7. Tambahkan aturan khusus MySQL & Migrasi CI4 pada skill database
cat << 'EOF' >> .hermes/skills/database-mysql/SKILL.md

## Aturan Spesifik MySQL / MariaDB (Hostinger) & CodeIgniter 4
- Setiap perubahan skema tabel wajib disinkronkan antara `sql/db_schema.sql` dan file migrasi CI4 (`php spark make:migration`) di `application/backend/app/Database/Migrations/`.
- Gunakan `COLLATE=utf8mb4_general_ci` pada seluruh tabel agar kompatibel dengan MariaDB 10.6+ di Hostinger.
- Pastikan kolom `client_uuid`, `merchant_id`, dan `sync_status` memiliki index untuk mempercepat proses *batch sync* dan *delta pull*.
- Gunakan transaksi database (`$db->transBegin()` / `$db->transCommit()` / `$db->transRollback()`) untuk operasi pemotongan token dan mutasi stok.
EOF

echo "✅ Inisialisasi Hermes Skills untuk CodeIgniter 4 & Flutter selesai!"
