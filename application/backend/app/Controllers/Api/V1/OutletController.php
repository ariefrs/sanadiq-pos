<?php

declare(strict_types=1);

namespace App\Controllers\Api\V1;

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
}
