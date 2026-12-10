<?php

declare(strict_types=1);

namespace App\Services;

use CodeIgniter\Database\BaseConnection;

/**
 * Buka/tutup shift kasir + rekonsiliasi kas (`tbl_closings`).
 *
 * Catatan integrasi: order offline belum tentu membawa `closing_id`, jadi
 * total penjualan shift dihitung dari `tbl_orders` pada jendela waktu shift
 * untuk outlet + kasir (user) yang sama, status sukses (2). Snapshot total
 * disimpan saat shift ditutup; untuk shift yang masih terbuka, angka dihitung
 * langsung (live) agar kartu di aplikasi selalu terkini.
 */
class ClosingService
{
    private BaseConnection $db;

    public function __construct()
    {
        $this->db = db_connect();
    }

    /**
     * Daftar shift milik merchant (terbaru dulu).
     *
     * @return array<int, array<string, mixed>>
     */
    public function list(int $merchantId, int $limit = 50): array
    {
        $limit = max(1, min($limit, 200));

        $rows = $this->db->table('tbl_closings c')
            ->select(
                'c.id, c.outlet_id, c.user_id, c.closing_no, c.shift_number, '
                . 'c.opening_cash, c.total_sales_cash, c.total_sales_non_cash, '
                . 'c.actual_cash_on_hand, c.discrepancy, c.is_closing, '
                . 'c.opened_at, c.closed_at, c.notes, '
                . 'u.name AS cashier_name, o.nama_outlet',
                false
            )
            ->join('tbl_users u', 'u.id = c.user_id', 'left')
            ->join('tbl_outlets o', 'o.id = c.outlet_id', 'left')
            ->where('c.merchant_id', $merchantId)
            ->orderBy('c.opened_at', 'DESC')
            ->limit($limit)
            ->get()
            ->getResultArray();

        foreach ($rows as &$row) {
            $isOpen = (int) ($row['is_closing'] ?? 0) === 0;

            if ($isOpen) {
                // Shift terbuka: hitung penjualan berjalan agar kartu menampilkan
                // angka terkini sebelum rekonsiliasi.
                [$cash, $nonCash] = $this->salesForWindow(
                    $merchantId,
                    (int) $row['outlet_id'],
                    (int) $row['user_id'],
                    (string) $row['opened_at'],
                    null
                );
                $row['total_sales_cash']     = $cash;
                $row['total_sales_non_cash'] = $nonCash;
            }

            $row = $this->castClosing($row);
        }

        return $rows;
    }

    /**
     * Buka shift baru untuk outlet + kasir aktif.
     *
     * @param array{outlet_id?:int, opening_cash?:float|int|string, shift_number?:int} $data
     * @return array<string, mixed>
     */
    public function open(int $merchantId, int $userId, array $data): array
    {
        $outletId    = (int) ($data['outlet_id'] ?? 0);
        $openingCash = (float) ($data['opening_cash'] ?? 0);
        $shiftNumber = (int) ($data['shift_number'] ?? 1);

        if ($outletId <= 0) {
            throw new \InvalidArgumentException('Outlet wajib dipilih.');
        }
        if ($shiftNumber < 1 || $shiftNumber > 3) {
            throw new \InvalidArgumentException('Nomor shift tidak valid (1, 2, atau 3).');
        }
        if ($openingCash < 0) {
            throw new \InvalidArgumentException('Modal awal tidak boleh negatif.');
        }

        $outlet = $this->db->table('tbl_outlets')
            ->select('id, outlet_code, nama_outlet')
            ->where('id', $outletId)
            ->where('merchant_id', $merchantId)
            ->get()->getRowArray();

        if ($outlet === null) {
            throw new \InvalidArgumentException('Outlet tidak ditemukan untuk merchant ini.');
        }

        // Satu kasir hanya boleh punya satu shift terbuka per outlet.
        $existing = $this->db->table('tbl_closings')
            ->where('merchant_id', $merchantId)
            ->where('outlet_id', $outletId)
            ->where('user_id', $userId)
            ->where('is_closing', 0)
            ->countAllResults();

        if ($existing > 0) {
            throw new \RuntimeException('Masih ada shift terbuka untuk outlet ini. Tutup dulu sebelum membuka shift baru.');
        }

        $closingNo = $this->generateClosingNo($merchantId, (string) $outlet['outlet_code'], $outletId, $shiftNumber);

        $id = $this->db->table('tbl_closings')->insert([
            'merchant_id'           => $merchantId,
            'outlet_id'             => $outletId,
            'user_id'               => $userId,
            'client_uuid'           => $this->uuidV4(),
            'closing_no'            => $closingNo,
            'shift_number'          => $shiftNumber,
            'opening_cash'          => $openingCash,
            'total_sales_cash'      => 0,
            'total_sales_non_cash'  => 0,
            'actual_cash_on_hand'   => 0,
            'discrepancy'           => 0,
            'is_closing'            => 0,
        ]);

        $row = $this->db->table('tbl_closings')
            ->where('id', (int) $id)
            ->get()->getRowArray();

        return $row !== null ? $this->castClosing($row) : ['id' => (int) $id, 'closing_no' => $closingNo];
    }

    /**
     * Tutup shift + hitung selisih kas fisik.
     *
     * Discrepancy = uang fisik di laci - (modal awal + penjualan tunai shift).
     * Nilai positif = lebih, negatif = kurang.
     *
     * @return array<string, mixed>|null
     */
    public function close(int $merchantId, int $id, float $actualCashOnHand): ?array
    {
        $closing = $this->db->table('tbl_closings')
            ->where('id', $id)
            ->where('merchant_id', $merchantId)
            ->get()->getRowArray();

        if ($closing === null) {
            return null;
        }
        if ((int) $closing['is_closing'] === 1) {
            throw new \RuntimeException('Shift ini sudah ditutup.');
        }

        $closedAt = date('Y-m-d H:i:s');

        [$cash, $nonCash] = $this->salesForWindow(
            $merchantId,
            (int) $closing['outlet_id'],
            (int) $closing['user_id'],
            (string) $closing['opened_at'],
            $closedAt
        );

        $openingCash  = (float) $closing['opening_cash'];
        $expectedCash = $openingCash + $cash;
        $discrepancy  = $actualCashOnHand - $expectedCash;

        $this->db->table('tbl_closings')
            ->where('id', $id)
            ->where('merchant_id', $merchantId)
            ->update([
                'total_sales_cash'     => $cash,
                'total_sales_non_cash' => $nonCash,
                'actual_cash_on_hand'  => $actualCashOnHand,
                'discrepancy'          => $discrepancy,
                'is_closing'           => 1,
                'closed_at'            => $closedAt,
            ]);

        $row = $this->db->table('tbl_closings')
            ->where('id', $id)
            ->get()->getRowArray();

        return $row !== null ? $this->castClosing($row) : null;
    }

    /**
     * Total penjualan tunai vs non-tunai pada jendela waktu tertentu.
     *
     * @return array{0:float, 1:float} [cash, non_cash]
     */
    private function salesForWindow(int $merchantId, int $outletId, int $userId, string $from, ?string $to): array
    {
        $builder = $this->db->table('tbl_orders')
            ->select(
                "COALESCE(SUM(CASE WHEN LOWER(COALESCE(pembayaran_via, '')) IN ('tunai','cash','cod') THEN total ELSE 0 END), 0) AS cash_total, "
                . "COALESCE(SUM(CASE WHEN LOWER(COALESCE(pembayaran_via, '')) IN ('tunai','cash','cod') THEN 0 ELSE total END), 0) AS non_cash_total",
                false
            )
            ->where('merchant_id', $merchantId)
            ->where('outlet_id', $outletId)
            ->where('created_by', $userId)
            ->where('status', 2)
            ->where('tgl_order >=', $from);

        if ($to !== null) {
            $builder->where('tgl_order <=', $to);
        }

        $row = $builder->get()->getRowArray();

        return [
            (float) ($row['cash_total'] ?? 0),
            (float) ($row['non_cash_total'] ?? 0),
        ];
    }

    /**
     * `{MC}-CLS-{YYMMDD}-{OUT_2}-S{SHIFT}`; tambah sufiks bila bentrok.
     */
    private function generateClosingNo(int $merchantId, string $outletCode, int $outletId, int $shiftNumber): string
    {
        $merchant = $this->db->table('tbl_merchants')
            ->select('code')
            ->where('id', $merchantId)
            ->get()->getRowArray();
        $mc = (string) ($merchant['code'] ?? 'XXXX');

        $out2 = preg_match('/(\d{1,2})\s*$/', $outletCode, $m) === 1
            ? str_pad($m[1], 2, '0', STR_PAD_LEFT)
            : str_pad((string) ($outletId % 100), 2, '0', STR_PAD_LEFT);

        $base = sprintf('%s-CLS-%s-%s-S%d', $mc, date('ymd'), $out2, $shiftNumber);
        $candidate = $base;

        $suffix = 1;
        while ($this->db->table('tbl_closings')->where('closing_no', $candidate)->countAllResults() > 0) {
            $candidate = $base . '-' . $suffix;
            $suffix++;
        }

        return $candidate;
    }

    /**
     * @param array<string, mixed> $row
     * @return array<string, mixed>
     */
    private function castClosing(array $row): array
    {
        foreach (['opening_cash', 'total_sales_cash', 'total_sales_non_cash', 'actual_cash_on_hand', 'discrepancy'] as $f) {
            if (array_key_exists($f, $row)) {
                $row[$f] = (float) $row[$f];
            }
        }
        foreach (['id', 'outlet_id', 'user_id', 'shift_number', 'is_closing'] as $f) {
            if (array_key_exists($f, $row)) {
                $row[$f] = (int) $row[$f];
            }
        }

        return $row;
    }

    private function uuidV4(): string
    {
        $data = random_bytes(16);
        $data[6] = chr((ord($data[6]) & 0x0f) | 0x40);
        $data[8] = chr((ord($data[8]) & 0x3f) | 0x80);

        return vsprintf('%s%s-%s-%s-%s-%s%s%s', str_split(bin2hex($data), 4));
    }
}