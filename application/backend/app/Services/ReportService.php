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

        $selectSql = 'COUNT(*) AS total_orders, COALESCE(SUM(total), 0) AS revenue, COALESCE(SUM(jumlah_item), 0) AS items_sold, '
            . "COALESCE(SUM(CASE WHEN LOWER(COALESCE(pembayaran_via, '')) LIKE '%qris%' THEN total ELSE 0 END), 0) AS qris_total, "
            . "COALESCE(SUM(CASE WHEN LOWER(COALESCE(pembayaran_via, '')) IN ('tunai','cash','cod') THEN total ELSE 0 END), 0) AS cash_total, "
            . "COALESCE(SUM(CASE WHEN LOWER(COALESCE(pembayaran_via, '')) LIKE '%qris%' THEN 1 ELSE 0 END), 0) AS qris_count, "
            . "COALESCE(SUM(CASE WHEN LOWER(COALESCE(pembayaran_via, '')) IN ('tunai','cash','cod') THEN 1 ELSE 0 END), 0) AS cash_count";

        $row = $this->db->table('tbl_orders')
            ->select($selectSql, false)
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
            'qris_total'   => (float) ($row['qris_total'] ?? 0),
            'qris_count'   => (int) ($row['qris_count'] ?? 0),
            'cash_total'   => (float) ($row['cash_total'] ?? 0),
            'cash_count'   => (int) ($row['cash_count'] ?? 0),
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

    /**
     * Performa satu produk: header produk, ringkasan penjualan, tren harian,
     * rincian per outlet, dan kartu mutasi stok.
     *
     * `product` bernilai null bila produk tidak ditemukan/milik merchant lain.
     *
     * @return array{product:?array<string,mixed>, summary:array<string,mixed>, trend:array<int,array<string,mixed>>, outlets:array<int,array<string,mixed>>, mutations:array<int,array<string,mixed>>}
     */
    public function productPerformance(int $merchantId, int $productId, string $from, string $to, string $range = ''): array
    {
        // Prioritas: from/to eksplisit; bila kosong, pakai preset `range`.
        if ($from !== '' || $to !== '') {
            [$start, $end] = DateRange::normalize(
                $from !== '' ? $from : null,
                $to !== '' ? $to : null,
                30
            );
        } else {
            [$start, $end] = DateRange::preset($range !== '' ? $range : '30d');
        }

        $productRow = $this->db->table('tbl_products')
            ->select('id, sku, nama_product, satuan, harga, stok_saat_ini, min_stok, varian, is_active')
            ->where('id', $productId)
            ->where('merchant_id', $merchantId)
            ->where('deleted_at', null)
            ->get()->getRowArray();

        $product = is_array($productRow)
            ? [
                'id'            => (int) $productRow['id'],
                'sku'           => $productRow['sku'] !== null ? (string) $productRow['sku'] : null,
                'nama_product'  => (string) $productRow['nama_product'],
                'satuan'        => (string) $productRow['satuan'],
                'harga'         => (float) $productRow['harga'],
                'stok_saat_ini' => (float) $productRow['stok_saat_ini'],
                'min_stok'      => (float) $productRow['min_stok'],
                'varian'        => $productRow['varian'] !== null ? (string) $productRow['varian'] : null,
                'is_active'     => (int) $productRow['is_active'],
            ]
            : null;

        // Ringkasan penjualan produk (order sukses, baris tidak di-void).
        $sRow = $this->db->table('tbl_order_details d')
            ->select('COALESCE(SUM(d.qty),0) AS qty_sold, '
                . 'COALESCE(SUM(d.total_details),0) AS revenue, '
                . 'COUNT(DISTINCT d.id_order) AS order_count', false)
            ->join('tbl_orders o', 'o.order_id = d.id_order', 'inner')
            ->where('o.merchant_id', $merchantId)
            ->where('o.status', 2)
            ->where('d.product_id', $productId)
            ->where('d.is_void', 0)
            ->where('o.tgl_order >=', $start)
            ->where('o.tgl_order <=', $end)
            ->get()->getRowArray();

        $qtySold = (float) ($sRow['qty_sold'] ?? 0);
        $revenue = (float) ($sRow['revenue'] ?? 0);

        $summary = [
            'qty_sold'    => $qtySold,
            'revenue'     => $revenue,
            'order_count' => (int) ($sRow['order_count'] ?? 0),
            'avg_price'   => $qtySold > 0 ? round($revenue / $qtySold, 2) : 0,
        ];

        // Tren harian (qty & omzet per hari).
        $trend = array_map(static fn ($r) => [
            'date'     => (string) $r['date'],
            'qty_sold' => (float) $r['qty_sold'],
            'revenue'  => (float) $r['revenue'],
        ], $this->db->table('tbl_order_details d')
            ->select('DATE(o.tgl_order) AS date, SUM(d.qty) AS qty_sold, COALESCE(SUM(d.total_details),0) AS revenue', false)
            ->join('tbl_orders o', 'o.order_id = d.id_order', 'inner')
            ->where('o.merchant_id', $merchantId)
            ->where('o.status', 2)
            ->where('d.product_id', $productId)
            ->where('d.is_void', 0)
            ->where('o.tgl_order >=', $start)
            ->where('o.tgl_order <=', $end)
            ->groupBy('date')
            ->orderBy('date', 'ASC')
            ->get()->getResultArray());

        // Rincian per outlet.
        $outlets = array_map(static fn ($r) => [
            'outlet_id' => (int) $r['outlet_id'],
            'name'      => (string) $r['name'],
            'qty_sold'  => (float) $r['qty_sold'],
            'revenue'   => (float) $r['revenue'],
        ], $this->db->table('tbl_order_details d')
            ->select('o.outlet_id AS outlet_id, COALESCE(ou.nama_outlet, \'Tanpa Outlet\') AS name, '
                . 'SUM(d.qty) AS qty_sold, COALESCE(SUM(d.total_details),0) AS revenue', false)
            ->join('tbl_orders o', 'o.order_id = d.id_order', 'inner')
            ->join('tbl_outlets ou', 'ou.id = o.outlet_id', 'left')
            ->where('o.merchant_id', $merchantId)
            ->where('o.status', 2)
            ->where('d.product_id', $productId)
            ->where('d.is_void', 0)
            ->where('o.tgl_order >=', $start)
            ->where('o.tgl_order <=', $end)
            ->groupBy('o.outlet_id')
            ->orderBy('revenue', 'DESC')
            ->get()->getResultArray());

        // Kartu mutasi stok produk (IN/OUT/ADJUSTMENT), terbaru dulu.
        $mutations = array_map(static fn ($r) => [
            'id'            => (int) $r['id'],
            'type'          => (int) $r['type'],
            'source'        => (int) $r['source'],
            'qty'           => (float) $r['qty'],
            'balance_after' => (float) $r['balance_after'],
            'outlet_name'   => (string) $r['outlet_name'],
            'created_at'    => self::isoUtc((string) $r['created_at']),
        ], $this->db->table('tbl_stock_mutations m')
            ->select('m.id, m.type, m.source, m.qty, m.balance_after, m.created_at, '
                . 'COALESCE(ou.nama_outlet, \'\') AS outlet_name', false)
            ->join('tbl_outlets ou', 'ou.id = m.outlet_id', 'left')
            ->where('m.merchant_id', $merchantId)
            ->where('m.product_id', $productId)
            ->where('m.created_at >=', $start)
            ->where('m.created_at <=', $end)
            ->orderBy('m.created_at', 'DESC')
            ->limit(200)
            ->get()->getResultArray());

        return [
            'product'   => $product,
            'summary'   => $summary,
            'trend'     => $trend,
            'outlets'   => $outlets,
            'mutations' => $mutations,
        ];
    }

    /**
     * Ubah nilai DATETIME (UTC, sesuai sesi koneksi) menjadi ISO-8601 berakhiran 'Z'.
     */
    private static function isoUtc(string $value): string
    {
        if ($value === '' || $value === '0000-00-00 00:00:00') {
            return '';
        }

        return (new \DateTime($value . ' UTC'))->format('Y-m-d\TH:i:s\Z');
    }
}