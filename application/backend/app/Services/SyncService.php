<?php

declare(strict_types=1);

namespace App\Services;

use CodeIgniter\Database\BaseConnection;

/**
 * Mesin sinkronisasi batch order offline + pemotongan token.
 *
 * Idempotent berbasis `client_uuid` (dan `order_no` unik): pengiriman ulang
 * tidak menggandakan order maupun memotong token dua kali. Token dipotong
 * secara atomik (FOR UPDATE) hanya untuk order BARU ber-status sukses (2).
 */
class SyncService
{
    private BaseConnection $db;

    /** Cache lookup kode→id agar satu batch tidak query berulang. */
    private array $outletCache = [];
    private array $deviceCache = [];
    /** Cache outlet primer per user (kunci: merchantId|userId). */
    private array $primaryOutletCache = [];

    public function __construct()
    {
        $this->db = db_connect();
    }

    /**
     * Proses satu batch order dari perangkat kasir.
     *
     * @param int   $merchantId (dari JWT — sumber kebenaran tenant)
     * @param int   $userId     (dari JWT)
     * @param array<int, array<string, mixed>> $orders
     * @return array<string, mixed>
     */
    public function syncOrders(int $merchantId, int $userId, array $orders): array
    {
        $maxBatch = (int) env('SYNC_MAX_BATCH_SIZE', 50);

        $this->db->transBegin();

        try {
            $syncedUuids = [];
            $failedItems = [];
            $newSuccessfulOrderIds = [];

            // Pre-fetch client_uuid yang sudah ada dalam SATU query (hemat round-trip).
            $incomingUuids = array_values(array_unique(array_filter(array_map(
                static fn ($o) => trim((string) ($o['client_uuid'] ?? '')),
                $orders
            ))));
            $existingUuids = [];
            if ($incomingUuids !== []) {
                $rows = $this->db->table('tbl_orders')
                    ->select('client_uuid')
                    ->whereIn('client_uuid', $incomingUuids)
                    ->get()
                    ->getResultArray();
                foreach ($rows as $row) {
                    $existingUuids[$row['client_uuid']] = true;
                }
            }

            // Lapis kedua idempotensi: `order_no` juga UNIQUE. Bila perangkat
            // mengirim ulang order yang sama dengan client_uuid baru (mis.
            // draft yang dibuat ulang setelah menambah item tanpa cetak struk),
            // order itu HARUS dianggap sudah tersinkron — BUKAN memicu
            // duplicate-key yang gagal diam-diam lalu tetap memotong token.
            $incomingOrderNos = array_values(array_unique(array_filter(array_map(
                static fn ($o) => trim((string) ($o['order_no'] ?? '')),
                $orders
            ))));
            $existingOrderNos = [];
            if ($incomingOrderNos !== []) {
                $rows = $this->db->table('tbl_orders')
                    ->select('order_no')
                    ->whereIn('order_no', $incomingOrderNos)
                    ->get()
                    ->getResultArray();
                foreach ($rows as $row) {
                    $existingOrderNos[$row['order_no']] = true;
                }
            }

            // Klasifikasi: pisahkan order BARU dari yang sudah ada (idempotent).
            $newOrderRows = []; // baris header untuk insertBatch
            $newOrderMeta = []; // order baru (untuk detil + billing)

            foreach ($orders as $index => $order) {
                $clientUuid = trim((string) ($order['client_uuid'] ?? ''));
                $orderNo    = trim((string) ($order['order_no'] ?? ''));

                if ($clientUuid === '') {
                    $failedItems[] = ['index' => $index, 'reason' => 'client_uuid wajib.'];
                    continue;
                }

                if (
                    isset($existingUuids[$clientUuid])
                    || ($orderNo !== '' && isset($existingOrderNos[$orderNo]))
                ) {
                    $syncedUuids[] = $clientUuid;
                    continue;
                }

                $newOrderRows[] = $this->buildOrderRow($merchantId, $userId, $order);
                $newOrderMeta[] = $order;
                $syncedUuids[] = $clientUuid;
            }

            // Insert seluruh header order dalam SATU batch, lalu petakan ID
            // kontigu (auto-increment pada multi-row INSERT berurutan; insertID
            // mengembalikan ID baris pertama).
            if ($newOrderRows !== []) {
                // Di dalam transaksi, kegagalan query (mis. duplicate order_no)
                // TIDAK melempar exception — ia hanya log & return false. Tanpa
                // pengecekan ini, kode terus berjalan: stock ikut terpotong &
                // token ikut dipotong lalu di-commit, padahal order gagal masuk.
                // Maka gagal di titik ini harus memicu rollback total.
                $inserted = $this->db->table('tbl_orders')->insertBatch($newOrderRows);
                if ($inserted === false) {
                    throw new \RuntimeException('Gagal menyimpan header order (duplikat order_no atau kondisi unik lain).');
                }

                $firstOrderId = (int) $this->db->insertID();
                if ($firstOrderId <= 0) {
                    throw new \RuntimeException('Gagal membaca ID order hasil sinkronisasi.');
                }

                $detailRows = [];
                foreach ($newOrderMeta as $i => $order) {
                    $orderId = $firstOrderId + $i;

                    if ((int) ($order['status'] ?? 0) === 2) {
                        $newSuccessfulOrderIds[] = $orderId;

                        // Potong stok server untuk transaksi sukses + catat mutasi
                        // (OUT/sales) agar Dashboard "Keluar" & stok kritis akurat.
                        $this->decrementStock(
                            $merchantId,
                            (int) ($newOrderRows[$i]['outlet_id'] ?? 0),
                            $orderId,
                            ($order['details'] ?? $order['items'] ?? [])
                        );
                    }

                    foreach (($order['details'] ?? $order['items'] ?? []) as $item) {
                        $detailRows[] = $this->buildDetailRow($orderId, $item);
                    }
                }

                if ($detailRows !== []) {
                    $inserted = $this->db->table('tbl_order_details')->insertBatch($detailRows);
                    if ($inserted === false) {
                        throw new \RuntimeException('Gagal menyimpan detail order.');
                    }
                }
            }

            $billing = null;
            if ($newSuccessfulOrderIds !== []) {
                $billing = $this->billOrders($merchantId, $userId, $newSuccessfulOrderIds);
            }

            $this->db->transCommit();
        } catch (\Throwable $e) {
            $this->db->transRollback();
            throw $e;
        }

        return [
            'synced_uuids'   => $syncedUuids,
            'failed_items'   => $failedItems,
            'new_orders'     => count($syncedUuids),
            'billed_orders'  => count($newSuccessfulOrderIds),
            'billing_state'  => $billing['billing_state'] ?? null,
            'token_balance'  => $billing['token_balance'] ?? null,
            'drafted_tokens' => $billing['drafted_tokens'] ?? null,
        ];
    }

    /**
     * Susun baris header order (tanpa insert) untuk insertBatch.
     *
     * @return array<string, mixed>
     */
    private function buildOrderRow(int $merchantId, int $userId, array $order): array
    {
        $outletId = $this->resolveOrderOutletId($merchantId, $userId, $order);

        $deviceId = isset($order['device_id']) && $order['device_id'] !== null
            ? (int) $order['device_id']
            : $this->resolveDeviceId($outletId, isset($order['device_code']) ? (string) $order['device_code'] : null);

        return [
            'merchant_id'    => $merchantId,
            'outlet_id'      => $outletId,
            'device_id'      => $deviceId,
            'client_uuid'    => (string) $order['client_uuid'],
            'order_no'       => (string) ($order['order_no'] ?? ''),
            'tgl_order'      => $this->resolveTglOrder(isset($order['tgl_order']) ? (string) $order['tgl_order'] : null),
            'sub_total'      => (float) ($order['sub_total'] ?? 0),
            'discount_pct'   => (int) ($order['discount_pct'] ?? 0),
            'discount'       => (float) ($order['discount'] ?? 0),
            'vat'            => (float) ($order['vat'] ?? 0),
            'total'          => (float) ($order['total'] ?? 0),
            'pembayaran_via' => isset($order['pembayaran_via']) ? (string) $order['pembayaran_via'] : null,
            'status'         => (int) ($order['status'] ?? 2),
            'jumlah_item'    => (int) ($order['jumlah_item'] ?? 0),
            'sumber'         => isset($order['sumber']) ? (string) $order['sumber'] : 'Offline',
            'queue_number'   => isset($order['queue_number']) && $order['queue_number'] !== null && $order['queue_number'] !== '' ? (int) $order['queue_number'] : null,
            'customer_name'  => isset($order['customer_name']) ? (string) $order['customer_name'] : null,
            'sync_status'    => 1,
            'created_by'     => $userId,
            'platform'       => isset($order['platform']) ? (string) $order['platform'] : 'Mobile App',
        ];
    }

    /**
     * Petakan `tgl_order` dari klien (ISO-8601 UTC) ke string UTC `Y-m-d H:i:s`.
     * Bila kosong/tak lazim, pakai waktu sekarang agar kolom tetap valid.
     */
    private function resolveTglOrder(?string $value): string
    {
        $value = $value !== null ? trim($value) : '';
        if ($value === '') {
            return date('Y-m-d H:i:s');
        }

        try {
            $dt = new \DateTime($value, new \DateTimeZone('UTC'));

            return $dt->setTimezone(new \DateTimeZone('UTC'))->format('Y-m-d H:i:s');
        } catch (\Throwable) {
            return date('Y-m-d H:i:s');
        }
    }

    /**
     * Cari id outlet dari kode outlet milik merchant (fallback saat klien
     * mengirim `outlet_code` alih-alih `outlet_id`).
     */
    private function resolveOutletId(int $merchantId, ?string $code): ?int
    {
        $code = $code !== null ? trim($code) : '';
        if ($code === '') {
            return null;
        }
        if (array_key_exists($code, $this->outletCache)) {
            return $this->outletCache[$code];
        }

        $row = $this->db->table('tbl_outlets')
            ->select('id')
            ->where('merchant_id', $merchantId)
            ->where('outlet_code', $code)
            ->get()->getRowArray();

        return $this->outletCache[$code] = $row !== null ? (int) $row['id'] : null;
    }

    /**
     * Tentukan outlet untuk order SECARA OTORITATIF di server.
     *
     * Urutan: (1) `outlet_id` dari klien bila valid & milik merchant,
     * (2) lookup `outlet_code`, (3) outlet primer user (tbl_user_outlets),
     * (4) outlet aktif pertama merchant. Hasilnya tidak NULL selama merchant
     * punya outlet — mencegah `tbl_orders.outlet_id` kosong.
     */
    private function resolveOrderOutletId(int $merchantId, int $userId, array $order): ?int
    {
        $provided = isset($order['outlet_id']) && $order['outlet_id'] !== null
            ? (int) $order['outlet_id']
            : 0;

        if ($provided > 0) {
            $row = $this->db->table('tbl_outlets')
                ->select('id')
                ->where('id', $provided)
                ->where('merchant_id', $merchantId)
                ->get()->getRowArray();

            if ($row !== null) {
                return (int) $row['id'];
            }
        }

        $byCode = $this->resolveOutletId(
            $merchantId,
            isset($order['outlet_code']) ? (string) $order['outlet_code'] : null
        );

        return $byCode ?? $this->resolvePrimaryOutletId($merchantId, $userId);
    }

    /**
     * Outlet primer milik user (dari tbl_user_outlets), fallback ke outlet
     * aktif pertama merchant. Hasil di-cache per batch.
     */
    private function resolvePrimaryOutletId(int $merchantId, int $userId): ?int
    {
        $key = $merchantId . '|' . $userId;
        if (array_key_exists($key, $this->primaryOutletCache)) {
            return $this->primaryOutletCache[$key];
        }

        $row = $this->db->query(
            'SELECT outlet_id FROM tbl_user_outlets '
            . 'WHERE user_id = ? AND merchant_id = ? '
            . 'ORDER BY is_primary DESC, id ASC LIMIT 1',
            [$userId, $merchantId]
        )->getRowArray();

        if ($row !== null && (int) $row['outlet_id'] > 0) {
            return $this->primaryOutletCache[$key] = (int) $row['outlet_id'];
        }

        $fallback = $this->db->table('tbl_outlets')
            ->select('id')
            ->where('merchant_id', $merchantId)
            ->where('is_active', 1)
            ->orderBy('id', 'ASC')
            ->get()->getRowArray();

        return $this->primaryOutletCache[$key] = $fallback !== null ? (int) $fallback['id'] : null;
    }

    /**
     * Cari id device dari kode device dalam satu outlet.
     */
    private function resolveDeviceId(?int $outletId, ?string $code): ?int
    {
        $code = $code !== null ? trim($code) : '';
        if ($outletId === null || $code === '') {
            return null;
        }
        $key = $outletId . '|' . $code;
        if (array_key_exists($key, $this->deviceCache)) {
            return $this->deviceCache[$key];
        }

        $row = $this->db->table('tbl_devices')
            ->select('id')
            ->where('outlet_id', $outletId)
            ->where('device_code', $code)
            ->get()->getRowArray();

        return $this->deviceCache[$key] = $row !== null ? (int) $row['id'] : null;
    }

    /**
     * Susun satu baris detail (tanpa insert) untuk insertBatch.
     *
     * @param array<string, mixed> $item
     * @return array<string, mixed>
     */
    private function buildDetailRow(int $orderId, array $item): array
    {
        return [
            'id_order'      => $orderId,
            'product_id'    => (int) ($item['product_id'] ?? 0),
            'nama_product'  => isset($item['nama_product']) ? (string) $item['nama_product'] : null,
            'qty'           => (int) ($item['qty'] ?? 0),
            'harga'         => (float) ($item['harga'] ?? 0),
            'sub_total'     => (float) ($item['sub_total'] ?? 0),
            'discount_pct'  => (int) ($item['discount_pct'] ?? 0),
            'discount'      => (float) ($item['discount'] ?? 0),
            'total_details' => (float) ($item['total_details'] ?? 0),
            'is_void'       => (int) ($item['is_void'] ?? 0),
            'keterangan'    => isset($item['keterangan']) ? (string) $item['keterangan'] : null,
        ];
    }

    /**
     * Potong stok produk untuk order sukses + catat mutasi stok (OUT/sales).
     * Idempotent secara alami karena hanya dipanggil untuk order BARU
     * (order yang sudah ada dilewati lewat filter `client_uuid`).
     *
     * @param array<int, array<string, mixed>> $items
     */
    private function decrementStock(int $merchantId, int $outletId, int $orderId, array $items): void
    {
        foreach ($items as $item) {
            $productId = (int) ($item['product_id'] ?? 0);
            $qty       = (float) ($item['qty'] ?? 0);

            if ($productId <= 0 || $qty <= 0) {
                continue;
            }
            if ((int) ($item['is_void'] ?? 0) === 1) {
                continue;
            }

            // Kunci baris produk agar dua order paralel tidak menyebabkan nilai
            // balapan (lost update).
            $product = $this->db->query(
                'SELECT stok_saat_ini FROM tbl_products WHERE id = ? AND merchant_id = ? FOR UPDATE',
                [$productId, $merchantId]
            )->getRowArray();

            if ($product === null) {
                continue; // Produk tidak ada / bukan milik merchant — lewati.
            }

            $before = (float) $product['stok_saat_ini'];
            $after  = $before - $qty;

            $this->db->table('tbl_products')
                ->where('id', $productId)
                ->where('merchant_id', $merchantId)
                ->update(['stok_saat_ini' => $after]);

            if ($outletId > 0) {
                $this->db->table('tbl_stock_mutations')->insert([
                    'merchant_id'  => $merchantId,
                    'outlet_id'    => $outletId,
                    'product_id'   => $productId,
                    'type'         => 1, // OUT
                    'source'       => 1, // sales
                    'reference_id' => $orderId,
                    'qty'          => $qty,
                    'balance_after' => $after,
                ]);
            }
        }
    }

    /**
     * Pemotongan token atomik untuk batch order sukses + catat billing & log.
     *
     * @param int[] $orderIds
     * @return array{billing_state:int, token_balance:int, drafted_tokens:int}
     */
    private function billOrders(int $merchantId, int $userId, array $orderIds): array
    {
        // Pessimistic lock baris merchant — cegah race condition.
        $merchant = $this->db->query(
            'SELECT token_balance, token_debt_limit, low_token_threshold '
            . 'FROM tbl_merchants WHERE id = ? FOR UPDATE',
            [$merchantId]
        )->getRowArray();

        if ($merchant === null) {
            throw new \RuntimeException('Merchant tidak ditemukan.');
        }

        $cost = (new SettingsService())->perOrderTokenCost($merchantId);
        $count = count($orderIds);
        $totalDeduction = $cost['total_tokens'] * $count;

        $balanceBefore = (int) $merchant['token_balance'];
        $balanceAfter = $balanceBefore - $totalDeduction;
        $debtLimit = (int) $merchant['token_debt_limit'];
        $lowThreshold = (int) $merchant['low_token_threshold'];

        $billingState = $this->computeBillingState($balanceAfter, $lowThreshold, $debtLimit);

        $this->db->table('tbl_merchants')->where('id', $merchantId)->update([
            'token_balance'  => $balanceAfter,
            'billing_state'  => $billingState,
            'last_billed_at' => date('Y-m-d H:i:s'),
        ]);

        $this->db->table('tbl_logs')->insert([
            'merchant_id'    => $merchantId,
            'user_id'        => $userId,
            'type'           => 'batch_order_deduction',
            'description'    => "Pemotongan token untuk {$count} order sukses (sync batch).",
            'amount'         => -$totalDeduction,
            'order_count'    => $count,
            'balance_before' => $balanceBefore,
            'balance_after'  => $balanceAfter,
        ]);

        $logId = (int) $this->db->insertID();

        foreach ($orderIds as $orderId) {
            $inserted = $this->db->table('tbl_order_billings')->insert([
                'merchant_id'    => $merchantId,
                'order_id'       => $orderId,
                'base_tokens'    => $cost['base_tokens'],
                'feature_tokens' => $cost['feature_tokens'],
                'total_tokens'   => $cost['total_tokens'],
                'log_id'         => $logId,
            ]);

            // Gagal menulis baris billing = token sudah terpotong tanpa jejak
            // per-order. Jangan biarkan kegagalan ini lewat diam-diam.
            if ($inserted === false) {
                throw new \RuntimeException('Gagal mencatat billing order.');
            }
        }

        if ($balanceAfter <= 0) {
            $this->notifyLowBalance($merchantId, $balanceAfter);
        }

        return [
            'billing_state'  => $billingState,
            'token_balance'  => $balanceAfter,
            'drafted_tokens' => $totalDeduction,
        ];
    }

    private function computeBillingState(int $balance, int $lowThreshold, int $debtLimit): int
    {
        if ($balance <= -$debtLimit) {
            return 3; // suspended
        }
        if ($balance < 0) {
            return 2; // grace
        }
        if ($balance < $lowThreshold) {
            return 1; // low
        }

        return 0; // active
    }

    private function notifyLowBalance(int $merchantId, int $balanceAfter): void
    {
        $owners = $this->db->table('tbl_users')
            ->where('merchant_id', $merchantId)
            ->where('role_id', 2)
            ->where('status', 1)
            ->get()
            ->getResultArray();

        foreach ($owners as $owner) {
            $this->db->table('tbl_inboxes')->insert([
                'merchant_id' => $merchantId,
                'to_user_id'  => (int) $owner['id'],
                'title'       => 'Saldo token menipis',
                'message'     => "Saldo token Anda tersisa {$balanceAfter}. Segera lakukan top-up.",
                'status'      => 0,
            ]);
        }
    }
}