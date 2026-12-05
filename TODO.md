# TODO — Sanadiq POS

POS SaaS offline-first, multi-tenant, berbasis token untuk UMKM kuliner binaan Pexita.
Stack: Backend CodeIgniter 4 (REST API) + MySQL/MariaDB (Hostinger) + Frontend Flutter mobile (offline-first).
Application ID (target): `org.pexita.sanadiq.pos`.

Sumber kebenaran: `PRD.md`, `IMPLEMENTATION.md`, `.agents/GUIDELINE.md`, `sql/db_schema.sql`, `design/` (24 file HTML UI), skill di `.hermes/skills/`.

Status temuan awal (hasil analisa):

- `sql/db_schema.sql` SUDAH LENGKAP (27 tabel, dipesan sesuai dependensi FK, idempotent). MASIH VALID.
- `application/backend/` KOSONG — perlu scaffold CI4 dari nol.
- `application/mobile/` berisi aplikasi Flutter "EZ Tap" lengkap (workspace build berhasil) — perlu REBRAND menjadi "Sanadiq POS".
- `docs/api-contract.yaml` BELUM ADA (disebut di GUIDELINE tapi foldernya belum dibuat).
- Konflik palet warna antar dokumen (lihat Fase 0 catatan penting).

---

## Fase 0 — Penyelarasan & Fondasi (sebelum coding)

- [x] 0.1 Rekonsiliasi palet warna. Normatif = design HTML (`#0B1749` navy, `#960807` crimson, `#F6F7FB` canvas, `#FFFFFF` surface). `.agents/context/DESIGN.md` **dihapus** (sudah tidak sesuai design/). Tersisa `lib/core/theme/app_colors.dart` yang masih memakai palet "Fidelity Sage" — diterapkan di Fase 7.
- [x] 0.2 Perbaiki `.agents/rules/frontend-flutter.md` yang masih memuat palet "Velocity & Trust" (mint/cyan) lama menjadi palet Navy/Crimson normatif.
- [ ] 0.3 Buat `docs/api-contract.yaml` (OpenAPI 3.0) sebagai kontrak tunggal backend↔frontend (minimal: auth, sync/orders, products, categories, topup).
- [ ] 0.4 Verifikasi `.env` / `env` sesuai skema (DB Hostinger, JWT secret, SYNC_INTERVAL_MINUTES=30, SYNC_MAX_BATCH_SIZE=50, BASE_TOKEN_PER_ORDER=5).

## Fase 1 — Scaffold Backend CodeIgniter 4

- [x] 1.1 Inisialisasi proyek CI4 (PHP 8.1+, PSR-4, Spark CLI) di `application/backend/` dengan nama namespace `App`. (CI4 v4.7.6)
- [x] 1.2 Struktur folder idiomatik CI4: `app/Controllers/Api/V1`, `app/Models`, `app/Services`, `app/Filters`, `app/Database/Migrations`, `app/Database/Seeds`.
- [x] 1.3 Konfigurasi `app/Config/Database.php` via `.env` (MySQLi, `pConnect = false`, charset utf8mb4, collate utf8mb4_general_ci) → `db_sanadiq` lokal.
- [x] 1.4 Migrasi CI4 `InitialSchema` yang mengeksekusi `sql/db_schema.sql` (28 tabel + 3 view + seed) secara idempotent.

## Fase 2 — Autentikasi & Multi-Tenant

- [x] 2.1 Filter `JwtAuthFilter` (stateless JWT via `firebase/php-jwt` v7) + `CorsFilter` (handles preflight OPTIONS).
- [x] 2.2 Registrasi merchant + auto-generate merchant code 4 konsonan kapital (`[A-Z]{4}`, collision fallback) — `MerchantCodeGenerator`.
- [x] 2.3 Auto-create outlet default `{MC}-OUT-01` + device default `D1` saat registrasi (dalam satu transaksi).
- [x] 2.4 Login (Bcrypt), access + refresh token (hash SHA-256, rotasi), endpoint `/auth/register`, `/auth/login`, `/auth/refresh`, `/auth/me`.
- [x] 2.5 Ekstrak `merchant_id` & `role_id` dari JWT via `CurrentUser` (service) — siap untuk filter tenant-isolation di query berikutnya.

## Fase 3 — Master Data & Fitur Modular

- [x] 3.1 CRUD Kategori, Produk (SKU `{MC}-PRD-{CAT_3}-{SEQ_4}` via `SkuGenerator`), Inventori (SKU `{MC}-INV-...`), dan Resep/BOM (`tbl_product_recipes`) — tenant-scoped + soft-delete.
- [x] 3.2 Modul Pengaturan (`tbl_settings` + `tbl_merchant_settings`): aktivasi/nonaktivasi fitur (toggle kolom `value`). Sesuai GUIDELINE fitur di-toggle TANPA memotong token di muka; pemotongan per-order terjadi di Fase 4.
- [x] 3.3 Master data statis (`tbl_settings`) pakai file cache CI4 (`masterSettings()`).

Tambahan lintas-fase (sesuai `.agents/rules/backend-ci4.md`):

- [x] `declare(strict_types=1)` pada seluruh class backend.
- [x] Validasi input via CodeIgniter Validation Rules (`$this->validate()`).
- [x] `ThrottleFilter` (rate limit) pada `/auth/*`.
- [x] OpenAPI (zircote/swagger-php) — `DocsController` + `GET /docs`, anotasi contoh di `AuthController`.

## Fase 4 — Sync Engine & Token Billing (inti bisnis)

- [x] 4.1 Endpoint `POST /api/v1/sync/orders` — idempotent berbasis `client_uuid` (+ `order_no` unik), cek duplikat dalam satu query `WHERE IN`, maks 50 order/batch.
- [x] 4.2 Batch token deduction: kunci `tbl_merchants.token_balance` (`FOR UPDATE`), potong `total_tokens × jumlah order sukses(status=2)`, catat per-order di `tbl_order_billings` (UNIQUE order_id anti double-billing) + `tbl_logs` batch.
- [x] 4.3 Grace period: saldo negatif hingga `-token_debt_limit`; `billing_state` 0/1/2/3 dan notifikasi Owner (`tbl_inboxes`) saat saldo ≤ 0.
- [x] 4.4 Validasi JWT (filter) & payload JSON di controller SEBELUM `Database::connect()` (lazy connection).

## Fase 5 — Top-Up & Reporting

- [x] 5.1 Modul top-up: paket (cache), invoice `SNDQ-{MC}-TOP-{YYMMDD}-{RAND_4}` + `unique_code`, unggah bukti transfer, verifikasi idempotent (`is_verified=0` + `FOR UPDATE`) via endpoint Super Admin (`role_id=1`) dan webhook (secret).
- [x] 5.2 Endpoint laporan penjualan (`reports/sales`) & mutasi token (`reports/token-logs`), limit `EXPORT_MAX_ROWS`.
- [x] 5.3 Seeder `SuperAdminSeeder` (akun Super Admin role_id=1 untuk verifikasi & admin).

## Fase 6 — Rebrand Flutter "EZ Tap" → "Sanadiq POS"

- [x] 6.1 `pubspec.yaml`: `name`, `description`, path asset & `flutter_launcher_icons` / icon (ganti `ez_tap_*` → `sanadiq_*`).
- [x] 6.2 Android: `namespace` & `applicationId` → `org.pexita.sanadiq.pos`; `MainActivity` pindah paket `org/pexita/sanadiq/pos`; `AndroidManifest.xml` label → "Sanadiq POS"; perbarui `settings.gradle.kts`/iml bila perlu.
- [x] 6.3 Web: `web/index.html` (title, meta title, apple-mobile-web-app-title) & `web/manifest.json` (name, short_name, description).
- [x] 6.4 Rename aset `assets/images/ez_tap_icon.png` → `sanadiq_icon.png`, `ez_tap_logo.png` → `sanadiq_logo.png`.
- [x] 6.5 Dart: ganti `class EzTapApp` → `SanadiqPosApp` (`lib/app.dart`, `lib/main.dart`), `title: 'EZ Tap'` → 'Sanadiq POS'.
- [x] 6.6 Sapu seluruh label string "EZ Tap" / "eztap" di `lib/` (onboarding, brand_logo, screen, printer_service, receipt) → "Sanadiq POS".
- [x] 6.7 `README.md` (app) — ganti judul & deskripsi.
- [x] 6.8 (tambahan) iOS `Info.plist` + `project.pbxproj` (bundle id → `org.pexita.sanadiq.pos`), Linux `CMakeLists.txt`/`my_application.cc`, `tool/prepare_logo.py`, dan test/ (`package:ez_tap` → `package:sanadiq_pos`, aset & fixture).

## Fase 7 — Tema UI menyesuaikan design

- [x] 7.1 `app_colors.dart` → token Navy `#0B1749`, Crimson `#960807`, Canvas `#F6F7FB`, Surface `#FFFFFF`, Border `#DCE1EE` (+ `success` `#15803D`, `warning` `#D97706`).
- [x] 7.2 `app_theme.dart` typography Plus Jakarta Sans (headline) + Inter (body) dari `assets/fonts/` (sudah terpasang; doc diperbarui).
- [x] 7.3 Audit kontras WCAG: teks putih di atas navy/crimson; `BillingState.active` diubah ke hijau sukses agar tidak crimson-di-atas-navy; `inversePrimary` hardcoded dirapikan.

## Fase 8 — Verifikasi & QA

- [x] 8.1 Backend: `php -l` 87 file app (0 error), `php spark routes` (31 route), `composer install --optimize-autoloader` OK.
- [x] 8.2 Mobile: `flutter analyze` (0 error), `flutter test` (84 passed — WCAG test diperbarui ke Navy/Crimson + golden logo di-regenerasi), build APK debug `org.pexita.sanadiq.pos` sukses.
- [x] 8.3 QA lintas-dir: anti-pattern CI3 = 0 (`BASEPATH`/`$this->load`/`$this->input->post`), tenant isolation (22 filter `merchant_id`), idempotensi sync & webhook (terverifikasi live).
- [x] 8.4 Uji end-to-end: register→login→katalog→sync order→pemotongan token (base+feature, grace period)→top-up→verifikasi webhook→laporan — semua lolos.

---

## Catatan Penting (dari analisa)

1. **Backend kosong.** `.agents/workflows/01-scaffold-backend.md` dan `.agents/rules/backend-fastify.md` masih merujuk Fastify/Node.js — SALAH konteks; target final adalah CodeIgniter 4 (sesuai `orchestrator` & `ci4-backend` skill + `application/README.md`). Perbaiki dua file itu agar tidak menyesatkan agent.
2. **Palet warna tidak konsisten** — SUDAH DIRAPIHKAN: `.agents/context/DESIGN.md` dihapus, `.agents/rules/frontend-flutter.md` di-remap ke Navy/Crimson. Sisa: `lib/core/theme/app_colors.dart` masih "Fidelity Sage" (dikerjakan di Fase 7). Normatif = Navy/Crimson dari file `design/`.
3. **`sql/db_schema.sql` sudah final** — jangan tulis ulang, jadikan sumber migrasi CI4.
4. **`docs/api-contract.yaml`** disebut sebagai single source of truth tapi belum ada; wajib dibuat di Fase 0.
5. **Design UI** (24 screen HTML) ada di `design/` memakai Tailwind + token Navy/Crimson — jadikan acuan visual saat implementasi layar Flutter.
6. **Aset ikon** di `application/TREE.md` tertulis `sanadiq_icon.png`/`sanadiq_logo.png`, namun file aktual masih `ez_tap_*.png` — perlu rename file + update referensi pubspec.
