<?php

declare(strict_types=1);

namespace App\Controllers\Api\V1;

use App\Services\CurrentUser;
use App\Services\DashboardService;

/**
 * Dashboard merchant (KPI, komposisi pembayaran, top produk, stok, cabang).
 */
class DashboardController extends ApiController
{
    public function index()
    {
        $range = (string) ($this->request->getGet('range') ?? 'today');
        $allowed = ['today', '7d', '30d', 'month'];

        if (! in_array($range, $allowed, true)) {
            $range = 'today';
        }

        $data = (new DashboardService())->dashboard((int) CurrentUser::merchantId(), $range);

        return $this->respondRaw($data, 'Data dashboard.');
    }
}
