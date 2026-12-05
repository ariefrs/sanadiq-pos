<?php

declare(strict_types=1);

namespace App\Controllers\Api\V1;

use App\Services\CurrentUser;
use App\Services\ReportService;

/**
 * Laporan penjualan & mutasi token.
 */
class ReportController extends ApiController
{
    private ReportService $service;

    public function __construct()
    {
        $this->service = new ReportService();
    }

    public function sales()
    {
        $from = (string) ($this->request->getGet('from') ?? '');
        $to   = (string) ($this->request->getGet('to') ?? '');

        $summary = $this->service->salesSummary((int) CurrentUser::merchantId(), $from, $to);

        return $this->respondRaw([
            'summary' => [
                'order_count' => $summary['total_orders'],
                'gross_sales' => $summary['revenue'],
                'items_sold'  => $summary['items_sold'],
            ],
        ], 'Ringkasan penjualan.');
    }

    public function tokenLogs()
    {
        $limit = (int) ($this->request->getGet('limit') ?? 100);

        return $this->respond(
            $this->service->tokenLogs((int) CurrentUser::merchantId(), $limit),
            'Mutasi token.'
        );
    }
}