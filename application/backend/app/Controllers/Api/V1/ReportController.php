<?php

declare(strict_types=1);

namespace App\Controllers\Api\V1;

use App\Services\ClosingService;
use App\Services\CurrentUser;
use App\Services\ReportExportService;
use App\Services\ReportService;

/**
 * Laporan penjualan & mutasi token.
 */
class ReportController extends ApiController
{
    private ReportService $service;
    private ClosingService $closingService;
    private ReportExportService $export;

    public function __construct()
    {
        $this->service = new ReportService();
        $this->closingService = new ClosingService();
        $this->export = new ReportExportService();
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

    /**
     * Detail performa produk: header + ringkasan penjualan + tren harian +
     * rincian per outlet + kartu mutasi stok.
     *
     * GET /reports/products/{id}/performance?from=&to=
     */
    public function productPerformance($id = null)
    {
        $merchantId = (int) CurrentUser::merchantId();
        $productId  = (int) $id;
        $from       = (string) ($this->request->getGet('from') ?? '');
        $to         = (string) ($this->request->getGet('to') ?? '');
        $range      = (string) ($this->request->getGet('range') ?? '');

        if ($productId <= 0) {
            return $this->fail('ID produk tidak valid.', 422);
        }

        $data = $this->service->productPerformance($merchantId, $productId, $from, $to, $range);

        if ($data['product'] === null) {
            return $this->fail('Produk tidak ditemukan.', 404);
        }

        return $this->respondRaw($data, 'Detail performa produk.');
    }

    /**
     * Pratinjau laporan (ringkasan jumlah) untuk layar "Unduh Laporan".
     * Dipanggil mobile sebagai GET /reports/export/preview?from=&to=.
     */
    public function exportPreview()
    {
        $from = (string) ($this->request->getGet('from') ?? '');
        $to   = (string) ($this->request->getGet('to') ?? '');

        return $this->respondRaw(
            $this->export->preview((int) CurrentUser::merchantId(), $from, $to),
            'Ringkasan ekspor.'
        );
    }

    /**
     * Unduh berkas laporan (xlsx|pdf). Dipanggil mobile sebagai
     * GET /reports/export?format=&from=&to=&sheets=.
     */
    public function export()
    {
        $format = strtolower((string) ($this->request->getGet('format') ?? 'xlsx'));
        $from   = (string) ($this->request->getGet('from') ?? '');
        $to     = (string) ($this->request->getGet('to') ?? '');
        $sheets = array_values(array_filter(explode(',', (string) ($this->request->getGet('sheets') ?? 'summary,transactions'))));

        $allowed = ['summary', 'transactions', 'items', 'audit', 'stock', 'tokens'];
        $sheets  = array_values(array_intersect($sheets, $allowed));
        if ($sheets === []) {
            $sheets = ['summary', 'transactions'];
        }

        $merchantId = (int) CurrentUser::merchantId();

        if ($format === 'pdf') {
            $data     = $this->export->buildPdf($merchantId, $from, $to, $sheets);
            $mime     = 'application/pdf';
            $ext      = 'pdf';
        } else {
            $data     = $this->export->buildXlsx($merchantId, $from, $to, $sheets);
            $mime     = 'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet';
            $ext      = 'xlsx';
        }

        $stamp = date('Ymd-His');
        $filename = 'laporan-sndq-' . $stamp . '.' . $ext;

        return $this->response
            ->setHeader('Content-Type', $mime)
            ->setHeader('Content-Disposition', 'attachment; filename="' . $filename . '"')
            ->setHeader('Content-Length', (string) strlen($data))
            ->setBody($data);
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