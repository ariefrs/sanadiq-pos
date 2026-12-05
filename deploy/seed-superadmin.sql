-- ======================================================================
-- SNDQ — Seed akun Super Admin (role_id = 1)
-- Karena SSH tidak tersedia, seeder PHP (`php spark db:seed`) tidak bisa
-- dijalankan. Jalankan file ini via phpMyAdmin → SQL, setelah db_schema.sql.
--
-- PENTING: password bawaan di bawah adalah "admin12345". GANTI setelah deploy
-- dengan password kuat. Cara ganti: generate Bcrypt hash untuk password pilih:
--   php -r "echo password_hash('PASSWORD_ANDA', PASSWORD_BCRYPT);"
-- lalu ganti nilai kolom `password` di bawah.
-- ======================================================================

INSERT INTO `tbl_users`
    (`merchant_id`, `name`, `email`, `password`, `role_id`, `status`)
VALUES
    (NULL, 'Super Admin', 'sa@pexita.org',
     '$2y$12$3kshryWkKdxkQI44vr8.U.Z5CvNc5ZkmVvGaj0A7vcbBlPxKKOXyS',
     1, 1);