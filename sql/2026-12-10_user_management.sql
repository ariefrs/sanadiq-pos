-- ======================================================================
-- Sanadiq POS — Migrasi fitur Manajemen Pengguna
-- Tanggal: 2026-12-10
-- Menambah baris master fitur USER_MANAGEMENT (cost = 3 token per order
-- sukses). Billing otomatis memakai SettingsService::perOrderTokenCost().
-- Idempotent: aman dijalankan ulang.
-- ======================================================================

SET NAMES utf8mb4;

-- Pastikan tabel pivot user-outlet ada (idempoten).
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

INSERT INTO `tbl_settings` (`feature_key`, `name`, `cost`, `description`) VALUES
('USER_MANAGEMENT', 'Manajemen Pengguna', 3, 'Tambah dan kelola akun kasir. Biaya ditagih per order sukses.')
ON DUPLICATE KEY UPDATE
    `name`        = VALUES(`name`),
    `cost`        = VALUES(`cost`),
    `description` = VALUES(`description`);

-- Backfill: hubungkan Owner lama yang belum punya baris tbl_user_outlets ke
-- outlet aktif pertamanya (is_primary=1). Idempotent (NOT EXISTS).
INSERT INTO `tbl_user_outlets` (`merchant_id`, `user_id`, `outlet_id`, `is_primary`)
SELECT u.merchant_id, u.id,
       (SELECT MIN(o2.id) FROM `tbl_outlets` o2
         WHERE o2.merchant_id = u.merchant_id AND o2.is_active = 1),
       1
FROM `tbl_users` u
WHERE u.role_id = 2
  AND NOT EXISTS (SELECT 1 FROM `tbl_user_outlets` uo WHERE uo.user_id = u.id)
  AND EXISTS (SELECT 1 FROM `tbl_outlets` o3
               WHERE o3.merchant_id = u.merchant_id AND o3.is_active = 1);