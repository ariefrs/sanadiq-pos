<?php

declare(strict_types=1);

namespace App\Controllers\Api\V1;

use App\Services\ClosingService;
use App\Services\CurrentUser;
use App\Services\ReportService;

/**
 * Laporan penjualan & mutasi token.
 */
class ReportController extends ApiController
{
    private ReportService $service;
    private ClosingService $closingService;

    public function __construct()
    {
        $this->service = new ReportService();
        $this->closingService = new ClosingService();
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
                'qris_total'  => $summary['qris_total'],
                'qris_count'  => $summary['qris_count'],
                'cash_total'  => $summary['cash_total'],
                'cash_count'  => $summary['cash_count'],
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

    // -----------------------------------------------------------------
    // Shift Kasir (tbl_closings)
    // -----------------------------------------------------------------

    public function closings()
    {
        $limit = (int) ($this->request->getGet('limit') ?? 50);

        return $this->respond(
            $this->closingService->list((int) CurrentUser::merchantId(), $limit),
            'Daftar shift kasir.'
        );
    }

    public function openClosing()
    {
        if (! $this->validate([
            'outlet_id'     => 'required|integer',
            'opening_cash'  => 'permit_empty|numeric|greater_than_equal_to[0]',
            'shift_number'  => 'permit_empty|integer|in_list[1,2,3]',
        ])) {
            return $this->fail(implode(' ', $this->validator->getErrors()), 422);
        }

        try {
            $created = $this->closingService->open(
                (int) CurrentUser::merchantId(),
                (int) CurrentUser::id(),
                $this->jsonBody()
            );
        } catch (\InvalidArgumentException $e) {
            return $this->fail($e->getMessage(), 422);
        } catch (\RuntimeException $e) {
            return $this->fail($e->getMessage(), 409);
        }

        return $this->respondRaw($created, 'Shift dibuka.', 201);
    }

    public function closeClosing($id = null)
    {
        if (! $this->validate([
            'actual_cash_on_hand' => 'required|numeric|greater_than_equal_to[0]',
        ])) {
            return $this->fail(implode(' ', $this->validator->getErrors()), 422);
        }

        try {
            $closed = $this->closingService->close(
                (int) CurrentUser::merchantId(),
                (int) $id,
                (float) ($this->jsonBody()['actual_cash_on_hand'] ?? 0)
            );
        } catch (\RuntimeException $e) {
            return $this->fail($e->getMessage(), 409);
        }

        return $closed === null
            ? $this->fail('Shift tidak ditemukan.', 404)
            : $this->respondRaw($closed, 'Shift ditutup.');
    }
}