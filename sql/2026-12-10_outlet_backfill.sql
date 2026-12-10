-- ======================================================================
-- Sanadiq POS — Backfill outlet_id pada order lama
-- Tanggal: 2026-12-10
-- Mengisi `tbl_orders.outlet_id` yang NULL memakai outlet primer user
-- (tbl_user_outlets), lalu fallback ke outlet aktif pertama merchant.
-- Idempotent: hanya menyentuh baris WHERE outlet_id IS NULL.
-- ======================================================================

SET NAMES utf8mb4;

UPDATE `tbl_orders` o
SET o.`outlet_id` = COALESCE(
    (
        SELECT uo.`outlet_id`
        FROM `tbl_user_outlets` uo
        WHERE uo.`user_id` = o.`created_by`
          AND uo.`merchant_id` = o.`merchant_id`
        ORDER BY uo.`is_primary` DESC, uo.`id` ASC
        LIMIT 1
    ),
    (
        SELECT MIN(ol.`id`)
        FROM `tbl_outlets` ol
        WHERE ol.`merchant_id` = o.`merchant_id`
          AND ol.`is_active` = 1
    )
)
WHERE o.`outlet_id` IS NULL;