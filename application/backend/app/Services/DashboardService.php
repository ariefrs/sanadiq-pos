<?php

declare(strict_types=1);

namespace App\Services;

use CodeIgniter\Database\BaseConnection;

/**
 * Agregasi data dashboard merchant untuk aplikasi mobile.
 *
 * Output dipetakan 1:1 ke `DashboardData.fromJson` di sisi Dart:
 * kpi, payments, channels, hourly, top_products, low_stock,
 * stock_mutations{total_in,total_out,total_waste}, branches, closings,
 * billing{token_balance}.
 */
class DashboardService
{
    private BaseConnection $db;

    public function __construct()
    {
        $this->db = db_connect();
    }

    /**
     * @return array<string, mixed>
     */
    public function dashboard(int $merchantId, string $range): array
    {
        [$start, $end] = DateRange::preset($range);

        $spanSec = max(3600, strtotime($end) - strtotime($start));
        $prevStart = date('Y-m-d H:i:s', strtotime($start) - $spanSec);
        $prevEnd   = date('Y-m-d H:i:s', strtotime($start) - 1);

        return [
            'kpi'             => $this->kpi($merchantId, $start, $end, $prevStart, $prevEnd, $spanSec),
            'payments'        => $this->payments($merchantId, $start, $end),
            'channels'        => $this->channels($merchantId, $start, $end),
            'hourly'          => $this->hourly($merchantId, $start, $end),
            'top_products'    => $this->topProducts($merchantId, $start, $end),
            'category_performance' => $this->categoryPerformance($merchantId, $start, $end),
            'low_stock'       => $this->lowStock($merchantId),
            'stock_mutations' => $this->stockMutations($merchantId, $start, $end),
            'branches'        => $this->branches($merchantId, $start, $end),
            'closings'        => $this->closings($merchantId),
            'billing'         => $this->billing($merchantId),
        ];
    }

    /**
     * @return array<string, mixed>
     */
    private function kpi(int $merchantId, string $start, string $end, string $prevStart, string $prevEnd, int $spanSec): array
    {
        $cur = $this->db->table('tbl_orders')
            ->select('COUNT(*) AS cnt, COALESCE(SUM(total),0) AS rev, COALESCE(SUM(jumlah_item),0) AS items', false)
            ->where('merchant_id', $merchantId)
            ->where('status', 2)
            ->where('tgl_order >=', $start)
            ->where('tgl_order <=', $end)
            ->get()->getRowArray();

        $voidCnt = (int) ($this->db->table('tbl_orders')
            ->select('COUNT(*) AS c', false)
            ->where('merchant_id', $merchantId)
            ->where('status', 9)
            ->where('tgl_order >=', $start)
            ->where('tgl_order <=', $end)
            ->get()->getRowArray()['c'] ?? 0);

        $prevRev = (float) ($this->db->table('tbl_orders')
            ->select('COALESCE(SUM(total),0) AS rev', false)
            ->where('merchant_id', $merchantId)
            ->where('status', 2)
            ->where('tgl_order >=', $prevStart)
            ->where('tgl_order <=', $prevEnd)
            ->get()->getRowArray()['rev'] ?? 0);

        $count   = (int) ($cur['cnt'] ?? 0);
        $revenue = (float) ($cur['rev'] ?? 0);
        $items   = (int) ($cur['items'] ?? 0);

        $denom = $count + $voidCnt;

        return [
            'revenue'     => $revenue,
            'order_count' => $count,
            'items_sold'  => $items,
            'avg_basket'  => $count > 0 ? round($revenue / $count, 2) : 0,
            'avg_per_hour'=> round($count / max(1, $spanSec / 3600), 2),
            'void_count'  => $voidCnt,
            'void_ratio'  => $denom > 0 ? round($voidCnt / $denom * 100, 2) : 0,
            'growth_pct'  => $prevRev > 0 ? round(($revenue - $prevRev) / $prevRev * 100, 2) : null,
        ];
    }

    /**
     * @return array<int, array<string, mixed>>
     */
    private function payments(int $merchantId, string $start, string $end): array
    {
        $rows = $this->db->table('tbl_orders')
            ->select("COALESCE(pembayaran_via, 'Lainnya') AS method, COALESCE(SUM(total),0) AS total, COUNT(*) AS tx_count", false)
            ->where('merchant_id', $merchantId)
            ->where('status', 2)
            ->where('tgl_order >=', $start)
            ->where('tgl_order <=', $end)
            ->groupBy('pembayaran_via')
            ->orderBy('total', 'DESC')
            ->get()->getResultArray();

        $sum = array_sum(array_map(static fn ($r) => (float) $r['total'], $rows)) ?: 1;

        return array_map(static fn ($r) => [
            'method'   => (string) $r['method'],
            'total'    => (float) $r['total'],
            'percent'  => round((float) $r['total'] / $sum * 100, 1),
            'tx_count' => (int) $r['tx_count'],
        ], $rows);
    }

    /**
     * @return array<int, array<string, mixed>>
     */
    private function channels(int $merchantId, string $start, string $end): array
    {
        $rows = $this->db->table('tbl_orders')
            ->select("COALESCE(sumber, 'Offline') AS channel, COUNT(*) AS order_count, COALESCE(SUM(total),0) AS total", false)
            ->where('merchant_id', $merchantId)
            ->where('status', 2)
            ->where('tgl_order >=', $start)
            ->where('tgl_order <=', $end)
            ->groupBy('sumber')
            ->orderBy('total', 'DESC')
            ->get()->getResultArray();

        $sum = array_sum(array_map(static fn ($r) => (float) $r['total'], $rows)) ?: 1;

        return array_map(static fn ($r) => [
            'channel'     => (string) $r['channel'],
            'order_count' => (int) $r['order_count'],
            'total'       => (float) $r['total'],
            'percent'     => round((float) $r['total'] / $sum * 100, 1),
        ], $rows);
    }

    /**
     * Distribusi per jam (0–23), selalu 24 titik.
     *
     * @return array<int, array{hour:int, order_count:int}>
     */
    private function hourly(int $merchantId, string $start, string $end): array
    {
        $rows = $this->db->table('tbl_orders')
            ->select('HOUR(tgl_order) AS hr, COUNT(*) AS c', false)
            ->where('merchant_id', $merchantId)
            ->where('status', 2)
            ->where('tgl_order >=', $start)
            ->where('tgl_order <=', $end)
            ->groupBy('hr')
            ->get()->getResultArray();

        $map = [];
        foreach ($rows as $r) {
            $map[(int) $r['hr']] = (int) $r['c'];
        }

        $out = [];
        for ($h = 0; $h < 24; $h++) {
            $out[] = ['hour' => $h, 'order_count' => $map[$h] ?? 0];
        }

        return $out;
    }

    /**
     * @return array<int, array<string, mixed>>
     */
    private function topProducts(int $merchantId, string $start, string $end): array
    {
        $rows = $this->db->table('tbl_order_details d')
            ->select('d.product_id AS product_id, d.nama_product AS name, SUM(d.qty) AS qty_sold, COALESCE(SUM(d.total_details),0) AS revenue', false)
            ->join('tbl_orders o', 'o.order_id = d.id_order', 'inner')
            ->where('o.merchant_id', $merchantId)
            ->where('o.status', 2)
            ->where('o.tgl_order >=', $start)
            ->where('o.tgl_order <=', $end)
            ->where('d.is_void', 0)
            ->groupBy('d.product_id, d.nama_product')
            ->orderBy('qty_sold', 'DESC')
            ->limit(5)
            ->get()->getResultArray();

        $maxQty = 0;
        foreach ($rows as $r) {
            $maxQty = max($maxQty, (int) $r['qty_sold']);
        }
        $maxQty = $maxQty ?: 1;

        return array_map(static fn ($r) => [
            'product_id' => (int) $r['product_id'],
            'name'       => (string) ($r['name'] ?? '-'),
            'qty_sold'   => (int) $r['qty_sold'],
            'revenue'    => (float) $r['revenue'],
            'percent'    => round((int) $r['qty_sold'] / $maxQty * 100, 1),
        ], $rows);
    }

    /**
     * Ringkasan agregat performa produk per kategori (dipakai dashboard).
     * Bergabung order_details → products → categories melalui `product_id`,
     * sehingga produk tanpa kategori masuk "Tanpa Kategori".
     *
     * @return array<int, array<string, mixed>>
     */
    private function categoryPerformance(int $merchantId, string $start, string $end): array
    {
        $rows = $this->db->table('tbl_order_details d')
            ->select('COALESCE(c.category_name, \'Tanpa Kategori\') AS name, '
                . 'COUNT(DISTINCT d.product_id) AS product_count, '
                . 'SUM(d.qty) AS qty_sold, '
                . 'COALESCE(SUM(d.total_details),0) AS revenue', false)
            ->join('tbl_orders o', 'o.order_id = d.id_order', 'inner')
            ->join('tbl_products p', 'p.id = d.product_id', 'left')
            ->join('tbl_categories c', 'c.id = p.category_id', 'left')
            ->where('o.merchant_id', $merchantId)
            ->where('o.status', 2)
            ->where('o.tgl_order >=', $start)
            ->where('o.tgl_order <=', $end)
            ->where('d.is_void', 0)
            ->groupBy('c.id, c.category_name')
            ->orderBy('revenue', 'DESC')
            ->get()->getResultArray();

        $sum = array_sum(array_map(static fn ($r) => (float) $r['revenue'], $rows)) ?: 1;

        return array_map(static fn ($r) => [
            'name'          => (string) $r['name'],
            'product_count' => (int) $r['product_count'],
            'qty_sold'      => (int) $r['qty_sold'],
            'revenue'       => (float) $r['revenue'],
            'percent'       => round((float) $r['revenue'] / $sum * 100, 1),
        ], $rows);
    }

    /**
     * @return array<int, array<string, mixed>>
     */
    private function lowStock(int $merchantId): array
    {
        $rows = $this->db->table('tbl_products')
            ->select('nama_product AS name, satuan AS unit, stok_saat_ini AS stock, min_stok AS min_stock', false)
            ->where('merchant_id', $merchantId)
            ->where('deleted_at', null)
            ->where('is_active', 1)
            ->where('stok_saat_ini <= min_stok', null, false)
            ->orderBy('stok_saat_ini', 'ASC')
            ->limit(10)
            ->get()->getResultArray();

        return array_map(static fn ($r) => [
            'name'      => (string) ($r['name'] ?? '-'),
            'unit'      => (string) ($r['unit'] ?? ''),
            'stock'     => (float) $r['stock'],
            'min_stock' => (float) $r['min_stock'],
        ], $rows);
    }

    /**
     * @return array{total_in:float, total_out:float, total_waste:float}
     */
    private function stockMutations(int $merchantId, string $start, string $end): array
    {
        $agg = static function (BaseConnection $db, int $mid, string $s, string $e, string $col, int $val): float {
            return (float) ($db->table('tbl_stock_mutations')
                ->select('COALESCE(SUM(qty),0) AS v', false)
                ->where('merchant_id', $mid)
                ->where($col, $val)
                ->where('created_at >=', $s)
                ->where('created_at <=', $e)
                ->get()->getRowArray()['v'] ?? 0);
        };

        return [
            'total_in'    => $agg($this->db, $merchantId, $start, $end, 'type', 0),
            'total_out'   => $agg($this->db, $merchantId, $start, $end, 'type', 1),
            'total_waste' => $agg($this->db, $merchantId, $start, $end, 'source', 4),
        ];
    }

    /**
     * @return array<int, array<string, mixed>>
     */
    private function branches(int $merchantId, string $start, string $end): array
    {
        $rows = $this->db->table('tbl_orders o')
            ->select("COALESCE(ou.nama_outlet, 'Tanpa Outlet') AS name, COUNT(*) AS order_count, COALESCE(SUM(o.total),0) AS total", false)
            ->join('tbl_outlets ou', 'ou.id = o.outlet_id', 'left')
            ->where('o.merchant_id', $merchantId)
            ->where('o.status', 2)
            ->where('o.tgl_order >=', $start)
            ->where('o.tgl_order <=', $end)
            ->groupBy('ou.id')
            ->orderBy('total', 'DESC')
            ->get()->getResultArray();

        $sum = array_sum(array_map(static fn ($r) => (float) $r['total'], $rows)) ?: 1;

        return array_map(static fn ($r) => [
            'name'        => (string) $r['name'],
            'order_count' => (int) $r['order_count'],
            'total'       => (float) $r['total'],
            'percent'     => round((float) $r['total'] / $sum * 100, 1),
        ], $rows);
    }

    /**
     * @return array<int, array<string, mixed>>
     */
    private function closings(int $merchantId): array
    {
        $rows = $this->db->table('tbl_closings c')
            ->select('c.shift_number, u.name AS cashier_name, c.is_closing, c.discrepancy', false)
            ->join('tbl_users u', 'u.id = c.user_id', 'left')
            ->where('c.merchant_id', $merchantId)
            ->orderBy('c.opened_at', 'DESC')
            ->limit(10)
            ->get()->getResultArray();

        return array_map(static fn ($r) => [
            'shift_number'  => (int) ($r['shift_number'] ?? 1),
            'cashier_name'  => (string) ($r['cashier_name'] ?? '-'),
            'is_closing'    => (bool) ($r['is_closing'] ?? false),
            'discrepancy'   => (float) ($r['discrepancy'] ?? 0),
        ], $rows);
    }

    /**
     * @return array{token_balance:int}
     */
    private function billing(int $merchantId): array
    {
        $row = $this->db->table('tbl_merchants')
            ->select('token_balance')
            ->where('id', $merchantId)
            ->get()->getRowArray();

        return ['token_balance' => (int) ($row['token_balance'] ?? 0)];
    }
}
