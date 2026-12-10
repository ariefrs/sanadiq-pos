<?php

declare(strict_types=1);

namespace App\Services;

use App\Models\UserModel;
use CodeIgniter\Database\BaseConnection;

/**
 * Manajemen akun kasir (role_id=3) milik merchant.
 *
 * Owner (role_id=2) yang fiturnya aktif (USER_MANAGEMENT) dapat menambah,
 * melihat, dan menonaktifkan akun kasir. Setiap kasir dihubungkan ke outlet
 * lewat `tbl_user_outlets`:
 *  - Merchant hanya punya 1 outlet  → otomatis ditugaskan ke outlet itu.
 *  - Merchant punya >1 outlet       → pemanggil boleh mengirim `outlet_ids`;
 *    bila kosong, jatuh ke outlet primer milik Owner (atau outlet pertama).
 *
 * Tarif fitur tidak dipotong di sini — USER_MANAGEMENT adalah fitur modular
 * dengan `cost` 3 token yang otomatis ikut terpotong per order sukses lewat
 * SettingsService::perOrderTokenCost().
 */
class UserManagementService
{
    private BaseConnection $db;

    public function __construct()
    {
        $this->db = db_connect();
    }

    /**
     * Daftar kasir aktif milik merchant beserta nama outlet yang ditugaskan.
     *
     * @return array<int, array<string, mixed>>
     */
    public function listCashiers(int $merchantId): array
    {
        $rows = $this->db->query(
            'SELECT u.id, u.name, u.email, u.status, u.created_at, '
            . 'GROUP_CONCAT(o.nama_outlet ORDER BY uo.is_primary DESC, o.nama_outlet SEPARATOR ", ") AS outlets '
            . 'FROM tbl_users u '
            . 'LEFT JOIN tbl_user_outlets uo ON uo.user_id = u.id '
            . 'LEFT JOIN tbl_outlets o ON o.id = uo.outlet_id AND o.is_active = 1 '
            . 'WHERE u.merchant_id = ? AND u.role_id = 3 AND u.status = 1 '
            . 'GROUP BY u.id, u.name, u.email, u.status, u.created_at '
            . 'ORDER BY u.name ASC',
            [$merchantId]
        )->getResultArray();

        foreach ($rows as &$row) {
            $row['id']      = (int) $row['id'];
            $row['status']  = (int) $row['status'];
            $row['outlets'] = $row['outlets'] !== null ? (string) $row['outlets'] : '';
        }

        return $rows;
    }

    /**
     * Tambah akun kasir baru + tugaskan outlet.
     *
     * @param array{name:string, email:string, password:string, outlet_ids?:array<int,int>|null} $data
     * @return array<string, mixed>
     */
    public function createCashier(int $merchantId, array $data): array
    {
        $name     = trim((string) ($data['name'] ?? ''));
        $email    = strtolower(trim((string) ($data['email'] ?? '')));
        $password = (string) ($data['password'] ?? '');

        if ($name === '' || $email === '' || $password === '') {
            throw new \InvalidArgumentException('Nama, email, dan password wajib diisi.');
        }
        if (! filter_var($email, FILTER_VALIDATE_EMAIL)) {
            throw new \InvalidArgumentException('Format email tidak valid.');
        }
        if (strlen($password) < 8) {
            throw new \InvalidArgumentException('Password minimal 8 karakter.');
        }

        if ((new UserModel())->findByEmail($email) !== null) {
            throw new \RuntimeException('Email sudah terdaftar.');
        }

        $outlets = $this->merchantOutlets($merchantId);
        if ($outlets === []) {
            throw new \RuntimeException('Merchant belum memiliki outlet aktif.');
        }

        $assigned = $this->resolveAssignments($merchantId, $outlets, $data['outlet_ids'] ?? null);

        $this->db->transBegin();

        try {
            $id = (new UserModel())->insert([
                'merchant_id' => $merchantId,
                'name'        => $name,
                'email'       => $email,
                'password'    => password_hash($password, PASSWORD_BCRYPT),
                'role_id'     => 3, // Cashier
                'status'      => 1,
            ]);

            if ($id === false) {
                throw new \RuntimeException('Gagal menyimpan akun kasir.');
            }

            $userId = (int) $id;
            foreach ($assigned as $i => $outletId) {
                $this->db->table('tbl_user_outlets')->insert([
                    'merchant_id' => $merchantId,
                    'user_id'     => $userId,
                    'outlet_id'   => $outletId,
                    'is_primary'  => $i === 0 ? 1 : 0,
                ]);
            }

            $this->db->transCommit();
        } catch (\Throwable $e) {
            $this->db->transRollback();
            throw $e;
        }

        $row = (new UserModel())->find($userId);
        if (is_array($row)) {
            unset($row['password'], $row['refresh_token_hash'], $row['token_expired_at']);
            $row['id'] = (int) $row['id'];
        }

        $outletNames = [];
        foreach ($outlets as $o) {
            if (in_array((int) $o['id'], $assigned, true)) {
                $outletNames[] = ['id' => (int) $o['id'], 'nama_outlet' => (string) $o['nama_outlet']];
            }
        }

        $result = $row ?? ['id' => $userId, 'email' => $email, 'name' => $name];
        $result['outlets'] = $outletNames;

        return $result;
    }

    /**
     * Nonaktifkan (soft-disable) akun kasir. Tidak bisa menonaktifkan owner
     * atau pengguna merchant lain.
     */
    public function deactivateCashier(int $merchantId, int $cashierId): bool
    {
        $target = $this->db->table('tbl_users')
            ->select('id, role_id')
            ->where('id', $cashierId)
            ->where('merchant_id', $merchantId)
            ->where('role_id', 3)
            ->get()->getRowArray();

        if ($target === null) {
            return false;
        }

        return $this->db->table('tbl_users')
            ->where('id', $cashierId)
            ->where('merchant_id', $merchantId)
            ->update(['status' => 0]);
    }

    /**
     * Tentukan outlet yang ditugaskan saat membuat kasir.
     *
     * @param array<int, array<string, mixed>> $outlets
     * @param array<int, int|string>|null      $requested
     * @return int[]
     */
    private function resolveAssignments(int $merchantId, array $outlets, ?array $requested): array
    {
        $validIds = array_map(static fn ($o) => (int) $o['id'], $outlets);

        // Satu outlet: otomatis tugaskan (sesuai permintaan).
        if (count($validIds) === 1) {
            return [$validIds[0]];
        }

        if (is_array($requested) && $requested !== []) {
            $picked = array_values(array_unique(array_map('intval', $requested)));
            foreach ($picked as $id) {
                if (! in_array($id, $validIds, true)) {
                    throw new \InvalidArgumentException('Outlet yang dipilih bukan milik merchant ini.');
                }
            }

            return $picked;
        }

        // Multi-outlet tanpa pilihan: pakai outlet primer Owner, lalu outlet pertama.
        $ownerOutlet = $this->ownerPrimaryOutletId($merchantId);

        return [$ownerOutlet ?? $validIds[0]];
    }

    /**
     * Outlet primer milik Owner merchant (dari tbl_user_outlets).
     */
    private function ownerPrimaryOutletId(int $merchantId): ?int
    {
        $row = $this->db->query(
            'SELECT uo.outlet_id '
            . 'FROM tbl_user_outlets uo '
            . 'JOIN tbl_users u ON u.id = uo.user_id '
            . 'WHERE u.merchant_id = ? AND u.role_id = 2 AND u.status = 1 AND uo.is_primary = 1 '
            . 'ORDER BY u.id ASC LIMIT 1',
            [$merchantId]
        )->getRowArray();

        return $row !== null ? (int) $row['outlet_id'] : null;
    }

    /**
     * @return array<int, array<string, mixed>>
     */
    private function merchantOutlets(int $merchantId): array
    {
        return $this->db->table('tbl_outlets')
            ->select('id, outlet_code, nama_outlet')
            ->where('merchant_id', $merchantId)
            ->where('is_active', 1)
            ->orderBy('id', 'ASC')
            ->get()->getResultArray();
    }
}