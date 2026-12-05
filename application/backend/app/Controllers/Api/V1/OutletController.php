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
        $rows = db_connect()->table('tbl_outlets')
            ->select('id, outlet_code, nama_outlet, alamat, is_active')
            ->where('merchant_id', (int) CurrentUser::merchantId())
            ->where('is_active', 1)
            ->orderBy('nama_outlet', 'ASC')
            ->get()->getResultArray();

        return $this->respond($rows, 'Daftar outlet.');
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
