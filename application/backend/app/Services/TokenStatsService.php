<?php

declare(strict_types=1);

namespace App\Services;

use CodeIgniter\Database\BaseConnection;

/**
 * Statistik & log mutasi token merchant.
 *
 * Output dipetakan 1:1 ke model Dart `TokenStats` (halaman Statistik) dan
 * `TokenLogEntry` (halaman Log Mutasi).
 */
class TokenStatsService
{
    private BaseConnection $db;

    public function __construct()
    {
        $this->db = db_connect();
    }

    /**
     * @return array<string, mixed>
     */
    public function stats(int $merchantId, string $range, ?string $from, ?string $to): array
    {
        if ($from !== null || $to !== null) {
            [$start, $end] = DateRange::normalize($from, $to, 30);
            $days = max(1, (int) ceil((strtotime($end) - strtotime($start)) / 86400) + 1);
        } else {
            [$start, $end] = DateRange::preset($range);
            $days = max(1, (int) ceil((strtotime($end) - strtotime($start)) / 86400));
        }

        // Ringkasan mutasi & order dalam rentang.
        $logAgg = $this->db->table('tbl_logs')
            ->select('COUNT(*) AS entries, COALESCE(SUM(CASE WHEN amount < 0 THEN -amount ELSE 0 END),0) AS used', false)
            ->where('merchant_id', $merchantId)
            ->where('created_at >=', $start)
            ->where('created_at <=', $end)
            ->get()->getRowArray();

        $orderAgg = $this->db->table('tbl_orders')
            ->select('COUNT(*) AS total, SUM(CASE WHEN status = 9 THEN 1 ELSE 0 END) AS cancelled', false)
            ->where('merchant_id', $merchantId)
            ->where('tgl_order >=', $start)
            ->where('tgl_order <=', $end)
            ->get()->getRowArray();

        $totalOrders = (int) ($orderAgg['total'] ?? 0);
        $cancelled   = (int) ($orderAgg['cancelled'] ?? 0);
        $tokensUsed  = (int) ($logAgg['used'] ?? 0);
        $entries     = (int) ($logAgg['entries'] ?? 0);

        $balance = $this->balance($merchantId);
        $tokensPerDay = $days > 0 ? round($tokensUsed / $days, 2) : 0;

        return [
            'range' => ['days' => $days],
            'summary' => [
                'total_orders'     => $totalOrders,
                'cancelled_orders' => $cancelled,
                'failure_rate'     => $totalOrders > 0 ? round($cancelled / $totalOrders * 100, 2) : 0,
                'tokens_used'      => $tokensUsed,
                'entries'          => $entries,
            ],
            'daily'        => $this->daily($merchantId, $start, $end),
            'distribution' => $this->distribution($merchantId, $start, $end, $tokensUsed),
            'burn_rate' => [
                'tokens_per_day'      => $tokensPerDay,
                'days_remaining'      => $tokensPerDay > 0 && $balance > 0 ? (int) floor($balance / $tokensPerDay) : null,
                'estimated_daily_cost' => (int) round($tokensPerDay),
            ],
            'billing' => ['token_balance' => $balance],
        ];
    }

    /**
     * Log mutasi terpaginasi.
     *
     * @return array{entries: array<int, array<string, mixed>>, total: int}
     */
    public function logs(int $merchantId, ?string $type, ?string $q, int $page = 1, int $limit = 20): array
    {
        $page  = max(1, $page);
        $limit = max(1, min($limit, 200));
        $offset = ($page - 1) * $limit;

        $countBuilder = $this->db->table('tbl_logs l')
            ->where('l.merchant_id', $merchantId);

        $listBuilder = $this->db->table('tbl_logs l')
            ->select('l.id, l.type, l.description, l.amount, l.balance_after, l.reference_id, '
                . 'l.created_at, u.name AS actor_name')
            ->join('tbl_users u', 'u.id = l.user_id', 'left')
            ->where('l.merchant_id', $merchantId);

        if ($type !== null && $type !== '' && $type !== 'all') {
            $countBuilder->where('l.type', $type);
            $listBuilder->where('l.type', $type);
        }

        if ($q !== null && $q !== '') {
            $countBuilder->like('l.description', $q);
            $listBuilder->like('l.description', $q);
        }

        $total = (int) $countBuilder->countAllResults();

        $rows = $listBuilder
            ->orderBy('l.id', 'DESC')
            ->limit($limit, $offset)
            ->get()->getResultArray();

        $entries = array_map(static function ($r): array {
            $type = (string) $r['type'];

            return [
                'id'           => (int) $r['id'],
                'type'         => $type,
                'label'        => self::label($type),
                'module'       => self::module($type),
                'description'  => (string) ($r['description'] ?? ''),
                'amount'       => (int) $r['amount'],
                'balance_after'=> (int) $r['balance_after'],
                'reference_id' => $r['reference_id'] !== null ? (string) $r['reference_id'] : null,
                'actor_name'   => $r['actor_name'] !== null ? (string) $r['actor_name'] : null,
                'created_at'   => $r['created_at'],
                'hash'         => substr(hash('sha256', (string) $r['id'] . '|' . (string) $r['created_at']), 0, 16),
            ];
        }, $rows);

        return ['entries' => $entries, 'total' => $total];
    }

    /**
     * Mutasi harian (diisi lengkap dari awal s/d akhir rentang).
     *
     * @return array<int, array<string, mixed>>
     */
    private function daily(int $merchantId, string $start, string $end): array
    {
        $rows = $this->db->table('tbl_logs')
            ->select('DATE(created_at) AS d, '
                . 'COALESCE(SUM(CASE WHEN amount < 0 THEN -amount ELSE 0 END),0) AS used, '
                . 'COALESCE(SUM(CASE WHEN amount > 0 THEN amount ELSE 0 END),0) AS added, '
                . 'COUNT(*) AS entries', false)
            ->where('merchant_id', $merchantId)
            ->where('created_at >=', $start)
            ->where('created_at <=', $end)
            ->groupBy('d')
            ->get()->getResultArray();

        $map = [];
        foreach ($rows as $r) {
            $map[(string) $r['d']] = $r;
        }

        $out = [];
        $cursor = strtotime(substr($start, 0, 10));
        $last = strtotime(substr($end, 0, 10));

        for ($ts = $cursor; $ts <= $last; $ts += 86400) {
            $date = date('Y-m-d', $ts);
            $row  = $map[$date] ?? null;
            $out[] = [
                'date'         => $date,
                'tokens_used'  => $row ? (int) $row['used'] : 0,
                'tokens_added' => $row ? (int) $row['added'] : 0,
                'entries'      => $row ? (int) $row['entries'] : 0,
            ];
        }

        return $out;
    }

    /**
     * @return array<int, array<string, mixed>>
     */
    private function distribution(int $merchantId, string $start, string $end, int $totalUsed): array
    {
        $rows = $this->db->table('tbl_logs')
            ->select('type, COALESCE(SUM(CASE WHEN amount < 0 THEN -amount ELSE 0 END),0) AS used, COUNT(*) AS entries', false)
            ->where('merchant_id', $merchantId)
            ->where('created_at >=', $start)
            ->where('created_at <=', $end)
            ->groupBy('type')
            ->orderBy('used', 'DESC')
            ->get()->getResultArray();

        $sum = $totalUsed > 0 ? $totalUsed : 1;

        return array_map(static function ($r) use ($sum): array {
            $type = (string) $r['type'];

            return [
                'type'        => $type,
                'label'       => self::label($type),
                'module'      => self::module($type),
                'tokens_used' => (int) $r['used'],
                'percent'     => (int) round((int) $r['used'] / $sum * 100),
                'entries'     => (int) $r['entries'],
            ];
        }, $rows);
    }

    private function balance(int $merchantId): int
    {
        $row = $this->db->table('tbl_merchants')
            ->select('token_balance')
            ->where('id', $merchantId)
            ->get()->getRowArray();

        return (int) ($row['token_balance'] ?? 0);
    }

    private static function label(string $type): string
    {
        return match ($type) {
            'topup'                 => 'Top-up Token',
            'batch_order_deduction' => 'Pemotongan Token Order',
            'feature_activation'    => 'Aktivasi Fitur',
            'adjustment'            => 'Penyesuaian Admin',
            default                 => ucwords(str_replace('_', ' ', $type)),
        };
    }

    private static function module(string $type): string
    {
        return match ($type) {
            'topup'                 => 'TOPUP',
            'batch_order_deduction' => 'ORDER',
            'feature_activation'    => 'FEATURE',
            'adjustment'            => 'ADJUST',
            default                 => 'OTHER',
        };
    }
}
