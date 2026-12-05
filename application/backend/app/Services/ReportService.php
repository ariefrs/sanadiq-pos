<?php

declare(strict_types=1);

namespace App\Services;

use CodeIgniter\Database\BaseConnection;

/**
 * Laporan penjualan & mutasi token (tenant-scoped).
 */
class ReportService
{
    private BaseConnection $db;

    public function __construct()
    {
        $this->db = db_connect();
    }

    /**
     * Ringkasan penjualan dalam rentang tanggal.
     *
     * @return array{total_orders:int, revenue:float, items_sold:int}
     */
    public function salesSummary(int $merchantId, string $from, string $to): array
    {
        [$start, $end] = DateRange::normalize(
            $from !== '' ? $from : null,
            $to !== '' ? $to : null,
            30
        );

        $row = $this->db->table('tbl_orders')
            ->select('COUNT(*) AS total_orders, COALESCE(SUM(total), 0) AS revenue, COALESCE(SUM(jumlah_item), 0) AS items_sold')
            ->where('merchant_id', $merchantId)
            ->where('status', 2)
            ->where('tgl_order >=', $start)
            ->where('tgl_order <=', $end)
            ->get()
            ->getRowArray();

        return [
            'total_orders' => (int) ($row['total_orders'] ?? 0),
            'revenue'      => (float) ($row['revenue'] ?? 0),
            'items_sold'   => (int) ($row['items_sold'] ?? 0),
        ];
    }

    /**
     * Daftar mutasi token (tbl_logs).
     */
    public function tokenLogs(int $merchantId, int $limit = 100): array
    {
        $limit = min($limit, (int) env('EXPORT_MAX_ROWS', 5000));

        return $this->db->table('tbl_logs')
            ->where('merchant_id', $merchantId)
            ->orderBy('id', 'DESC')
            ->limit($limit)
            ->get()
            ->getResultArray();
    }
}