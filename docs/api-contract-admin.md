# Kontrak API Admin — SNDQ POS (Super Admin)

> Dokumen kontrak untuk **Admin/Web Agent** dan **Backend Agent**.
> Sumber kebenaran tunggal sebelum implementasi endpoint admin.
> Status: DRAFT untuk persetujuan sebelum kode.

## 1. Konvensi (envelope, uang, tanggal, enum)

**Envelope respons** — seragam di seluruh API v1:

```json
// Sukses (2xx)
{ "status": "success", "message": "Keterangan.", "data": { } }

// Gagal (4xx/5xx)
{ "status": "error", "message": "Alasan gagal.", "data": null }
```

- `status` selalu `"success"` / `"error"`. HTTP status code mencerminkan hasil (200/201/4xx/5xx).
- Klien wajib membaca `data`, BUKAN kunci lain di level atas.

**Uang & angka**

- Saldo token → integer (`token_balance`, `tokens`, `amount` token).
- Nominal uang dari kolom `DECIMAL` → dikirim sebagai **string** (contoh `"100000.00"`), karena PDO MySQL mengembalikan DECIMAL sebagai string. Klien memakai `num.tryParse()`.
- Persentase → integer (0–100), contoh `discount_pct: 20`.

**Tanggal/waktu**

- `DATETIME`/`TIMESTAMP` → string `YYYY-MM-DD HH:MM:SS` (zona Asia/Jakarta).
- Tanggal saja → string `YYYY-MM-DD`.

**Boolean** → JSON boolean (`true`/`false`), BUKAN `0/1`. Kolom `TINYINT` (`is_active`, `is_verified`, dst.) wajib di-cast ke boolean di handler.

## 2. Auth matrix

| Konteks       | Token              | Role                    | Catatan                       |
| ------------- | ------------------ | ----------------------- | ----------------------------- |
| Mobile kasir  | access_token (JWT) | Owner (2) / Cashier (3) | merchant_id wajib terisi      |
| Admin web     | access_token (JWT) | **Super Admin (1)**     | `merchant_id` NULL            |
| Webhook topup | secret (tanpa JWT) | —                       | `POST /webhooks/topup/verify` |

- Seluruh endpoint admin hanya menerima role `role_id = 1`. Role lain → **403**.
- Token lain (mobile, webhook) **ditolak** oleh middleware role admin.
- Merchant di-scope dari klaim token; admin (role 1) melihat SEMUA merchant.

## 3. Katalog endpoint admin

Prefix: `/api/v1/admin` — seluruhnya `['jwt']` + cek `role_id === 1`.

### 3.1 Dashboard

**`GET /admin/dashboard`** — ringkasan KPI.

```json
{
  "data": {
    "synced_today": 1248,
    "synced_orders_14d": 18402,
    "tokens_circulating": 92400,
    "topup_revenue_month": "18400000.00",
    "merchants_total": 1248,
    "merchants_active": 1182,
    "merchants_low": 40,
    "merchants_depleted": 26,
    "orders_vs_tokens": [
      { "date": "2026-12-01", "orders": 610, "tokens": 3050 },
      { "date": "2026-12-02", "orders": 638, "tokens": 3190 }
    ]
  }
}
```

### 3.2 Merchant & kelola token

**`GET /admin/merchants?status=active|low|depleted|suspended|all`**

```json
{
  "data": [
    {
      "id": 1,
      "name": "Warung Kopi Nusantara",
      "code": "WKN1",
      "outlets": 3,
      "token_balance": 1240,
      "billing_state": 0,
      "billing_state_label": "active",
      "last_sync_at": "2026-12-04 16:31:02",
      "status": true,
      "created_at": "2026-12-03 09:00:00"
    }
  ]
}
```

> `billing_state`: 0=active, 1=low, 2=grace, 3=suspended (enum katalog §5).

**`POST /admin/merchants/{id}/tokens`** — inject/penyesuaian saldo (atomik, catat ke `tbl_logs`).

Request:

```json
{
  "amount": 500,
  "note": "Penyesuaian manual — kompensasi",
  "reference": "ADJ-261204"
}
```

- `amount` integer; positif = tambah, negatif = potong.
- `note` wajib (alasan audit).

Response 200:

```json
{ "data": { "balance_before": 4, "balance_after": 504, "log_id": 1234 } }
```

**`GET /admin/merchants/{id}/logs`** — ledger mutasi token (`tbl_logs`).

```json
{
  "data": [
    {
      "id": 1234,
      "type": "adjustment",
      "amount": 500,
      "balance_before": 4,
      "balance_after": 504,
      "reference_id": "ADJ-261204",
      "description": "Penyesuaian manual",
      "created_at": "2026-12-04 17:00:00"
    }
  ]
}
```

### 3.3 Paket top-up (CRUD)

**`GET /admin/packages`** — semua paket (termasuk nonaktif).

**`POST /admin/packages`** — buat.

Klien TIDAK mengirim `tokens` maupun `price`; keduanya dihitung server.

```json
{
  "code": "STARTER",
  "name": "Paket Starter",
  "price_before": 100000.00,
  "discount_pct": 0,
  "badge": "Standard",
  "is_popular": false,
  "is_active": true,
  "sort_order": 1
}
```

Formula sisi server (dari env `PRICE_PER_TOKEN`, default `5`):

- `tokens = floor(price_before / PRICE_PER_TOKEN)`
- `price  = (100 - discount_pct) / 100 * price_before`

Contoh: `price_before=100000`, `discount_pct=10`, `PRICE_PER_TOKEN=5` → `tokens=20000`, `price=90000.00`.

`discount_pct` integer 0–100; `price_before` wajib > 0.

**`PUT /admin/packages/{id}`** — ubah (payload sama; `tokens` & `price` dihitung ulang).

**`DELETE /admin/packages/{id}`** — hapus → soft-delete (`is_active = 0`) agar invoice lama tetap valid; kode (kolom `code`) TIDAK boleh dipakai ulang.

### 3.4 Invoice top-up & log webhook

**`GET /admin/invoices?status=verified|pending|expired|all`**

```json
{
  "data": [
    {
      "id": 12,
      "order_id": "SNDQ-KPKN-TOP-261203-8F2A",
      "merchant_name": "Kopi Kenangan",
      "merchant_code": "KPKN",
      "tokens_rewarded": 1000,
      "amount_paid": "500000.00",
      "unique_code": 123,
      "transfer_total": "500123.00",
      "payment_status": "verified",
      "proof_image": "uploads/topup/xxxx.png",
      "paid_at": "2026-12-03 10:32:00",
      "verified_at": "2026-12-03 10:35:11",
      "raw_response": { "bank": "BCA", "amount": 500123 }
    }
  ]
}
```

> "Log webhook" TIDAK punya tabel terpisah — status webhook = `payment_status`, payload = `raw_response` (JSON).

**`POST /admin/invoices/{id}/verify`** — verifikasi manual (setara endpoint lama `topup/invoices/{id}/verify`; dikreditkan token + `verified_by`). Idempoten (`is_verified=1` → "sudah terverifikasi").

### 3.5 Log sinkronisasi & order

**`GET /admin/sync-logs?status=completed|void|duplicate|all`**

```json
{
  "data": [
    {
      "order_id": 101,
      "client_uuid": "9f1c2a3e-...",
      "merchant_name": "Kopi Kenangan",
      "device_code": "D1",
      "total": "184000.00",
      "order_status": 2,
      "order_status_label": "completed",
      "token_deducted": 5,
      "offline_at": "2026-12-04 10:31:02",
      "server_at": "2026-12-04 10:31:04"
    }
  ]
}
```

> Sumber: `tbl_orders` (`sync_status`, `status`) + `tbl_order_billings` (`total_tokens`). `sync_status`: 0=local, 1=synced, 2=conflict. Duplicate = `client_uuid` diabaikan (idempotensi).

### 3.6 Notifikasi & broadcast

**`GET /admin/notifications?type=broadcast|zero_token|topup_confirmation|unread`**

```json
{
  "data": [
    {
      "id": 9,
      "recipient_merchant": "Semua merchant",
      "type": "broadcast",
      "title": "Info maintenance 04 Des",
      "status": "read",
      "sent_at": "2026-12-03 15:00:00"
    }
  ]
}
```

**`POST /admin/notifications/broadcast`** — kirim ke semua Owner merchant aktif.

```json
{ "title": "Info maintenance", "message": "Layanan pukul 02:00–03:00." }
```

> Menulis satu baris `tbl_inboxes` per Owner (role_id=2) merchant aktif, `from_user_id = id Super Admin`, `notification_type = 'broadcast'`.

## 4. Perubahan skema yang dibutuhkan kontrak ini

1. **`tbl_inboxes`** — tambah kolom:

   ```sql
   ALTER TABLE `tbl_inboxes`
     ADD COLUMN `notification_type` VARCHAR(50) NULL COMMENT 'broadcast|zero_token|topup_confirmation' AFTER `to_user_id`;
   ```

   (Untuk kolom "Notification Type" layar admin; NULL = pesan manual lama.)
   Index: `INDEX idx_inbox_type (notification_type, created_at)`.

2. **Tidak butuh tabel baru** untuk webhook log & sync log — keduanya di-derivasi dari `tbl_topup_invoices.raw_response` dan `tbl_orders`/`tbl_order_billings`.

Semua perubahan skema di atas dimasukkan dalam **satu** migrasi, sebelum kode handler.

## 5. Katalog enum / reason-code

| Kode                    | Makna                                                                    | Sumber kolom                        |
| ----------------------- | ------------------------------------------------------------------------ | ----------------------------------- |
| `billing_state` 0/1/2/3 | active / low / grace / suspended                                         | `tbl_merchants.billing_state`       |
| `payment_status`        | pending, waiting_verification, paid, expired, failed, rejected, verified | `tbl_topup_invoices.payment_status` |
| `order_status` 0/1/2/9  | pending / sync_payment / completed / void                                | `tbl_orders.status`                 |
| `sync_status` 0/1/2     | local / synced / conflict                                                | `tbl_orders.sync_status`            |
| `notification_type`     | broadcast / zero_token / topup_confirmation                              | `tbl_inboxes.notification_type`     |

Klien menerjemahkan kode → label; server TIDAK mengirim teks tampilan.

## 6. Aturan validasi (server)

- `POST /admin/merchants/{id}/tokens`: `amount` integer ≠ 0; `note` non-kosong ≤ 200 char; `reference` ≤ 100.
- `POST/PUT /admin/packages`: `code` unik `[A-Z0-9_-]{2,50}`, `tokens` > 0, `price` ≥ 0.
- `POST /admin/notifications/broadcast`: `title` ≤ 200, `message` wajib ≤ 5000.

## 7. Checklist tandatangan

- [ ] Setiap endpoint punya contoh request + response.
- [ ] Auth matrix menolak token non-admin (selain role 1).
- [ ] Migrasi `tbl_inboxes.notification_type` dibuat & belum dijalankan.
- [ ] Uang integer/string dikonfirmasi; enum lengkap.
- [ ] Endpoint lama (`topup/invoices/:id/verify`) tidak pecah untuk klien mobile.
