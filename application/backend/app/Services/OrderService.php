<?php

declare(strict_types=1);

namespace App\Services;

use CodeIgniter\Database\BaseConnection;

/**
 * Daftar & detail penjualan (order) untuk halaman Riwayat Penjualan mobile.
 */
class OrderService
{
    private BaseConnection $db;

    public function __construct()
    {
        $this->db = db_connect();
    }

    /**
     * Daftar order dalam rentang tanggal, dengan filter status & pencarian.
     *
     * @return array<int, array<string, mixed>>
     */
    public function list(int $merchantId, string $from, string $to, ?int $status, ?string $q, int $limit = 100, ?string $payment = null): array
    {
        [$start, $end] = DateRange::normalize($from, $to);
        $limit = max(1, min($limit, 500));

        $builder = $this->db->table('tbl_orders o')
            ->select('o.order_id, o.order_no, o.status, o.total, o.tgl_order, o.sync_status, '
                . 'o.pembayaran_via, o.jumlah_item, o.sumber, o.customer_name, o.queue_number, '
                . 'u.name AS cashier_name, ou.nama_outlet')
            ->join('tbl_users u', 'u.id = o.created_by', 'left')
            ->join('tbl_outlets ou', 'ou.id = o.outlet_id', 'left')
            ->where('o.merchant_id', $merchantId)
            ->where('o.tgl_order >=', $start)
            ->where('o.tgl_order <=', $end);

        if ($status !== null) {
            $builder->where('o.status', $status);
        }

        if ($q !== null && $q !== '') {
            $builder->groupStart()
                ->like('o.order_no', $q)
                ->orLike('o.customer_name', $q)
                ->groupEnd();
        }

        // Filter metode pembayaran (semua/selesai/void tetap lewat `status`).
        if ($payment !== null && $payment !== '') {
            $p = strtolower(trim($payment));
            if ($p === 'qris') {
                $builder->where("LOWER(COALESCE(o.pembayaran_via, '')) LIKE '%qris%'", null, false);
            } elseif ($p === 'tunai' || $p === 'cash') {
                $builder->where("LOWER(COALESCE(o.pembayaran_via, '')) IN ('tunai','cash','cod')", null, false);
            }
        }

        $rows = $builder->orderBy('o.tgl_order', 'DESC')
            ->limit($limit)
            ->get()->getResultArray();

        return array_map(fn ($r) => [
            'order_id'       => (int) $r['order_id'],
            'order_no'       => (string) $r['order_no'],
            'status'         => (int) $r['status'],
            'total'          => (float) $r['total'],
            'tgl_order'      => $this->isoUtc($r['tgl_order']),
            'sync_status'    => (int) $r['sync_status'],
            'pembayaran_via' => $r['pembayaran_via'],
            'jumlah_item'    => (int) $r['jumlah_item'],
            'sumber'         => $r['sumber'],
            'customer_name'  => $r['customer_name'],
            'queue_number'   => $r['queue_number'] !== null ? (int) $r['queue_number'] : null,
            'cashier_name'   => $r['cashier_name'],
            'nama_outlet'    => $r['nama_outlet'],
        ], $rows);
    }

    /**
     * Format datetime MySQL (sudah UTC, karena sesi koneksi dipaksa +00:00)
     * menjadi ISO-8601 berakhiran 'Z' agar klien Dart bisa
     * `DateTime.parse(...).toLocal()` menampilkan waktu lokal yang benar.
     */
    private function isoUtc(?string $value): ?string
    {
        if ($value === null || trim($value) === '') {
            return null;
        }

        $ts = strtotime(trim($value) . ' UTC');
        if ($ts === false) {
            return $value;
        }

        return gmdate('Y-m-d\TH:i:s\Z', $ts);
    }

    /**
     * Detail satu order (header + baris item).
     *
     * @return array<string, mixed>|null
     */
    public function detail(int $merchantId, int $orderId): ?array
    {
        $header = $this->db->table('tbl_orders o')
            ->select('o.order_id, o.order_no, o.status, o.tgl_order, o.sub_total, o.discount_pct, '
                . 'o.discount, o.vat, o.total, o.pembayaran_via, o.jumlah_item, o.sumber, '
                . 'o.queue_number, o.customer_name, o.sync_status, '
                . 'u.name AS cashier_name, ou.nama_outlet')
            ->join('tbl_users u', 'u.id = o.created_by', 'left')
            ->join('tbl_outlets ou', 'ou.id = o.outlet_id', 'left')
            ->where('o.merchant_id', $merchantId)
            ->where('o.order_id', $orderId)
            ->get()->getRowArray();

        if ($header === null) {
            return null;
        }

        $details = $this->db->table('tbl_order_details')
            ->select('id_detail, product_id, nama_product, qty, harga, sub_total, discount_pct, discount, total_details, is_void, keterangan')
            ->where('id_order', $orderId)
            ->orderBy('id_detail', 'ASC')
            ->get()->getResultArray();

        return [
            'order_id'       => (int) $header['order_id'],
            'order_no'       => (string) $header['order_no'],
            'status'         => (int) $header['status'],
            'tgl_order'      => $this->isoUtc($header['tgl_order']),
            'sub_total'      => (float) $header['sub_total'],
            'discount_pct'   => (int) $header['discount_pct'],
            'discount'       => (float) $header['discount'],
            'vat'            => (float) $header['vat'],
            'total'          => (float) $header['total'],
            'pembayaran_via' => $header['pembayaran_via'],
            'jumlah_item'    => (int) $header['jumlah_item'],
            'sumber'         => $header['sumber'],
            'queue_number'   => $header['queue_number'] !== null ? (int) $header['queue_number'] : null,
            'customer_name'  => $header['customer_name'],
            'sync_status'    => (int) $header['sync_status'],
            'cashier_name'   => $header['cashier_name'],
            'nama_outlet'    => $header['nama_outlet'],
            'details'        => array_map(static fn ($d) => [
                'id_detail'     => (int) $d['id_detail'],
                'product_id'    => (int) $d['product_id'],
                'nama_product'  => $d['nama_product'],
                'qty'           => (int) $d['qty'],
                'harga'         => (float) $d['harga'],
                'sub_total'     => (float) $d['sub_total'],
                'discount_pct'  => (int) $d['discount_pct'],
                'discount'      => (float) $d['discount'],
                'total_details' => (float) $d['total_details'],
                'is_void'       => (int) $d['is_void'],
                'keterangan'    => $d['keterangan'],
            ], $details),
        ];
    }

    /**
     * Batalkan (void) order. Idempotent bila sudah berstatus 9.
     */
    public function voidOrder(int $merchantId, int $orderId): bool
    {
        $order = $this->db->table('tbl_orders')
            ->select('order_id, status')
            ->where('merchant_id', $merchantId)
            ->where('order_id', $orderId)
            ->get()->getRowArray();

        if ($order === null) {
            return false;
        }

        if ((int) $order['status'] === 9) {
            return true;
        }

        $this->db->table('tbl_orders')
            ->where('merchant_id', $merchantId)
            ->where('order_id', $orderId)
            ->update(['status' => 9]);

        return true;
    }
}
