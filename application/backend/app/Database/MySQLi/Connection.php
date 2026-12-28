<?php

declare(strict_types=1);

namespace App\Database\MySQLi;

use CodeIgniter\Database\MySQLi\Connection as BaseConnection;

/**
 * Koneksi MySQLi dengan sesi waktu UTC (+00:00).
 *
 * Masalah yang diperbaiki: server MySQL Hostinger berjalan dengan
 * `system_time_zone = WIB`, tetapi aplikasi menyepakati penyimpanan UTC
 * (`appTimezone = 'UTC'`). Kolom TIMESTAMP di MySQL mengonversi antara zona
 * sesi dan UTC, sehingga nilai datetime UTC yang ditulis PHP (mis.
 * `tgl_order`) ditafsirkan sebagai WIB lalu digeser lagi 7 jam — transaksi
 * tampak mundur 7 jam dan laporan salah hari.
 *
 * Dengan memaksa sesi ke UTC, penulisan & pembacaan datetime menjadi konsisten
 * dengan konvensi UTC aplikasi sekaligus membuat DEFAULT CURRENT_TIMESTAMP
 * ikut mengembalikan waktu UTC.
 */
class Connection extends BaseConnection
{
    public function initialize()
    {
        parent::initialize();

        if ($this->connID) {
            $this->query("SET time_zone = '+00:00'");
        }
    }
}