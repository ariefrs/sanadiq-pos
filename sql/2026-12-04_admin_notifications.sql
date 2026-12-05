-- ======================================================================
-- Sanadiq POS — Migrasi admin: notifikasi bertipe
-- Tanggal: 2026-12-04
-- Menambah kolom notification_type pada tbl_inboxes agar layar admin
-- "Notifications & Merchant Inboxes" dapat mengkategorikan
-- broadcast / zero_token / topup_confirmation.
-- Idempotent (bisa dijalankan ulang).
-- ======================================================================

SET NAMES utf8mb4;

-- Tambah kolom bila belum ada.
SET @col_exists := (
    SELECT COUNT(*) FROM information_schema.COLUMNS
    WHERE TABLE_SCHEMA = DATABASE()
      AND TABLE_NAME = 'tbl_inboxes'
      AND COLUMN_NAME = 'notification_type'
);

SET @ddl := IF(@col_exists = 0,
    'ALTER TABLE `tbl_inboxes` ADD COLUMN `notification_type` VARCHAR(50) NULL COMMENT ''broadcast|zero_token|topup_confirmation'' AFTER `to_user_id`',
    'SELECT 1');

PREPARE stmt FROM @ddl;
EXECUTE stmt;
DEALLOCATE PREPARE stmt;

-- Index (aman bila sudah ada).
SET @idx_exists := (
    SELECT COUNT(*) FROM information_schema.STATISTICS
    WHERE TABLE_SCHEMA = DATABASE()
      AND TABLE_NAME = 'tbl_inboxes'
      AND INDEX_NAME = 'idx_inbox_type'
);

SET @idx := IF(@idx_exists = 0,
    'ALTER TABLE `tbl_inboxes` ADD INDEX `idx_inbox_type` (`notification_type`, `created_at`)',
    'SELECT 1');

PREPARE stmt FROM @idx;
EXECUTE stmt;
DEALLOCATE PREPARE stmt;