<?php

namespace App\Database\Migrations;

use CodeIgniter\Database\Migration;

/**
 * Migrasi inisial — menerapkan skema kanonik `sql/db_schema.sql`.
 *
 * Tujuan: menjadikan CI4 migration sebagai satu-satunya entry point yang
 * menyetarakan struktur database tanpa menduplikasi DDL. Skema (28 tabel,
 * 3 view, seed roles/settings/permissions) hidup di `sql/db_schema.sql`
 * sebagai *single source of truth*; migration ini hanya mengeksekusinya.
 *
 * Idempoten: seluruh objek memakai CREATE TABLE IF NOT EXISTS, CREATE OR
 * REPLACE VIEW, dan INSERT ... ON DUPLICATE KEY UPDATE, sehingga aman
 * dijalankan ulang baik pada database kosong maupun database yang sudah ada.
 */
class InitialSchema extends Migration
{
    public function up(): void
    {
        $schemaFile = ROOTPATH . '../../sql/db_schema.sql';

        if (! is_file($schemaFile)) {
            throw new \RuntimeException("Skema tidak ditemukan: {$schemaFile}");
        }

        $sql = file_get_contents($schemaFile);

        // Hapus baris komentar agar tidak mengacaukan pemisahan statement.
        $sql = preg_replace('/^\s*--.*$/m', '', $sql);
        $sql = preg_replace('/^\s*#.*$/m', '', $sql);

        // Skema ini tidak memuat `;` di dalam string literal,
        // sehingga pemisahan per `;` aman.
        $statements = array_filter(array_map('trim', explode(';', $sql)));

        foreach ($statements as $statement) {
            if ($statement === '') {
                continue;
            }
            $this->db->query($statement);
        }
    }

    public function down(): void
    {
        // Skema inisial tidak dirancang untuk rollback sebagian; struktur
        // dikelola penuh melalui `sql/db_schema.sql` (drop lalu re-apply).
        // Sengaja dibiarkan kosong agar `migrate:rollback` tidak merusak data.
    }
}