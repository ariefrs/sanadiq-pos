# Rules: Database Schema & Naming Convention

## 1. Aturan Pembentukan Kode Merchant (`tbl_merchants.code`)

- Terdiri dari **4 huruf kapital** (`[A-Z]{4}`).
- Hapus kata badan usaha/prefix umum (`PT`, `CV`, `UD`, `TBK`, `TOKO`, `WARUNG`, `KEDAI`, `CAFE`, `RESTORAN`) dan karakter non-alfabet.
- Ekstrak huruf konsonan secara berurutan. Jika konsonan < 4, lengkapi dengan huruf vokal dari nama tersebut, lalu padding dengan `X` jika masih < 4.
- **Collision Handling:** Jika kode sudah ada di `tbl_merchants`, ubah karakter ke-4 menjadi angka urut (`1`..`9`), misal `KPKN` -> `KPK1`.

## 2. Standar Penomoran Dokumen & Transaksi

Gunakan `{MC}` sebagai representasi 4 karakter `merchant_code`:

- **Outlet Code:** `{MC}-OUT-{SEQ_2}` (Contoh: `KPKN-OUT-01`)
- **Device Code (`tbl_devices.device_code`):** `D1`, `D2`, dst. per outlet.
- **Order Number (`tbl_orders.order_no`):** `{MC}-ORD-{YYMMDDHHMMSS}-{OUT_2}-{DEV_2}-{SEQ_4}` (Contoh: `KPKN-ORD-261118101530-01-D1-0042`)
- **Offline Client UUID (`tbl_orders.client_uuid`):** `{MC}-{OUT_2}-{UUID_V4}`
- **Top-Up Invoice (`tbl_topup_invoices.order_id`):** `SNDQ-{MC}-TOP-{YYMMDD}-{RAND_4}`
- **Product SKU (`tbl_products.sku`):** `{MC}-PRD-{CAT_3}-{SEQ_4}`
- **Inventory SKU (`tbl_inventories.sku`):** `{MC}-INV-{CAT_3}-{SEQ_4}`
- **Stock Transfer (`tbl_stock_transfers.transfer_no`):** `{MC}-TRF-{YYMM}-{SEQ_4}`
- **Stock Receipt (`tbl_stock_receipts.receipt_no`):** `{MC}-RCV-{YYMM}-{SEQ_4}`
- **Shift Closing (`tbl_closings.closing_no`):** `{MC}-CLS-{YYMMDD}-{OUT_2}-S{SHIFT}`

## 3. Aturan Skema MySQL

- Saldo token berada di `tbl_merchants.token_balance` (bukan di `tbl_users`).
- Aktivasi fitur modular disimpan di `tbl_merchant_settings` (`merchant_id`, `setting_id`).
- Stok bahan baku per outlet disimpan di `tbl_inventory_stocks` (`merchant_id`, `outlet_id`, `inventory_id`).
- Kolom `created_at` DILARANG menggunakan `ON UPDATE CURRENT_TIMESTAMP`.
- Refresh token wajib disimpan dalam bentuk hash (SHA-256) di database.
