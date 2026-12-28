-- ======================================================================
-- Sanadiq POS — MySQL 8.4+ Schema (corrected)
-- Perbaikan dari db_schema.original.sql:
--   1. Urutan CREATE TABLE mengikuti dependensi FK (settings & outlets lebih dulu).
--   2. token_balance di tbl_merchants SIGNED (grace/suspended butuh negatif).
--   3. Kolom hilang ditambahkan: sku, receipt_no, closing_no, device_id, outlet_code.
--   4. created_at tidak lagi memakai ON UPDATE CURRENT_TIMESTAMP.
--   5. FK yang mustahil (DEFAULT 0 / NOT NULL + SET NULL) diperbaiki.
--   6. Index didefinisikan inline agar file idempotent (bisa dijalankan ulang).
--   7. Seed user dipindah ke backend (butuh bcrypt hash yang valid).
-- ======================================================================

SET NAMES utf8mb4;
SET FOREIGN_KEY_CHECKS = 0;

-- ----------------------------------------------------------------------
-- 1. MASTER GLOBAL
-- ----------------------------------------------------------------------

CREATE TABLE IF NOT EXISTS `tbl_roles` (
    `id` INT NOT NULL AUTO_INCREMENT PRIMARY KEY,
    `role_name` VARCHAR(100) NOT NULL UNIQUE,
    `description` VARCHAR(255) NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;

CREATE TABLE IF NOT EXISTS `tbl_merchants` (
    `id` INT NOT NULL AUTO_INCREMENT PRIMARY KEY,
    `name` VARCHAR(100) NOT NULL,
    `description` VARCHAR(255) NULL,
    `code` VARCHAR(50) NOT NULL UNIQUE COMMENT '4 huruf kapital, mis. KPKN',
    `logo` VARCHAR(255) NULL,
    `token_balance` INT SIGNED NOT NULL DEFAULT 0 COMMENT 'Saldo token pusat. SIGNED: boleh negatif (grace/suspended)',
    `token_debt_limit` INT NOT NULL DEFAULT 100 COMMENT 'Batas utang. Suspended jika token_balance < -token_debt_limit',
    `low_token_threshold` INT NOT NULL DEFAULT 50 COMMENT 'Batas saldo untuk status low (Amber)',
    `address` TEXT NULL,
    `city` VARCHAR(100) NULL,
    `province` VARCHAR(100) NULL,
    `timezone` VARCHAR(64) NOT NULL DEFAULT 'Asia/Jakarta' COMMENT 'IANA zone gerai, mis. Asia/Jakarta, Asia/Makassar, Asia/Jayapura',
    `zip_code` VARCHAR(20) NULL,
    `phone` VARCHAR(20) NULL,
    `email` VARCHAR(100) NULL,
    `website` VARCHAR(100) NULL,
    `npwp` VARCHAR(50) NULL COMMENT 'NPWP gerai — tampil di struk bila diaktifkan',
    `billing_address` TEXT NULL,
    `billing_city` VARCHAR(100) NULL,
    `billing_province` VARCHAR(100) NULL,
    `billing_zip_code` VARCHAR(20) NULL,
    `billing_phone` VARCHAR(20) NULL,
    `billing_email` VARCHAR(100) NULL,
    `billing_tax_id` VARCHAR(50) NULL,
    `billing_state` TINYINT NOT NULL DEFAULT 0 COMMENT '0=active, 1=low, 2=grace, 3=suspended',
    `receipt_template` JSON NULL COMMENT 'Template struk thermal JSON (tersimpan server, sinkron lintas perangkat)',
    `merchants_qr` VARCHAR(255) NULL,
    `status` TINYINT(1) NOT NULL DEFAULT 1 COMMENT '1=active, 0=inactive',
    `last_billed_at` DATETIME NULL,
    `created_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    `updated_at` TIMESTAMP NULL DEFAULT NULL ON UPDATE CURRENT_TIMESTAMP
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;

CREATE TABLE IF NOT EXISTS `tbl_settings` (
    `id` INT NOT NULL AUTO_INCREMENT PRIMARY KEY,
    `feature_key` VARCHAR(100) NOT NULL UNIQUE COMMENT 'UPPER_SNAKE_CASE, mis. INVENTORY_MGMT',
    `name` VARCHAR(200) NOT NULL,
    `cost` INT NOT NULL DEFAULT 1 COMMENT 'Token per order sukses saat fitur aktif',
    `description` LONGTEXT NOT NULL,
    `is_active` TINYINT(1) NOT NULL DEFAULT 1
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;

CREATE TABLE IF NOT EXISTS `tbl_merchant_settings` (
    `merchant_id` INT NOT NULL,
    `setting_id` INT NOT NULL,
    `value` TINYINT NOT NULL DEFAULT 0 COMMENT '0=nonaktif, 1=aktif',
    `fee_per_order` INT NOT NULL DEFAULT 0 COMMENT 'Token tambahan per order sukses',
    `activated_by` INT NULL,
    `activated_at` DATETIME NULL,
    `deactivated_at` DATETIME NULL,
    `reactivated_at` DATETIME NULL,
    PRIMARY KEY (`merchant_id`, `setting_id`),
    FOREIGN KEY (`merchant_id`) REFERENCES `tbl_merchants`(`id`) ON DELETE CASCADE ON UPDATE CASCADE,
    FOREIGN KEY (`setting_id`) REFERENCES `tbl_settings`(`id`) ON DELETE CASCADE ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;

CREATE TABLE IF NOT EXISTS `tbl_users` (
    `id` INT NOT NULL AUTO_INCREMENT PRIMARY KEY,
    `merchant_id` INT NULL DEFAULT NULL COMMENT 'NULL untuk Super Admin',
    `name` VARCHAR(255) NOT NULL,
    `email` VARCHAR(100) NOT NULL UNIQUE,
    `password` VARCHAR(255) NOT NULL,
    `role_id` INT NOT NULL,
    `status` INT NOT NULL DEFAULT 1 COMMENT '1=active, 0=inactive',
    `refresh_token_hash` VARCHAR(255) NULL COMMENT 'SHA-256 hash, bukan token mentah',
    `token_expired_at` DATETIME NULL,
    `user_image` VARCHAR(255) DEFAULT NULL,
    `created_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    `updated_at` TIMESTAMP NULL DEFAULT NULL ON UPDATE CURRENT_TIMESTAMP,
    `updated_user_id` INT NOT NULL DEFAULT 0,
    FOREIGN KEY (`role_id`) REFERENCES `tbl_roles`(`id`),
    FOREIGN KEY (`merchant_id`) REFERENCES `tbl_merchants`(`id`) ON DELETE CASCADE ON UPDATE CASCADE,
    INDEX `idx_users_merchant` (`merchant_id`, `role_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;

CREATE TABLE IF NOT EXISTS `tbl_password_resets` (
    `id` INT NOT NULL AUTO_INCREMENT PRIMARY KEY,
    `user_id` INT NOT NULL,
    `email` VARCHAR(100) NOT NULL,
    `token_hash` CHAR(64) NOT NULL COMMENT 'SHA-256 hex dari token mentah',
    `expires_at` DATETIME NOT NULL,
    `used_at` DATETIME NULL DEFAULT NULL,
    `created_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    UNIQUE KEY `uq_pr_token` (`token_hash`),
    INDEX `idx_pr_user` (`user_id`, `used_at`),
    FOREIGN KEY (`user_id`) REFERENCES `tbl_users`(`id`) ON DELETE CASCADE ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;

CREATE TABLE IF NOT EXISTS `tbl_mail_queue` (
    `id` INT NOT NULL AUTO_INCREMENT PRIMARY KEY,
    `to_email` VARCHAR(150) NOT NULL,
    `to_name` VARCHAR(150) NULL DEFAULT NULL,
    `subject` VARCHAR(255) NOT NULL,
    `body` MEDIUMTEXT NOT NULL,
    `status` VARCHAR(16) NOT NULL DEFAULT 'pending' COMMENT 'pending|sent|failed',
    `attempts` INT NOT NULL DEFAULT 0,
    `last_error` TEXT NULL,
    `scheduled_at` DATETIME NOT NULL,
    `sent_at` DATETIME NULL DEFAULT NULL,
    `created_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    `updated_at` TIMESTAMP NULL DEFAULT NULL ON UPDATE CURRENT_TIMESTAMP,
    INDEX `idx_queue_status` (`status`, `scheduled_at`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;

CREATE TABLE IF NOT EXISTS `tbl_permissions` (
    `id` INT NOT NULL AUTO_INCREMENT PRIMARY KEY,
    `feature` VARCHAR(100) NOT NULL,
    `capability` VARCHAR(100) NOT NULL,
    UNIQUE KEY `uq_permissions` (`feature`, `capability`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;

CREATE TABLE IF NOT EXISTS `tbl_user_permissions` (
    `user_id` INT NOT NULL,
    `permission_id` INT NOT NULL,
    PRIMARY KEY (`user_id`, `permission_id`),
    FOREIGN KEY (`user_id`) REFERENCES `tbl_users`(`id`) ON DELETE CASCADE,
    FOREIGN KEY (`permission_id`) REFERENCES `tbl_permissions`(`id`) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;

-- ----------------------------------------------------------------------
-- 2. TENANT OPERASIONAL
-- ----------------------------------------------------------------------

CREATE TABLE IF NOT EXISTS `tbl_outlets` (
    `id` INT NOT NULL AUTO_INCREMENT PRIMARY KEY,
    `merchant_id` INT NOT NULL,
    `outlet_code` VARCHAR(50) NOT NULL COMMENT '{MC}-OUT-{SEQ_2}',
    `nama_outlet` VARCHAR(100) NOT NULL,
    `alamat` TEXT,
    `slug` VARCHAR(255) NOT NULL,
    `hash` VARCHAR(255) NOT NULL,
    `qr` VARCHAR(255) DEFAULT NULL,
    `is_active` TINYINT(1) DEFAULT 1,
    `created_by` INT NULL DEFAULT NULL,
    `created_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    `updated_by` INT NULL,
    `updated_at` TIMESTAMP NULL DEFAULT NULL ON UPDATE CURRENT_TIMESTAMP,
    UNIQUE KEY `uq_outlet_code` (`merchant_id`, `outlet_code`),
    FOREIGN KEY (`merchant_id`) REFERENCES `tbl_merchants`(`id`) ON DELETE CASCADE ON UPDATE CASCADE,
    FOREIGN KEY (`created_by`) REFERENCES `tbl_users`(`id`) ON DELETE SET NULL ON UPDATE CASCADE,
    FOREIGN KEY (`updated_by`) REFERENCES `tbl_users`(`id`) ON DELETE SET NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;

CREATE TABLE IF NOT EXISTS `tbl_devices` (
    `id` INT NOT NULL AUTO_INCREMENT PRIMARY KEY,
    `merchant_id` INT NOT NULL,
    `outlet_id` INT NOT NULL,
    `device_code` VARCHAR(10) NOT NULL COMMENT 'D1, D2, ...',
    `device_name` VARCHAR(100) NOT NULL,
    `last_sequence` INT NOT NULL DEFAULT 0,
    `is_active` TINYINT(1) DEFAULT 1,
    `created_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (`merchant_id`) REFERENCES `tbl_merchants`(`id`) ON DELETE CASCADE,
    FOREIGN KEY (`outlet_id`) REFERENCES `tbl_outlets`(`id`) ON DELETE CASCADE,
    UNIQUE KEY `uq_device_outlet` (`outlet_id`, `device_code`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;

CREATE TABLE IF NOT EXISTS `tbl_user_outlets` (
    `id` INT NOT NULL AUTO_INCREMENT PRIMARY KEY,
    `merchant_id` INT NOT NULL,
    `user_id` INT NOT NULL,
    `outlet_id` INT NOT NULL,
    `is_primary` TINYINT(1) DEFAULT 0,
    `created_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    UNIQUE KEY `uq_user_outlet` (`user_id`, `outlet_id`),
    FOREIGN KEY (`user_id`) REFERENCES `tbl_users`(`id`) ON DELETE CASCADE,
    FOREIGN KEY (`outlet_id`) REFERENCES `tbl_outlets`(`id`) ON DELETE CASCADE,
    FOREIGN KEY (`merchant_id`) REFERENCES `tbl_merchants`(`id`) ON DELETE CASCADE ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;

CREATE TABLE IF NOT EXISTS `tbl_inboxes` (
    `id` INT NOT NULL AUTO_INCREMENT PRIMARY KEY,
    `merchant_id` INT NULL,
    `from_user_id` INT NULL DEFAULT NULL COMMENT 'NULL = sistem',
    `to_user_id` INT NOT NULL,
    `title` VARCHAR(200) NULL,
    `message` TEXT NOT NULL,
    `status` INT(1) NOT NULL DEFAULT 0 COMMENT '0=unread, 1=read',
    `created_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    `updated_at` TIMESTAMP NULL DEFAULT NULL ON UPDATE CURRENT_TIMESTAMP,
    FOREIGN KEY (`from_user_id`) REFERENCES `tbl_users`(`id`) ON DELETE SET NULL,
    FOREIGN KEY (`to_user_id`) REFERENCES `tbl_users`(`id`) ON DELETE CASCADE,
    FOREIGN KEY (`merchant_id`) REFERENCES `tbl_merchants`(`id`) ON DELETE CASCADE,
    INDEX `idx_inbox_user` (`to_user_id`, `status`, `created_at`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;

CREATE TABLE IF NOT EXISTS `tbl_topup_invoices` (
    `id` INT NOT NULL AUTO_INCREMENT PRIMARY KEY,
    `merchant_id` INT NULL DEFAULT NULL,
    `user_id` INT NOT NULL,
    `order_id` VARCHAR(100) NOT NULL UNIQUE COMMENT 'SNDQ-{MC}-TOP-{YYMMDD}-{RAND_4}',
    `amount_paid` DECIMAL(12,2) NOT NULL COMMENT 'Nominal pokok (harga paket)',
    `unique_code` SMALLINT UNSIGNED NOT NULL DEFAULT 0 COMMENT '3 digit kode unik transfer',
    `transfer_total` DECIMAL(12,2) NOT NULL DEFAULT 0 COMMENT 'amount_paid + unique_code',
    `tokens_rewarded` INT NOT NULL,
    `payment_status` ENUM('pending','waiting_verification','paid','expired','failed','rejected','verified') NOT NULL DEFAULT 'pending',
    `is_verified` TINYINT(1) NOT NULL DEFAULT 0 COMMENT '0=belum diproses, 1=sudah',
    `payment_method` VARCHAR(50) DEFAULT NULL COMMENT 'BCA, MANDIRI, BRI',
    `bank_account_no` VARCHAR(50) DEFAULT NULL,
    `bank_account_name` VARCHAR(150) DEFAULT NULL,
    `sender_name` VARCHAR(150) DEFAULT NULL COMMENT 'Nama pemilik rekening pengirim (opsional)',
    `proof_image` VARCHAR(255) DEFAULT NULL,
    `proof_uploaded_at` TIMESTAMP NULL,
    `telegram_sent_at` TIMESTAMP NULL,
    `telegram_message_id` BIGINT NULL,
    `expires_at` TIMESTAMP NULL COMMENT 'Batas waktu pembayaran',
    `rejected_at` TIMESTAMP NULL,
    `reject_reason` VARCHAR(255) NULL,
    `notes` TEXT DEFAULT NULL,
    `payment_gateway` VARCHAR(50) DEFAULT NULL,
    `raw_response` JSON NULL,
    `created_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    `uploaded_at` TIMESTAMP NULL COMMENT 'Waktu owner mengunggah bukti transfer',
    `verified_at` TIMESTAMP NULL,
    `verified_by` INT NULL COMMENT 'ID Super Admin yang memverifikasi',
    FOREIGN KEY (`user_id`) REFERENCES `tbl_users`(`id`) ON DELETE CASCADE ON UPDATE CASCADE,
    FOREIGN KEY (`merchant_id`) REFERENCES `tbl_merchants`(`id`) ON DELETE CASCADE ON UPDATE CASCADE,
    FOREIGN KEY (`verified_by`) REFERENCES `tbl_users`(`id`) ON DELETE SET NULL ON UPDATE CASCADE,
    INDEX `idx_topup_merchant` (`merchant_id`, `payment_status`),
    INDEX `idx_topup_status` (`payment_status`, `created_at`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;

-- Paket token yang ditawarkan (dikelola Super Admin).
CREATE TABLE IF NOT EXISTS `tbl_topup_packages` (
    `id` INT NOT NULL AUTO_INCREMENT PRIMARY KEY,
    `code` VARCHAR(50) NOT NULL UNIQUE COMMENT 'STARTER, UMKM, PRO, ENTERPRISE',
    `name` VARCHAR(100) NOT NULL,
    `tokens` INT NOT NULL,
    `price_before` DECIMAL(12,2) NULL COMMENT 'Harga coret (opsional)',
    `price` DECIMAL(12,2) NOT NULL,
    `discount_pct` INT(3) NULL DEFAULT 0 COMMENT 'Persentase diskon (opsional)',
    `badge` VARCHAR(50) NULL COMMENT 'Paling Populer, Hemat 20%, dll',
    `is_popular` TINYINT(1) NOT NULL DEFAULT 0,
    `is_active` TINYINT(1) NOT NULL DEFAULT 1,
    `sort_order` INT NOT NULL DEFAULT 0,
    `created_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;

INSERT INTO `tbl_topup_packages` (`code`, `name`, `tokens`, `price`, `price_before`, `discount_pct`, `badge`, `is_popular`, `sort_order`) VALUES
('STARTER', 'Paket Starter',  20000,  100000.00, 100000.00, 0, 'Standard',  0, 1),
('UMKM', 'UMKM Favorit', 50000, 250000.00, 250000.00, 0, 'Paling Populer',1, 2),
('PRO','Paket Pro Merchant', 100000, 400000.00, 500000, 20, 'Hemat 20%', 0, 3),
('ENTERPRISE', 'Paket Enterprise', 200000, 700000.00, 1000000.00, 30, 'Hemat 30%', 0, 4)
ON DUPLICATE KEY UPDATE `name` = VALUES(`name`), `tokens` = VALUES(`tokens`), `price` = VALUES(`price`);

CREATE TABLE IF NOT EXISTS `tbl_logs` (
    `id` INT NOT NULL AUTO_INCREMENT PRIMARY KEY,
    `merchant_id` INT NULL DEFAULT NULL COMMENT 'NULL untuk aksi global Super Admin',
    `user_id` INT NOT NULL,
    `type` VARCHAR(50) NOT NULL COMMENT 'topup, feature_activation, batch_order_deduction, adjustment',
    `description` MEDIUMTEXT NOT NULL,
    `amount` INT NOT NULL COMMENT 'Positif = tambah, negatif = potong',
    `order_count` INT NOT NULL DEFAULT 0,
    `balance_before` INT NOT NULL,
    `balance_after` INT NOT NULL,
    `reference_id` VARCHAR(100) NULL,
    `created_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (`user_id`) REFERENCES `tbl_users`(`id`) ON DELETE CASCADE ON UPDATE CASCADE,
    FOREIGN KEY (`merchant_id`) REFERENCES `tbl_merchants`(`id`) ON DELETE CASCADE ON UPDATE CASCADE,
    INDEX `idx_logs_merchant_type` (`merchant_id`, `type`, `created_at`),
    INDEX `idx_logs_created_at` (`created_at`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;

-- ----------------------------------------------------------------------
-- 3. KATALOG & INVENTORI
-- ----------------------------------------------------------------------

CREATE TABLE IF NOT EXISTS `tbl_categories` (
    `id` INT NOT NULL AUTO_INCREMENT PRIMARY KEY,
    `merchant_id` INT NOT NULL,
    `category_name` VARCHAR(100) NOT NULL,
    `category_type` VARCHAR(50) NOT NULL DEFAULT 'product' COMMENT 'product | inventory',
    `slug` VARCHAR(150),
    `created_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    `updated_at` TIMESTAMP NULL DEFAULT NULL ON UPDATE CURRENT_TIMESTAMP,
    `deleted_at` TIMESTAMP NULL DEFAULT NULL,
    UNIQUE KEY `uq_category` (`merchant_id`, `category_name`, `category_type`),
    FOREIGN KEY (`merchant_id`) REFERENCES `tbl_merchants`(`id`) ON DELETE CASCADE ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;

CREATE TABLE IF NOT EXISTS `tbl_inventories` (
    `id` INT NOT NULL AUTO_INCREMENT PRIMARY KEY,
    `merchant_id` INT NOT NULL,
    `category_id` INT NULL,
    `sku` VARCHAR(50) NULL COMMENT '{MC}-INV-{CAT_3}-{SEQ_4}',
    `nama_item` VARCHAR(255) NOT NULL,
    `satuan` VARCHAR(50) NOT NULL,
    `foto` VARCHAR(255) DEFAULT NULL,
    `slug` VARCHAR(255) NOT NULL,
    `hash` VARCHAR(255) NOT NULL,
    `stok_saat_ini` DECIMAL(15,3) NOT NULL DEFAULT 0,
    `min_stok` DECIMAL(15,3) NOT NULL DEFAULT 0,
    `created_by` INT NOT NULL,
    `created_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    `updated_by` INT NULL,
    `updated_at` TIMESTAMP NULL DEFAULT NULL ON UPDATE CURRENT_TIMESTAMP,
    `deleted_at` TIMESTAMP NULL DEFAULT NULL,
    UNIQUE KEY `uniq_merchant_inv_sku` (`merchant_id`, `sku`),
    INDEX `idx_inventories_stok` (`stok_saat_ini`, `min_stok`),
    INDEX `idx_inventories_sync` (`merchant_id`, `updated_at`),
    FOREIGN KEY (`merchant_id`) REFERENCES `tbl_merchants`(`id`) ON DELETE CASCADE ON UPDATE CASCADE,
    FOREIGN KEY (`category_id`) REFERENCES `tbl_categories`(`id`) ON DELETE SET NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;

CREATE TABLE IF NOT EXISTS `tbl_products` (
    `id` INT NOT NULL AUTO_INCREMENT PRIMARY KEY,
    `merchant_id` INT NOT NULL,
    `category_id` INT NULL,
    `sku` VARCHAR(50) NULL COMMENT '{MC}-PRD-{CAT_3}-{SEQ_4}',
    `nama_product` VARCHAR(255) NOT NULL,
    `satuan` VARCHAR(50) NOT NULL,
    `foto` VARCHAR(255) DEFAULT NULL,
    `slug` VARCHAR(255) NOT NULL,
    `hash` VARCHAR(255) NOT NULL,
    `stok_saat_ini` DECIMAL(15,3) NOT NULL DEFAULT 0,
    `min_stok` DECIMAL(15,3) NOT NULL DEFAULT 0,
    `harga` DECIMAL(15,2) NOT NULL DEFAULT 0,
    `varian` VARCHAR(255) DEFAULT NULL,
    `is_active` TINYINT(1) NOT NULL DEFAULT 1,
    `created_by` INT NOT NULL,
    `created_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    `updated_by` INT NULL,
    `updated_at` TIMESTAMP NULL DEFAULT NULL ON UPDATE CURRENT_TIMESTAMP,
    `deleted_at` TIMESTAMP NULL DEFAULT NULL,
    UNIQUE KEY `uniq_merchant_product_varian` (`merchant_id`, `nama_product`, `varian`),
    UNIQUE KEY `uniq_merchant_sku` (`merchant_id`, `sku`),
    INDEX `idx_products_slug` (`slug`),
    INDEX `idx_products_nama` (`nama_product`),
    INDEX `idx_products_stok` (`stok_saat_ini`, `min_stok`),
    INDEX `idx_products_sync` (`merchant_id`, `updated_at`),
    FOREIGN KEY (`merchant_id`) REFERENCES `tbl_merchants`(`id`) ON DELETE CASCADE ON UPDATE CASCADE,
    FOREIGN KEY (`category_id`) REFERENCES `tbl_categories`(`id`) ON DELETE SET NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;

CREATE TABLE IF NOT EXISTS `tbl_product_recipes` (
    `id` INT NOT NULL AUTO_INCREMENT PRIMARY KEY,
    `merchant_id` INT NOT NULL,
    `product_id` INT NOT NULL,
    `harga` DECIMAL(10,2) NULL DEFAULT 0,
    `satuan` VARCHAR(50) NOT NULL,
    `inventory_id` INT NOT NULL,
    `qty_usage` DECIMAL(10,2) NOT NULL,
    `updated_at` TIMESTAMP NULL DEFAULT NULL ON UPDATE CURRENT_TIMESTAMP,
    `deleted_at` TIMESTAMP NULL DEFAULT NULL,
    FOREIGN KEY (`product_id`) REFERENCES `tbl_products`(`id`) ON DELETE CASCADE ON UPDATE CASCADE,
    FOREIGN KEY (`inventory_id`) REFERENCES `tbl_inventories`(`id`) ON DELETE CASCADE ON UPDATE CASCADE,
    FOREIGN KEY (`merchant_id`) REFERENCES `tbl_merchants`(`id`) ON DELETE CASCADE ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;

CREATE TABLE IF NOT EXISTS `tbl_stock_opnames` (
    `id` INT NOT NULL AUTO_INCREMENT PRIMARY KEY,
    `merchant_id` INT NOT NULL,
    `inventory_id` INT NULL,
    `stok_sistem` DECIMAL(15,3) NOT NULL,
    `stok_fisik` DECIMAL(15,3) NOT NULL,
    `selisih` DECIMAL(15,3) NOT NULL,
    `keterangan` TEXT,
    `created_by` INT NULL DEFAULT NULL,
    `created_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    `updated_by` INT NULL,
    `updated_at` TIMESTAMP NULL DEFAULT NULL ON UPDATE CURRENT_TIMESTAMP,
    FOREIGN KEY (`inventory_id`) REFERENCES `tbl_inventories`(`id`) ON DELETE SET NULL ON UPDATE CASCADE,
    FOREIGN KEY (`created_by`) REFERENCES `tbl_users`(`id`) ON DELETE SET NULL ON UPDATE CASCADE,
    FOREIGN KEY (`updated_by`) REFERENCES `tbl_users`(`id`) ON DELETE SET NULL ON UPDATE CASCADE,
    FOREIGN KEY (`merchant_id`) REFERENCES `tbl_merchants`(`id`) ON DELETE CASCADE ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;

CREATE TABLE IF NOT EXISTS `tbl_stock_mutations` (
    `id` BIGINT NOT NULL AUTO_INCREMENT PRIMARY KEY,
    `merchant_id` INT NOT NULL,
    `outlet_id` INT NOT NULL,
    `inventory_id` INT DEFAULT NULL,
    `product_id` INT DEFAULT NULL,
    `type` TINYINT COMMENT '0=IN, 1=OUT, 2=ADJUSTMENT',
    `source` TINYINT COMMENT '1=sales, 2=purchase, 3=opname, 4=waste',
    `reference_id` INT NOT NULL,
    `qty` DECIMAL(15,3) NOT NULL,
    `balance_after` DECIMAL(15,3) NOT NULL,
    `created_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (`inventory_id`) REFERENCES `tbl_inventories`(`id`) ON DELETE SET NULL ON UPDATE CASCADE,
    FOREIGN KEY (`product_id`) REFERENCES `tbl_products`(`id`) ON DELETE SET NULL ON UPDATE CASCADE,
    FOREIGN KEY (`merchant_id`) REFERENCES `tbl_merchants`(`id`) ON DELETE CASCADE ON UPDATE CASCADE,
    FOREIGN KEY (`outlet_id`) REFERENCES `tbl_outlets`(`id`) ON DELETE CASCADE ON UPDATE CASCADE,
    INDEX `idx_inventory_history` (`inventory_id`, `created_at`),
    INDEX `idx_product_history` (`product_id`, `created_at`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;

CREATE TABLE IF NOT EXISTS `tbl_stock_transfers` (
    `id` INT NOT NULL AUTO_INCREMENT PRIMARY KEY,
    `merchant_id` INT NOT NULL,
    `transfer_no` VARCHAR(50) NOT NULL UNIQUE COMMENT '{MC}-TRF-{YYMM}-{SEQ_4}',
    `from_outlet_id` INT NOT NULL,
    `to_outlet_id` INT NOT NULL,
    `status` TINYINT(1) DEFAULT 0 COMMENT '0=Pending, 1=In Transit, 2=Received, 9=Rejected',
    `total_items` INT DEFAULT 0,
    `created_by` INT NOT NULL,
    `received_by` INT NULL,
    `created_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    `received_at` TIMESTAMP NULL,
    FOREIGN KEY (`merchant_id`) REFERENCES `tbl_merchants`(`id`) ON DELETE CASCADE ON UPDATE CASCADE,
    FOREIGN KEY (`from_outlet_id`) REFERENCES `tbl_outlets`(`id`) ON DELETE CASCADE ON UPDATE CASCADE,
    FOREIGN KEY (`to_outlet_id`) REFERENCES `tbl_outlets`(`id`) ON DELETE CASCADE ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;

CREATE TABLE IF NOT EXISTS `tbl_stock_transfer_details` (
    `id` INT NOT NULL AUTO_INCREMENT PRIMARY KEY,
    `merchant_id` INT NOT NULL,
    `transfer_id` INT NOT NULL,
    `inventory_id` INT NOT NULL,
    `qty_sent` DECIMAL(15,3) NOT NULL,
    `qty_received` DECIMAL(15,3) DEFAULT 0,
    `notes` TEXT,
    FOREIGN KEY (`merchant_id`) REFERENCES `tbl_merchants`(`id`) ON DELETE CASCADE ON UPDATE CASCADE,
    FOREIGN KEY (`inventory_id`) REFERENCES `tbl_inventories`(`id`) ON DELETE CASCADE ON UPDATE CASCADE,
    FOREIGN KEY (`transfer_id`) REFERENCES `tbl_stock_transfers`(`id`) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;

CREATE TABLE IF NOT EXISTS `tbl_stock_receipts` (
    `id` INT NOT NULL AUTO_INCREMENT PRIMARY KEY,
    `merchant_id` INT NOT NULL,
    `receipt_no` VARCHAR(50) NOT NULL UNIQUE COMMENT '{MC}-RCV-{YYMM}-{SEQ_4}',
    `tanggal` DATE NOT NULL,
    `keterangan` TEXT,
    `hash` VARCHAR(255) NULL,
    `status` TINYINT NOT NULL DEFAULT 0 COMMENT '0=draft, 1=posted, 2=cancelled',
    `created_by` INT NOT NULL,
    `created_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    `posted_by` INT NULL DEFAULT NULL,
    `posted_at` TIMESTAMP NULL DEFAULT NULL,
    FOREIGN KEY (`created_by`) REFERENCES `tbl_users`(`id`) ON DELETE CASCADE ON UPDATE CASCADE,
    FOREIGN KEY (`posted_by`) REFERENCES `tbl_users`(`id`) ON DELETE SET NULL ON UPDATE CASCADE,
    FOREIGN KEY (`merchant_id`) REFERENCES `tbl_merchants`(`id`) ON DELETE CASCADE ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;

CREATE TABLE IF NOT EXISTS `tbl_stock_receipt_items` (
    `id` INT NOT NULL AUTO_INCREMENT PRIMARY KEY,
    `merchant_id` INT NOT NULL,
    `receipt_id` INT NOT NULL,
    `inventory_id` INT NULL DEFAULT NULL,
    `product_id` INT NULL DEFAULT NULL,
    `qty` DECIMAL(15,3) NOT NULL,
    FOREIGN KEY (`merchant_id`) REFERENCES `tbl_merchants`(`id`) ON DELETE CASCADE ON UPDATE CASCADE,
    FOREIGN KEY (`inventory_id`) REFERENCES `tbl_inventories`(`id`) ON DELETE CASCADE ON UPDATE CASCADE,
    FOREIGN KEY (`product_id`) REFERENCES `tbl_products`(`id`) ON DELETE CASCADE ON UPDATE CASCADE,
    FOREIGN KEY (`receipt_id`) REFERENCES `tbl_stock_receipts`(`id`) ON DELETE CASCADE ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;

-- ----------------------------------------------------------------------
-- 4. TRANSAKSIONAL
-- ----------------------------------------------------------------------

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

CREATE TABLE IF NOT EXISTS `tbl_orders` (
    `order_id` INT NOT NULL AUTO_INCREMENT PRIMARY KEY,
    `merchant_id` INT NOT NULL,
    `outlet_id` INT NULL DEFAULT NULL,
    `device_id` INT NULL DEFAULT NULL,
    `closing_id` INT NULL DEFAULT NULL,
    `client_uuid` VARCHAR(255) NOT NULL,
    `order_no` VARCHAR(50) NOT NULL UNIQUE,
    `tgl_order` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    `hash` VARCHAR(255) DEFAULT NULL,
    `qr` VARCHAR(255) DEFAULT NULL,
    `sub_total` DECIMAL(15,2) NOT NULL DEFAULT 0,
    `discount_pct` INT(3) NULL DEFAULT 0,
    `discount` DECIMAL(15,2) NOT NULL DEFAULT 0,
    `vat` DECIMAL(15,2) NOT NULL DEFAULT 0,
    `total` DECIMAL(15,2) NOT NULL DEFAULT 0,
    `pembayaran_via` VARCHAR(255) DEFAULT NULL,
    `status` TINYINT(1) NOT NULL DEFAULT 0 COMMENT '0=Pending, 1=Sinkronisasi Pembayaran, 2=Selesai, 9=Dibatalkan',
    `jumlah_item` INT NOT NULL DEFAULT 0,
    `sumber` VARCHAR(255) DEFAULT NULL COMMENT 'Offline, Online, GoFood, ...',
    `queue_number` INT(4) NULL DEFAULT 0,
    `customer_name` VARCHAR(255) DEFAULT NULL,
    `sync_status` TINYINT(1) NOT NULL DEFAULT 0 COMMENT '0=local, 1=Synced, 2=Conflict',
    `created_by` INT NOT NULL,
    `created_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    `updated_at` TIMESTAMP NULL DEFAULT NULL ON UPDATE CURRENT_TIMESTAMP,
    `platform` VARCHAR(255) DEFAULT NULL,
    UNIQUE KEY `uq_client_uuid` (`client_uuid`),
    INDEX `idx_sync_status` (`sync_status`, `created_at`),
    INDEX `idx_orders_billing` (`merchant_id`, `status`, `sync_status`),
    INDEX `idx_orders_tgl_order` (`tgl_order`),
    INDEX `idx_orders_status_sumber` (`status`, `sumber`),
    INDEX `idx_orders_pembayaran_via` (`pembayaran_via`),
    FOREIGN KEY (`merchant_id`) REFERENCES `tbl_merchants`(`id`) ON DELETE CASCADE,
    CONSTRAINT `fk_order_user` FOREIGN KEY (`created_by`) REFERENCES `tbl_users`(`id`) ON DELETE RESTRICT,
    CONSTRAINT `fk_order_outlet` FOREIGN KEY (`outlet_id`) REFERENCES `tbl_outlets`(`id`) ON DELETE SET NULL,
    CONSTRAINT `fk_order_device` FOREIGN KEY (`device_id`) REFERENCES `tbl_devices`(`id`) ON DELETE SET NULL,
    CONSTRAINT `fk_order_closing` FOREIGN KEY (`closing_id`) REFERENCES `tbl_closings`(`id`) ON DELETE SET NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;

CREATE TABLE IF NOT EXISTS `tbl_order_details` (
    `id_detail` INT NOT NULL AUTO_INCREMENT PRIMARY KEY,
    `id_order` INT NOT NULL,
    `product_id` INT NOT NULL DEFAULT 0,
    `nama_product` VARCHAR(255) DEFAULT NULL,
    `qty` INT NOT NULL DEFAULT 0,
    `harga` DECIMAL(15,2) NOT NULL DEFAULT 0,
    `sub_total` DECIMAL(15,2) NOT NULL DEFAULT 0,
    `discount_pct` TINYINT(3) NULL DEFAULT 0,
    `discount` DECIMAL(15,2) NOT NULL DEFAULT 0,
    `total_details` DECIMAL(15,2) NOT NULL DEFAULT 0,
    `is_void` TINYINT(1) DEFAULT 0,
    `keterangan` VARCHAR(255) DEFAULT NULL,
    CONSTRAINT `fk_detail_order` FOREIGN KEY (`id_order`) REFERENCES `tbl_orders`(`order_id`) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;

CREATE TABLE IF NOT EXISTS `tbl_order_billings` (
    `id` BIGINT NOT NULL AUTO_INCREMENT PRIMARY KEY,
    `merchant_id` INT NOT NULL,
    `order_id` INT NOT NULL,
    `base_tokens` INT NOT NULL,
    `feature_tokens` INT NOT NULL DEFAULT 0,
    `total_tokens` INT NOT NULL,
    `log_id` INT NULL,
    `billed_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    UNIQUE KEY `uq_billing_order` (`order_id`),
    INDEX `idx_billing_merchant` (`merchant_id`, `billed_at`),
    FOREIGN KEY (`merchant_id`) REFERENCES `tbl_merchants`(`id`) ON DELETE CASCADE ON UPDATE CASCADE,
    FOREIGN KEY (`order_id`) REFERENCES `tbl_orders`(`order_id`) ON DELETE RESTRICT ON UPDATE CASCADE,
    FOREIGN KEY (`log_id`) REFERENCES `tbl_logs`(`id`) ON DELETE SET NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;

SET FOREIGN_KEY_CHECKS = 1;

-- ----------------------------------------------------------------------
-- 5. VIEWS
-- ----------------------------------------------------------------------

CREATE OR REPLACE VIEW `view_product_categories` AS
SELECT
    c.id AS cat_id,
    c.category_name,
    c.slug AS category_slug,
    p.*
FROM tbl_products p
JOIN tbl_categories c ON p.category_id = c.id
WHERE c.category_type = 'product';

CREATE OR REPLACE VIEW `view_search_orders` AS
SELECT
    a.order_id, a.merchant_id, a.order_no, a.tgl_order, a.hash,
    a.sub_total AS sub_grand_total, a.vat, a.total, a.pembayaran_via,
    a.status AS order_status, a.sumber, a.customer_name, a.closing_id,
    b.id_detail, b.product_id, b.nama_product, b.qty, b.sub_total, b.discount, b.total_details,
    d.name AS cashier_name, e.nama_outlet
FROM tbl_orders a
JOIN tbl_order_details b ON a.order_id = b.id_order
LEFT JOIN tbl_products c ON b.product_id = c.id
JOIN tbl_users d ON a.created_by = d.id
LEFT JOIN tbl_outlets e ON a.outlet_id = e.id;

CREATE OR REPLACE VIEW `view_user_outlets` AS
SELECT
    u.id AS user_id, u.email, u.name, u.user_image, u.status, u.role_id,
    r.role_name, o.id AS outlet_id, o.nama_outlet, o.alamat
FROM tbl_outlets o
JOIN tbl_user_outlets uo ON uo.outlet_id = o.id
JOIN tbl_users u ON u.id = uo.user_id
JOIN tbl_roles r ON r.id = u.role_id
WHERE o.is_active = 1 AND u.status = 1 AND uo.is_primary = 1;

-- ----------------------------------------------------------------------
-- 6. SEED MASTER
-- ----------------------------------------------------------------------

INSERT INTO `tbl_roles` (`id`, `role_name`, `description`) VALUES
(1, 'Super Admin', 'Akses penuh ke semua fitur dan pengaturan sistem'),
(2, 'Owner', 'Akses ke modul merchants, orders, products, inventories, & reports'),
(3, 'Cashier', 'Akses ke modul orders & reports')
ON DUPLICATE KEY UPDATE `role_name` = VALUES(`role_name`);

INSERT INTO `tbl_settings` (`feature_key`, `name`, `cost`, `description`) VALUES
('BASE_TOKEN_PER_ORDER',        'Fungsi Utama Aplikasi POS',   1, 'Fitur inti kasir. Nilai cost dipakai sebagai tarif konversi rupiah ke token pada top-up nominal kustom.'),
('PRODUCTS',        'Manajemen Produk & Kategori', 1, 'Katalog produk, kategori, harga, dan varian.'),
('INVENTORY_MGMT',  'Manajemen Stok',              2, 'Bahan baku, mutasi stok, stock opname, penerimaan barang.'),
('MULTI_OUTLET',    'Multi Outlet',                3, 'Menambah dan mengelola lebih dari satu outlet.'),
('CASHIER_SHIFT',   'Shift Kasir',                 2, 'Buka/tutup shift, rekonsiliasi kas, dan selisih.'),
('USER_MANAGEMENT', 'Manajemen Pengguna',          3, 'Tambah dan kelola akun kasir. Biaya ditagih per order sukses.'),
('RECIPE_BOM',      'Resep / Bill of Materials',   2, 'Konversi pemotongan stok bahan baku saat produk terjual.'),
('PAYMENTS',        'Pembayaran Non-Tunai',        1, 'Pencatatan pembayaran non-tunai (QRIS mandiri merchant, transfer, dan e-wallet).'),
('NOTIFICATIONS',   'Notifikasi & Inbox',          1, 'Push notification dan inbox owner/kasir.'),
('DISCOUNT_MODE',   'Mode Diskon',                 0, 'Aktifkan input persentase diskon per transaksi. Nilai diskon dihitung sub_total * discount_pct dan disimpan di tbl_orders.discount.')
ON DUPLICATE KEY UPDATE `name` = VALUES(`name`), `cost` = VALUES(`cost`), `description` = VALUES(`description`);

INSERT INTO `tbl_permissions` (`feature`, `capability`) VALUES
('outlets','create'),('outlets','read'),('outlets','update'),('outlets','delete'),
('products','create'),('products','read'),('products','update'),('products','delete'),
('inventories','create'),('inventories','read'),('inventories','update'),('inventories','delete'),
('orders','create'),('orders','read'),('orders','void'),
('reports','read'),('tokens','topup'),('settings','activate')
ON DUPLICATE KEY UPDATE `feature` = VALUES(`feature`);
