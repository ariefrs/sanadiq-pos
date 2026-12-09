<?php

declare(strict_types=1);

namespace App\Services;

use CodeIgniter\Database\BaseConnection;

/**
 * Logika bisnis panel admin Super Admin (role_id = 1).
 *
 * Mengelola: dashboard KPI, daftar merchant & penyesuaian token, CRUD paket
 * top-up, daftar invoice (semua merchant), log sinkronisasi, dan notifikasi.
 * Penyesuaian saldo token SELALU atomik (transaksi + SELECT ... FOR UPDATE)
 * dan mencatat jejak ke tbl_logs.
 */
class AdminService
{
    private BaseConnection $db;

    public function __construct()
    {
        $this->db = db_connect();
    }

    // ---------------------------------------------------------------------
    // Dashboard
    // ---------------------------------------------------------------------

    /**
     * @return array<string, mixed>
     */
    public function dashboard(): array
    {
        $today = date('Y-m-d 00:00:00');
        $since14 = date('Y-m-d 00:00:00', time() - 14 * 86400);
        $monthStart = date('Y-m-01 00:00:00');

        $syncedToday = (int) ($this->db->table('tbl_orders')
            ->where('sync_status', 1)
            ->where('created_at >=', $today)
            ->countAllResults());

        $synced14 = (int) ($this->db->table('tbl_orders')
            ->where('sync_status', 1)
            ->where('created_at >=', $since14)
            ->countAllResults());

        $tokensCirculating = (int) ($this->db->table('tbl_merchants')
            ->selectSum('token_balance', 'total')
            ->where('token_balance >', 0)
            ->get()
            ->getRowArray()['total'] ?? 0);

        $topupRevenue = $this->db->table('tbl_topup_invoices')
            ->selectSum('amount_paid', 'total')
            ->where('payment_status', 'verified')
            ->where('verified_at >=', $monthStart)
            ->get()
            ->getRowArray()['total'] ?? '0.00';

        $merchantsTotal = (int) $this->db->table('tbl_merchants')->countAllResults();
        $merchantsActive = (int) $this->db->table('tbl_merchants')->where('status', 1)->countAllResults();
        $merchantsLow = (int) $this->db->table('tbl_merchants')->where('billing_state', 1)->countAllResults();
        $merchantsDepleted = (int) $this->db->table('tbl_merchants')->where('token_balance <=', 0)->countAllResults();

        return [
            'synced_today'       => $syncedToday,
            'synced_orders_14d'  => $synced14,
            'tokens_circulating' => $tokensCirculating,
            'topup_revenue_month' => (string) $topupRevenue,
            'merchants_total'    => $merchantsTotal,
            'merchants_active'   => $merchantsActive,
            'merchants_low'      => $merchantsLow,
            'merchants_depleted' => $merchantsDepleted,
            'orders_vs_tokens'   => $this->ordersVsTokens(),
        ];
    }

    /**
     * @return array<int, array{date:string, orders:int, tokens:int}>
     */
    private function ordersVsTokens(): array
    {
        $rows = $this->db->query(
            'SELECT DATE(o.created_at) AS d, COUNT(*) AS orders,
                    COALESCE(SUM(b.total_tokens), 0) AS tokens
             FROM tbl_orders o
             LEFT JOIN tbl_order_billings b ON b.order_id = o.order_id
             WHERE o.sync_status = 1 AND o.created_at >= ?
             GROUP BY DATE(o.created_at)
             ORDER BY d ASC',
            [date('Y-m-d', time() - 14 * 86400)]
        )->getResultArray();

        return array_map(static fn (array $r) => [
            'date'   => (string) $r['d'],
            'orders' => (int) $r['orders'],
            'tokens' => (int) $r['tokens'],
        ], $rows);
    }

    // ---------------------------------------------------------------------
    // Merchant
    // ---------------------------------------------------------------------

    /**
     * @return array<int, array>
     */
    public function listMerchants(?string $status = null): array
    {
        $builder = $this->db->table('tbl_merchants m')
            ->select('m.id, m.name, m.code, m.token_balance, m.billing_state, m.status, m.created_at,
                      (SELECT COUNT(*) FROM tbl_outlets o WHERE o.merchant_id = m.id) AS outlets,
                      (SELECT MAX(created_at) FROM tbl_orders ord WHERE ord.merchant_id = m.id) AS last_sync_at')
            ->orderBy('m.id', 'ASC');

        if ($status !== null && $status !== 'all') {
            match ($status) {
                'active'    => $builder->where('m.billing_state', 0),
                'low'       => $builder->where('m.billing_state', 1),
                'suspended' => $builder->where('m.billing_state', 3),
                'depleted'  => $builder->where('m.token_balance <=', 0),
                default     => null,
            };
        }

        return array_map(fn (array $r) => $this->castMerchant($r), $builder->get()->getResultArray());
    }

    /**
     * @return array<string, mixed>
     */
    private function castMerchant(array $r): array
    {
        return [
            'id'                 => (int) $r['id'],
            'name'               => (string) $r['name'],
            'code'               => (string) $r['code'],
            'outlets'            => (int) $r['outlets'],
            'token_balance'      => (int) $r['token_balance'],
            'billing_state'      => (int) $r['billing_state'],
            'billing_state_label' => $this->billingStateLabel((int) $r['billing_state']),
            'status'             => (int) $r['status'] === 1,
            'last_sync_at'       => $r['last_sync_at'] ?? null,
            'created_at'         => (string) $r['created_at'],
        ];
    }

    /**
     * Penyesuaian saldo token merchant (atomik + tercatat di tbl_logs).
     *
     * @return array{balance_before:int, balance_after:int, log_id:int}
     */
    public function adjustTokens(int $merchantId, int $amount, string $note, ?string $reference, int $adminId): array
    {
        if ($amount === 0) {
            throw new \RuntimeException('Jumlah token tidak boleh nol.');
        }

        $this->db->transBegin();

        try {
            $merchant = $this->db->query(
                'SELECT token_balance FROM tbl_merchants WHERE id = ? FOR UPDATE',
                [$merchantId]
            )->getRowArray();

            if ($merchant === null) {
                $this->db->transRollback();
                throw new \RuntimeException('Merchant tidak ditemukan.');
            }

            $before = (int) $merchant['token_balance'];
            $after = $before + $amount;

            $this->db->table('tbl_merchants')->where('id', $merchantId)->update([
                'token_balance' => $after,
                'billing_state' => $this->billingStateFor($after),
            ]);

            $this->db->table('tbl_logs')->insert([
                'merchant_id'    => $merchantId,
                'user_id'        => $adminId,
                'type'           => 'adjustment',
                'description'    => $note,
                'amount'         => $amount,
                'order_count'    => 0,
                'balance_before' => $before,
                'balance_after'  => $after,
                'reference_id'   => $reference,
            ]);

            $logId = (int) $this->db->insertID();

            $this->db->transCommit();
        } catch (\Throwable $e) {
            $this->db->transRollback();
            throw $e;
        }

        return ['balance_before' => $before, 'balance_after' => $after, 'log_id' => $logId];
    }

    /**
     * @return array<int, array>
     */
    public function merchantLogs(int $merchantId): array
    {
        return $this->db->table('tbl_logs')
            ->where('merchant_id', $merchantId)
            ->orderBy('id', 'DESC')
            ->limit(100)
            ->get()
            ->getResultArray();
    }

    // ---------------------------------------------------------------------
    // Paket top-up (CRUD)
    // ---------------------------------------------------------------------

    /**
     * @return array<int, array>
     */
    public function listPackages(): array
    {
        return $this->db->table('tbl_topup_packages')
            ->orderBy('sort_order', 'ASC')
            ->get()
            ->getResultArray();
    }

    /**
     * @param array<string, mixed> $data
     * @return array
     */
    public function createPackage(array $data): array
    {
        $data = $this->resolvePricing($data);

        $this->db->table('tbl_topup_packages')->insert($data);
        cache()->delete('topup_packages');

        return $this->db->table('tbl_topup_packages')
            ->where('id', (int) $this->db->insertID())
            ->get()
            ->getRowArray();
    }

    /**
     * @param array<string, mixed> $data
     * @return array|null
     */
    public function updatePackage(int $id, array $data): ?array
    {
        $data = $this->resolvePricing($data);

        $this->db->table('tbl_topup_packages')->where('id', $id)->update($data);
        cache()->delete('topup_packages');

        return $this->db->table('tbl_topup_packages')->where('id', $id)->get()->getRowArray();
    }

    /**
     * Soft-delete (nonaktifkan) agar invoice historis tetap valid.
     */
    public function deletePackage(int $id): void
    {
        $this->db->table('tbl_topup_packages')->where('id', $id)->update(['is_active' => 0]);
        cache()->delete('topup_packages');
    }

    // ---------------------------------------------------------------------
    // Invoice top-up (semua merchant)
    // ---------------------------------------------------------------------

    /**
     * @return array<int, array>
     */
    public function listInvoices(?string $status = null): array
    {
        $builder = $this->db->table('tbl_topup_invoices i')
            ->select('i.*, m.name AS merchant_name, m.code AS merchant_code')
            ->join('tbl_merchants m', 'm.id = i.merchant_id', 'left')
            ->orderBy('i.id', 'DESC');

        if ($status !== null && $status !== 'all') {
            // 'pending' = antrean kerja admin: belum dibayar + bukti sudah
            // dilampirkan (menunggu verifikasi).
            $map = [
                'verified' => ['verified'],
                'pending'  => ['pending', 'waiting_verification'],
                'expired'  => ['expired', 'rejected'],
            ];
            if (isset($map[$status])) {
                $builder->whereIn('i.payment_status', $map[$status]);
            }
        }

        return $builder->get()->getResultArray();
    }

    // ---------------------------------------------------------------------
    // Log sinkronisasi & order
    // ---------------------------------------------------------------------

    /**
     * @return array<int, array>
     */
    public function listSyncLogs(?string $status = null): array
    {
        $builder = $this->db->table('tbl_orders o')
            ->select('o.order_id, o.client_uuid, o.total, o.status AS order_status,
                      o.sync_status, o.created_at AS offline_at,
                      m.name AS merchant_name, d.device_code,
                      COALESCE(b.total_tokens, 0) AS token_deducted')
            ->join('tbl_merchants m', 'm.id = o.merchant_id', 'left')
            ->join('tbl_devices d', 'd.id = o.device_id', 'left')
            ->join('tbl_order_billings b', 'b.order_id = o.order_id', 'left')
            ->orderBy('o.order_id', 'DESC')
            ->limit(200);

        if ($status !== null && $status !== 'all') {
            match ($status) {
                'completed' => $builder->where('o.status', 2),
                'void'      => $builder->where('o.status', 9),
                'duplicate' => $builder->where('o.sync_status', 2),
                default     => null,
            };
        }

        return $builder->get()->getResultArray();
    }

    // ---------------------------------------------------------------------
    // Notifikasi & broadcast
    // ---------------------------------------------------------------------

    /**
     * @return array<int, array>
     */
    public function listNotifications(?string $type = null): array
    {
        $builder = $this->db->table('tbl_inboxes n')
            ->select('n.id, n.notification_type, n.title, n.status, n.created_at AS sent_at,
                      m.name AS recipient')
            ->join('tbl_merchants m', 'm.id = n.merchant_id', 'left')
            ->orderBy('n.id', 'DESC')
            ->limit(200);

        if ($type !== null && $type !== 'all') {
            if ($type === 'unread') {
                $builder->where('n.status', 0);
            } else {
                $builder->where('n.notification_type', $type);
            }
        }

        return $builder->get()->getResultArray();
    }

    /**
     * Broadcast notifikasi ke seluruh Owner (role_id=2) merchant aktif.
     *
     * @return int jumlah penerima
     */
    public function broadcast(string $title, string $message, int $adminId): int
    {
        $owners = $this->db->table('tbl_users')
            ->where('role_id', 2)
            ->where('status', 1)
            ->where('merchant_id IS NOT NULL')
            ->get()
            ->getResultArray();

        $count = 0;

        foreach ($owners as $owner) {
            if ($owner['merchant_id'] === null) {
                continue;
            }
            $this->db->table('tbl_inboxes')->insert([
                'merchant_id'       => (int) $owner['merchant_id'],
                'from_user_id'      => $adminId,
                'to_user_id'        => (int) $owner['id'],
                'notification_type' => 'broadcast',
                'title'             => $title,
                'message'           => $message,
                'status'            => 0,
            ]);
            $count++;
        }

        return $count;
    }

    // ---------------------------------------------------------------------
    // Helper
    // ---------------------------------------------------------------------

    private function billingStateLabel(int $state): string
    {
        return match ($state) {
            1       => 'low',
            2       => 'grace',
            3       => 'suspended',
            default => 'active',
        };
    }

    private function billingStateFor(int $balance): int
    {
        if ($balance < 0) {
            return 2; // grace
        }
        if ($balance < (int) env('LOW_TOKEN_DEFAULT', 50)) {
            return 1; // low
        }

        return 0; // active
    }

    /**
     * Nilai PRICE_PER_TOKEN dari env (default 5). Minimal 1 untuk mencegah
     * pembagian nol.
     */
    private function pricePerToken(): int
    {
        $value = (int) ((float) env('PRICE_PER_TOKEN', '5'));

        return $value > 0 ? $value : 5;
    }

    /**
     * Hitung token dan harga jual dari price_before + discount_pct.
     *
     * - tokens = floor(price_before / PRICE_PER_TOKEN)
     * - price  = (100 - discount_pct) / 100 * price_before
     *
     * @param array<string, mixed> $data
     * @return array<string, mixed>
     */
    private function resolvePricing(array $data): array
    {
        $priceBefore = (float) ($data['price_before'] ?? 0);
        $discountPct = (int) ($data['discount_pct'] ?? 0);
        $perToken = $this->pricePerToken();

        $data['tokens'] = (int) floor($priceBefore / $perToken);
        $data['price'] = number_format(
            ($priceBefore * (100 - $discountPct)) / 100,
            2,
            '.',
            ''
        );

        return $data;
    }
}