# Product Requirements Document (PRD): Sanadiq POS POS SaaS

## 1. Executive Summary

**Sanadiq POS** adalah aplikasi Point of Service (POS) berbasis Cloud dan SaaS (_Software as a Service_) dengan model monetisasi berbasis token (_token-based billing_) dan arsitektur _offline-first_. Aplikasi dirancang untuk UMKM di Indonesia dengan dukungan multi-platform (Android, iOS, dan PWA via Flutter) serta backend berperforma tinggi (Node.js + Fastify + MySQL).

## 2. Target Users & Roles

- **Super Admin (`role_id = 1`):** Mengelola seluruh platform SaaS, daftar merchant, master fitur & tarif token (`tbl_settings`), verifikasi top-up global, dan audit log.
- **Owner (`role_id = 2`):** Pemilik bisnis yang mendaftarkan merchant, membeli token (`top-up`), mengaktifkan fitur modular, mengelola outlet, perangkat kasir, produk, stok/resep, pegawai kasir, dan laporan keuangan.
- **Cashier (`role_id = 3`):** Staf operasional yang menjalankan transaksi POS harian (online/offline), manajemen keranjang, diskon, pembayaran, pencetakan struk, dan tutup shift (_closing_).

## 3. Keputusan Produk Utama (Core Product Decisions)

1. **Model Pemotongan Token (Per Order Sukses via Periodic Sync):**
   - Token berada di level **Merchant** (`tbl_merchants.token_balance`).
   - Saat Owner mengaktifkan fitur modular (`tbl_merchant_settings`), saldo token **belum** dipotong di muka.
   - Token dipotong berdasarkan jumlah **transaksi order sukses (`status = 2`)** yang masuk ke server saat proses **sinkronisasi batch periodik (setiap 30 menit)** atau saat sinkronisasi manual/otomatis dijalankan.
2. **Kebijakan Offline-First:**
   - Kasir tetap dapat mencatat pesanan secara offline tanpa terblokir pengecekan saldo token real-time.
   - Saat sinkronisasi batch berjalan dan saldo token merchant tidak mencukupi, transaksi historis kasir tetap disimpan ke database pusat agar pembukuan toko tetap akurat, saldo token dikurangi hingga `0`, dan sistem mengirim notifikasi peringatan ke Owner agar segera melakukan _top-up_.

## 4. Konvensi Penamaan (Naming Convention)

- **Merchant Code (`tbl_merchants.code`):** 4 huruf konsonan kapital hasil ekstraksi nama merchant (contoh: `KPKN` untuk Kopi Kenangan).
- **Order Number:** `{MC}-ORD-{YYMMDDHHMMSS}-{OUT_2}-{DEV_2}-{SEQ_4}` (Contoh: `KPKN-ORD-261118101530-01-D1-0042`).
- **Offline Client UUID:** `{MC}-{OUT_2}-{UUID_V4}`.
- **Top-Up Invoice:** `SNDQ-{MC}-TOP-{YYMMDD}-{RAND_4}`.
- **Product SKU:** `{MC}-PRD-{CAT_3}-{SEQ_4}` | **Inventory SKU:** `{MC}-INV-{CAT_3}-{SEQ_4}`.
