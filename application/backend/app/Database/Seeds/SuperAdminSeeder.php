<?php

declare(strict_types=1);

namespace App\Database\Seeds;

use CodeIgniter\Database\Seeder;

/**
 * User Super Admin (role_id = 1) — akun default untuk verifikasi top-up
 * dan pemantauan sistem. Password dibentuk dengan Bcrypt.
 */
class SuperAdminSeeder extends Seeder
{
    public function run(): void
    {
        $email = 'admin@sanadiq.local';
        $password = 'admin12345';

        $exists = $this->db->table('tbl_users')->where('email', $email)->countAllResults() > 0;
        if ($exists) {
            return;
        }

        $this->db->table('tbl_users')->insert([
            'merchant_id' => null,
            'name'        => 'Super Admin',
            'email'       => $email,
            'password'    => password_hash($password, PASSWORD_BCRYPT),
            'role_id'     => 1,
            'status'      => 1,
        ]);
    }
}