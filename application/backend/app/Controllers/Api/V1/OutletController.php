<?php

declare(strict_types=1);

namespace App\Controllers\Api\V1;

use App\Models\DeviceModel;
use App\Services\CurrentUser;

/**
 * Outlet & perangkat milik merchant (dipakai saat bootstrap sesi mobile).
 */
class OutletController extends ApiController
{
    public function index()
    {
        $merchantId = (int) CurrentUser::merchantId();
        $userId     = (int) CurrentUser::id();
        $roleId     = (int) (CurrentUser::roleId() ?? 0);
        $db         = db_connect();

        $builder = $db->table('tbl_outlets o')
            ->select('o.id, o.outlet_code, o.nama_outlet, o.alamat, o.is_active')
            ->where('o.merchant_id', $merchantId)
            ->where('o.is_active', 1);

        // Kasir hanya melihat outlet yang ditugaskan (tbl_user_outlets). Bila
        // belum ada penugasan (akun lama), fallback ke semua outlet merchant
        // agar sesi tidak putus.
        if ($roleId === 3) {
            $assigned = $db->table('tbl_user_outlets')
                ->where('user_id', $userId)
                ->countAllResults();

            if ($assigned > 0) {
                $builder->join(
                    'tbl_user_outlets uo',
                    'uo.outlet_id = o.id AND uo.user_id = ' . $userId,
                    'inner'
                );
            }
        }

        return $this->respond(
            $builder->orderBy('o.nama_outlet', 'ASC')->get()->getResultArray(),
            'Daftar outlet.'
        );
    }

    public function devices()
    {
        $builder = db_connect()->table('tbl_devices')
            ->select('id, outlet_id, device_code, device_name, is_active')
            ->where('merchant_id', (int) CurrentUser::merchantId())
            ->where('is_active', 1);

        $outletId = (int) ($this->request->getGet('outlet_id') ?? 0);
        if ($outletId > 0) {
            $builder->where('outlet_id', $outletId);
        }

        return $this->respond($builder->orderBy('device_code', 'ASC')->get()->getResultArray(), 'Daftar perangkat.');
    }

    /**
     * Tambah perangkat kasir (mis. gawai kedua) untuk sebuah outlet.
     * Owner-only. `device_code` dibuat otomatis D1, D2, ... per outlet sehingga
     * tiap gawai fisik punya identitas unik — ini yang memutus tabrakan nomor
     * order antar gawai dengan akun yang sama.
     *
     * POST /devices  {outlet_id, device_name}
     */
    public function createDevice()
    {
        if ((int) (CurrentUser::roleId() ?? 0) !== 2 || CurrentUser::merchantId() === null) {
            return $this->fail('Akses hanya untuk Owner merchant.', 403);
        }

        if (! $this->validate([
            'outlet_id'   => 'required|integer',
            'device_name' => 'required|max_length[100]',
        ])) {
            return $this->fail(implode(' ', $this->validator->getErrors()), 422);
        }

        $merchantId = (int) CurrentUser::merchantId();
        $input      = $this->jsonBody();
        $outletId   = (int) $input['outlet_id'];
        $deviceName = trim((string) $input['device_name']);
        $db         = db_connect();

        $outlet = $db->table('tbl_outlets')
            ->where('id', $outletId)
            ->where('merchant_id', $merchantId)
            ->get()->getRowArray();

        if ($outlet === null) {
            return $this->fail('Outlet tidak ditemukan.', 404);
        }

        // Cari device_code berikutnya (D1, D2, ...) untuk outlet ini.
        $existing = $db->table('tbl_devices')
            ->select('device_code')
            ->where('merchant_id', $merchantId)
            ->where('outlet_id', $outletId)
            ->get()->getResultArray();

        $used = [];
        foreach ($existing as $d) {
            if (preg_match('/^D(\d+)$/', (string) $d['device_code'], $m) === 1) {
                $used[(int) $m[1]] = true;
            }
        }
        $next = 1;
        while (isset($used[$next])) {
            $next++;
        }
        $deviceCode = 'D' . $next;

        try {
            $id = (new DeviceModel())->insert([
                'merchant_id'   => $merchantId,
                'outlet_id'     => $outletId,
                'device_code'   => $deviceCode,
                'device_name'   => $deviceName,
                'last_sequence' => 0,
                'is_active'     => 1,
            ]);
        } catch (\Throwable $e) {
            // Race condition unik (outlet_id, device_code): coba ulang sekali.
            return $this->fail('Gagal membuat perangkat. Coba lagi.', 409);
        }

        return $this->respond([
            'id'          => $id,
            'outlet_id'   => $outletId,
            'device_code' => $deviceCode,
            'device_name' => $deviceName,
            'is_active'   => 1,
        ], 'Perangkat ditambahkan.', 201);
    }
}
