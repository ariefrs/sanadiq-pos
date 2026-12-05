# Implementation Guide: Sanadiq POS SaaS

## 1. Tech Stack

- **Frontend:** Flutter (Android, iOS, PWA), Riverpod/BLoC, Drift (SQLite), Dio, `connectivity_plus`, `flutter_secure_storage`.
- **Backend:** Node.js (LTS), Fastify, TypeScript, `@fastify/swagger`, `@fastify/swagger-ui`, `@fastify/jwt`, `@fastify/rate-limit`, MySQL/MariaDB.

## 2. Final Corrected MySQL DDL

```sql
CREATE TABLE IF NOT EXISTS `tbl_roles` (
    `id` INT NOT NULL AUTO_INCREMENT PRIMARY KEY,
    `role_name` VARCHAR(100) NOT NULL UNIQUE,
    `description` VARCHAR(255) NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;

CREATE TABLE IF NOT EXISTS `tbl_merchants` (
    `id` INT NOT NULL AUTO_INCREMENT PRIMARY KEY,
    `name` VARCHAR(100) NOT NULL,
    `description` VARCHAR(255) NULL,
    `code` VARCHAR(10) NOT NULL UNIQUE COMMENT '4 Karakter Konsonan unik',
    `logo` VARCHAR(255) NULL,
    `address` TEXT NULL,
    `city` VARCHAR(100) NULL,
    `province` VARCHAR(100) NULL,
    `zip_code` VARCHAR(20) NULL,
    `phone` VARCHAR(20) NULL,
    `email` VARCHAR(100) NULL,
    `website` VARCHAR(100) NULL,
    `billing_address` TEXT NULL,
    `billing_city` VARCHAR(100) NULL,
    `billing_province` VARCHAR(100) NULL,
    `billing_zip_code` VARCHAR(20) NULL,
    `billing_phone` VARCHAR(20) NULL,
    `billing_email` VARCHAR(100) NULL,
    `billing_tax_id` VARCHAR(50) NULL,
    `merchants_qr` VARCHAR(255) NULL,
    `status` TINYINT(1) NOT NULL DEFAULT 1 COMMENT '1=active, 0=inactive',
    `token_balance` INT UNSIGNED NOT NULL DEFAULT 0 COMMENT 'Saldo token pusat merchant',
    `created_at` TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    `updated_at` TIMESTAMP NULL DEFAULT NULL ON UPDATE CURRENT_TIMESTAMP
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;

CREATE TABLE IF NOT EXISTS `tbl_users` (
    `id` INT NOT NULL AUTO_INCREMENT PRIMARY KEY,
    `merchant_id` INT NULL DEFAULT NULL,
    `name` VARCHAR(255) NOT NULL,
    `email` VARCHAR(100) NOT NULL UNIQUE,
    `password` VARCHAR(255) NOT NULL,
    `role_id` INT NOT NULL,
    `status` TINYINT(1) NOT NULL DEFAULT 1,
    `refresh_token_hash` VARCHAR(255) DEFAULT NULL COMMENT 'SHA-256 hash refresh token',
    `token_expired_at` DATETIME DEFAULT NULL,
    `user_image` VARCHAR(255) DEFAULT NULL,
    `created_at` TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    `updated_at` TIMESTAMP NULL DEFAULT NULL ON UPDATE CURRENT_TIMESTAMP,
    `updated_user_id` INT NULL DEFAULT NULL,
    FOREIGN KEY (`role_id`) REFERENCES `tbl_roles`(`id`),
    FOREIGN KEY (`merchant_id`) REFERENCES `tbl_merchants`(`id`) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;

CREATE TABLE IF NOT EXISTS `tbl_outlets` (
    `id` INT NOT NULL AUTO_INCREMENT PRIMARY KEY,
    `merchant_id` INT NOT NULL,
    `outlet_code` VARCHAR(20) NOT NULL COMMENT 'Contoh: KPKN-OUT-01',
    `nama_outlet` VARCHAR(100) NOT NULL,
    `alamat` TEXT,
    `slug` VARCHAR(255) NOT NULL,
    `qr` VARCHAR(255) DEFAULT NULL,
    `is_active` TINYINT(1) DEFAULT 1,
    `created_by` INT NULL,
    `created_at` TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    `updated_by` INT NULL,
    `updated_at` TIMESTAMP NULL DEFAULT NULL ON UPDATE CURRENT_TIMESTAMP,
    UNIQUE KEY `uq_merchant_outlet_code` (`merchant_id`, `outlet_code`),
    FOREIGN KEY (`merchant_id`) REFERENCES `tbl_merchants`(`id`) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;

CREATE TABLE IF NOT EXISTS `tbl_devices` (
    `id` INT NOT NULL AUTO_INCREMENT PRIMARY KEY,
    `merchant_id` INT NOT NULL,
    `outlet_id` INT NOT NULL,
    `device_code` VARCHAR(10) NOT NULL COMMENT 'Contoh: D1, D2',
    `device_name` VARCHAR(100) NOT NULL,
    `last_sequence` INT UNSIGNED NOT NULL DEFAULT 0,
    `is_active` TINYINT(1) DEFAULT 1,
    `created_at` TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    UNIQUE KEY `uq_outlet_device` (`outlet_id`, `device_code`),
    FOREIGN KEY (`merchant_id`) REFERENCES `tbl_merchants`(`id`) ON DELETE CASCADE,
    FOREIGN KEY (`outlet_id`) REFERENCES `tbl_outlets`(`id`) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;

CREATE TABLE IF NOT EXISTS `tbl_settings` (
    `id` INT NOT NULL AUTO_INCREMENT PRIMARY KEY,
    `feature_key` VARCHAR(100) UNIQUE NOT NULL,
    `name` VARCHAR(200) NOT NULL,
    `cost` INT UNSIGNED NOT NULL DEFAULT 1 COMMENT 'Biaya token per order sukses saat fitur aktif',
    `description` LONGTEXT NOT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;

CREATE TABLE IF NOT EXISTS `tbl_merchant_settings` (
    `merchant_id` INT NOT NULL,
    `setting_id` INT NOT NULL,
    `is_active` TINYINT(1) NOT NULL DEFAULT 0,
    `activated_at` DATETIME DEFAULT NULL,
    `deactivated_at` DATETIME DEFAULT NULL,
    PRIMARY KEY (`merchant_id`, `setting_id`),
    FOREIGN KEY (`merchant_id`) REFERENCES `tbl_merchants`(`id`) ON DELETE CASCADE,
    FOREIGN KEY (`setting_id`) REFERENCES `tbl_settings`(`id`) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;

CREATE TABLE IF NOT EXISTS `tbl_topup_invoices` (
    `id` INT NOT NULL AUTO_INCREMENT PRIMARY KEY,
    `merchant_id` INT NOT NULL,
    `user_id` INT NOT NULL,
    `order_id` VARCHAR(100) UNIQUE NOT NULL COMMENT 'Format: SNDQ-{MC}-TOP-{YYMMDD}-{RAND_4}',
    `amount_paid` DECIMAL(12,2) NOT NULL,
    `tokens_rewarded` INT UNSIGNED NOT NULL,
    `payment_status` ENUM('pending', 'paid', 'expired', 'failed') DEFAULT 'pending',
    `is_verified` TINYINT(1) NOT NULL DEFAULT 0 COMMENT 'Idempotent flag: 1=sudah dikreditkan ke token_balance',
    `payment_gateway` VARCHAR(50) DEFAULT NULL,
    `raw_response` JSON NULL,
    `created_at` TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    `verified_at` TIMESTAMP NULL,
    FOREIGN KEY (`merchant_id`) REFERENCES `tbl_merchants`(`id`) ON DELETE CASCADE,
    FOREIGN KEY (`user_id`) REFERENCES `tbl_users`(`id`) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;

CREATE TABLE IF NOT EXISTS `tbl_logs` (
    `id` INT NOT NULL AUTO_INCREMENT PRIMARY KEY,
    `merchant_id` INT NOT NULL,
    `user_id` INT NULL,
    `type` VARCHAR(50) NOT NULL COMMENT 'topup, batch_order_deduction, refund, adjustment',
    `description` MEDIUMTEXT NOT NULL,
    `amount` INT NOT NULL,
    `balance_before` INT UNSIGNED NOT NULL,
    `balance_after` INT UNSIGNED NOT NULL,
    `reference_id` VARCHAR(100) NULL,
    `created_at` TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (`merchant_id`) REFERENCES `tbl_merchants`(`id`) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;

CREATE TABLE IF NOT EXISTS `tbl_categories` (
    `id` INT NOT NULL AUTO_INCREMENT PRIMARY KEY,
    `merchant_id` INT NOT NULL,
    `category_name` VARCHAR(100) NOT NULL,
    `category_type` ENUM('product', 'inventory') NOT NULL DEFAULT 'product',
    `slug` VARCHAR(150),
    `created_at` TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (`merchant_id`) REFERENCES `tbl_merchants`(`id`) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;

CREATE TABLE IF NOT EXISTS `tbl_inventories` (
    `id` INT NOT NULL AUTO_INCREMENT PRIMARY KEY,
    `merchant_id` INT NOT NULL,
    `category_id` INT NULL,
    `sku` VARCHAR(50) NOT NULL,
    `nama_item` VARCHAR(255) NOT NULL,
    `satuan` VARCHAR(50) NOT NULL,
    `foto` VARCHAR(255) DEFAULT NULL,
    `slug` VARCHAR(255) NOT NULL,
    `created_by` INT NULL,
    `created_at` TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    `updated_by` INT NULL,
    `updated_at` TIMESTAMP NULL DEFAULT NULL ON UPDATE CURRENT_TIMESTAMP,
    UNIQUE KEY `uq_merchant_inv_sku` (`merchant_id`, `sku`),
    FOREIGN KEY (`merchant_id`) REFERENCES `tbl_merchants`(`id`) ON DELETE CASCADE,
    FOREIGN KEY (`category_id`) REFERENCES `tbl_categories`(`id`) ON DELETE SET NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;

CREATE TABLE IF NOT EXISTS `tbl_inventory_stocks` (
    `id` INT NOT NULL AUTO_INCREMENT PRIMARY KEY,
    `merchant_id` INT NOT NULL,
    `outlet_id` INT NOT NULL,
    `inventory_id` INT NOT NULL,
    `stok_saat_ini` DECIMAL(15,3) NOT NULL DEFAULT 0,
    `min_stok` DECIMAL(15,3) NOT NULL DEFAULT 0,
    UNIQUE KEY `uq_outlet_inv` (`outlet_id`, `inventory_id`),
    FOREIGN KEY (`merchant_id`) REFERENCES `tbl_merchants`(`id`) ON DELETE CASCADE,
    FOREIGN KEY (`outlet_id`) REFERENCES `tbl_outlets`(`id`) ON DELETE CASCADE,
    FOREIGN KEY (`inventory_id`) REFERENCES `tbl_inventories`(`id`) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;

CREATE TABLE IF NOT EXISTS `tbl_products` (
    `id` INT NOT NULL AUTO_INCREMENT PRIMARY KEY,
    `merchant_id` INT NOT NULL,
    `category_id` INT NULL,
    `sku` VARCHAR(50) NOT NULL,
    `nama_product` VARCHAR(255) NOT NULL,
    `satuan` VARCHAR(50) NOT NULL,
    `foto` VARCHAR(255) DEFAULT NULL,
    `slug` VARCHAR(255) NOT NULL,
    `harga` DECIMAL(15,2) NOT NULL DEFAULT 0,
    `varian` VARCHAR(255) DEFAULT NULL,
    `created_by` INT NULL,
    `created_at` TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    `updated_by` INT NULL,
    `updated_at` TIMESTAMP NULL DEFAULT NULL ON UPDATE CURRENT_TIMESTAMP,
    UNIQUE KEY `uq_merchant_prd_sku` (`merchant_id`, `sku`),
    UNIQUE KEY `uniq_merchant_product_varian` (`merchant_id`, `nama_product`, `varian`),
    FOREIGN KEY (`merchant_id`) REFERENCES `tbl_merchants`(`id`) ON DELETE CASCADE,
    FOREIGN KEY (`category_id`) REFERENCES `tbl_categories`(`id`) ON DELETE SET NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;

CREATE TABLE IF NOT EXISTS `tbl_orders` (
    `order_id` INT NOT NULL AUTO_INCREMENT PRIMARY KEY,
    `merchant_id` INT NOT NULL,
    `outlet_id` INT NOT NULL,
    `device_id` INT NULL,
    `closing_id` INT NULL DEFAULT NULL,
    `client_uuid` VARCHAR(100) NOT NULL UNIQUE,
    `order_no` VARCHAR(60) NOT NULL UNIQUE,
    `tgl_order` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    `sub_total` DECIMAL(15,2) NOT NULL DEFAULT 0,
    `discount_pct` INT(3) DEFAULT 0,
    `discount` DECIMAL(15,2) NOT NULL DEFAULT 0,
    `vat` DECIMAL(15,2) NOT NULL DEFAULT 0,
    `total` DECIMAL(15,2) NOT NULL DEFAULT 0,
    `pembayaran_via` VARCHAR(100) DEFAULT NULL,
    `status` TINYINT(1) NOT NULL DEFAULT 2 COMMENT '0=Pending, 2=Selesai, 9=Dibatalkan',
    `jumlah_item` INT NOT NULL DEFAULT 0,
    `sumber` VARCHAR(100) DEFAULT 'Offline',
    `customer_name` VARCHAR(255) DEFAULT NULL,
    `sync_status` TINYINT(1) DEFAULT 1,
    `created_by` INT NOT NULL,
    `created_at` TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    `updated_at` TIMESTAMP NULL DEFAULT NULL ON UPDATE CURRENT_TIMESTAMP,
    `platform` VARCHAR(50) DEFAULT 'Mobile App',
    FOREIGN KEY (`merchant_id`) REFERENCES `tbl_merchants`(`id`) ON DELETE CASCADE,
    FOREIGN KEY (`outlet_id`) REFERENCES `tbl_outlets`(`id`) ON DELETE CASCADE,
    FOREIGN KEY (`created_by`) REFERENCES `tbl_users`(`id`) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;

CREATE TABLE IF NOT EXISTS `tbl_order_details` (
    `id_detail` INT NOT NULL AUTO_INCREMENT PRIMARY KEY,
    `id_order` INT NOT NULL,
    `product_id` INT NOT NULL,
    `nama_product` VARCHAR(255) NOT NULL,
    `qty` INT NOT NULL DEFAULT 1,
    `sub_total` DECIMAL(15,2) NOT NULL DEFAULT 0,
    `discount_pct` TINYINT(3) DEFAULT 0,
    `discount` DECIMAL(15,2) NOT NULL DEFAULT 0,
    `total_details` DECIMAL(15,2) NOT NULL DEFAULT 0,
    `is_void` TINYINT(1) DEFAULT 0,
    `keterangan` VARCHAR(255) DEFAULT NULL,
    FOREIGN KEY (`id_order`) REFERENCES `tbl_orders`(`order_id`) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;
```
