-- ======================================================================
-- Sanadiq POS — Migrasi Shift Kasir (tbl_closings)
-- Tanggal: 2026-12-10
-- Memastikan tabel tbl_closings ada di database produksi. Idempotent:
-- CREATE TABLE IF NOT EXISTS aman dijalankan pada DB yang sudah punya tabel.
-- ======================================================================

SET NAMES utf8mb4;
SET FOREIGN_KEY_CHECKS = 0;

CREATE TABLE IF NOT EXISTS `tbl_closings` (
    `id` INT NOT NULL AUTO_INCREMENT PRIMARY KEY,
    `merchant_id` INT NOT NULL,
    `outlet_id` INT NOT NULL,
    `user_id` INT NOT NULL,
    `client_uuid` VARCHAR(100) NOT NULL,
    `closing_no` VARCHAR(50) NOT NULL UNIQUE COMMENT '{MC}-CLS-{YYMMDD}-{OUT_2}-S{SHIFT}',
    `shift_number` TINYINT(1) DEFAULT 1 COMMENT '1, 2, atau 3=Full',
    `opening_cash` DECIMAL(15,2) DEFAULT 0,
    `total_sales_cash` DECIMAL(15,2) DEFAULT 0,
    `total_sales_non_cash` DECIMAL(15,2) DEFAULT 0,
    `actual_cash_on_hand` DECIMAL(15,2) DEFAULT 0,
    `discrepancy` DECIMAL(15,2) DEFAULT 0,
    `is_closing` TINYINT(1) DEFAULT 0 COMMENT '0=open, 1=closed',
    `opened_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    `closed_at` TIMESTAMP NULL,
    `notes` TEXT,
    FOREIGN KEY (`merchant_id`) REFERENCES `tbl_merchants`(`id`) ON DELETE CASCADE ON UPDATE CASCADE,
    FOREIGN KEY (`outlet_id`) REFERENCES `tbl_outlets`(`id`) ON DELETE CASCADE ON UPDATE CASCADE,
    FOREIGN KEY (`user_id`) REFERENCES `tbl_users`(`id`) ON DELETE CASCADE,
    UNIQUE KEY `uq_closings_client_uuid` (`client_uuid`),
    INDEX `idx_closings_active` (`outlet_id`, `user_id`, `is_closing`, `opened_at`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;

SET FOREIGN_KEY_CHECKS = 1;