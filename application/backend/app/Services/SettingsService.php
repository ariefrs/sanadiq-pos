<?php

declare(strict_types=1);

namespace App\Services;

use CodeIgniter\Database\BaseConnection;

/**
 * Pengaturan fitur modular (tbl_settings + tbl_merchant_settings).
 *
 * Sesuai GUIDELINE: aktivasi fitur HANYA mengganti status is_active (toggle),
 * TANPA memotong token di muka. Pemotongan token (per order sukses) terjadi
 * di Fase 4 saat batch sync, berdasarkan fitur aktif + `tbl_settings.cost`.
 */
class SettingsService
{
    private BaseConnection $db;

    public function __construct()
    {
        $this->db = db_connect();
    }

    /**
     * Daftar fitur + status aktivasi merchant.
     */
    public function listFeatures(int $merchantId): array
    {
        $rows = $this->db->table('tbl_settings s')
            ->select('s.id, s.feature_key, s.name, s.cost, s.description, '
                . 's.is_active AS feature_enabled, '
                . 'COALESCE(ms.value, 0) AS is_active, ms.fee_per_order, '
                . 'ms.activated_by, ms.activated_at, ms.deactivated_at')
            ->join('tbl_merchant_settings ms', 'ms.setting_id = s.id AND ms.merchant_id = ' . (int) $merchantId, 'left')
            ->orderBy('s.id', 'ASC')
            ->get()
            ->getResultArray();

        $baseTokens = (int) env('BASE_TOKEN_PER_ORDER', 5);

        foreach ($rows as &$row) {
            $row['is_active']       = (int) $row['is_active'];
            $row['feature_enabled'] = (int) $row['feature_enabled'];
            $row['cost']            = (int) $row['cost'];
            $row['fee_per_order']   = (int) $row['fee_per_order'];

            // Biaya inti POS (BASE_TOKEN_PER_ORDER) bersumber dari .env,
            // bukan s.cost di tabel (cost tabel dipakai untuk konversi
            // rupiah → token pada top-up nominal kustom).
            if (($row['feature_key'] ?? '') === 'BASE_TOKEN_PER_ORDER') {
                $row['fee_per_order'] = $baseTokens;
            }
        }

        return $rows;
    }

    /**
     * Katalog fitur untuk mobile (Dashboard/Token) — mengembalikan `is_enabled`
     * (status aktivasi merchant, 0/1) dan `fee_per_order` yang bermakna.
     */
    public function catalog(int $merchantId): array
    {
        $rows = $this->db->table('tbl_settings s')
            ->select('s.id, s.feature_key, s.name, s.cost, s.description, '
                . 'COALESCE(ms.value, 0) AS is_enabled, '
                . 'COALESCE(NULLIF(ms.fee_per_order, 0), s.cost) AS fee_per_order', false)
            ->join('tbl_merchant_settings ms', 'ms.setting_id = s.id AND ms.merchant_id = ' . $merchantId, 'left')
            ->orderBy('s.id', 'ASC')
            ->get()
            ->getResultArray();

        // Biaya inti POS (Fungsi Utama Aplikasi POS) bersumber dari .env
        // (BASE_TOKEN_PER_ORDER), bukan s.cost tabel.
        $baseTokens = (int) env('BASE_TOKEN_PER_ORDER', 5);

        foreach ($rows as &$row) {
            $row['is_enabled']    = (int) $row['is_enabled'];
            $row['fee_per_order'] = (int) $row['fee_per_order'];
            $row['cost']          = (int) $row['cost'];

            if (($row['feature_key'] ?? '') === 'BASE_TOKEN_PER_ORDER') {
                $row['fee_per_order'] = $baseTokens;
            }
        }

        return $rows;
    }

    /**
     * Resolusi `feature_key` (atau id numerik) menjadi setting_id.
     */
    public function settingIdByKey(string $key): ?int
    {
        $builder = $this->db->table('tbl_settings')->select('id');

        if (ctype_digit($key)) {
            $builder->where('id', (int) $key);
        } else {
            $builder->where('feature_key', $key);
        }

        $row = $builder->get()->getRowArray();

        return $row !== null ? (int) $row['id'] : null;
    }

    /**
     * Daftar setting master statis (di-cache file, jarang berubah).
     */
    public function masterSettings(): array
    {
        $cacheKey = 'master_settings';

        $cached = cache($cacheKey);
        if ($cached !== null) {
            return $cached;
        }

        $rows = $this->db->table('tbl_settings')
            ->select('id, feature_key, name, cost, description, is_active')
            ->orderBy('id', 'ASC')
            ->get()
            ->getResultArray();

        cache()->save($cacheKey, $rows, (int) env('CACHE_MASTER_TTL', 21600));

        return $rows;
    }

    /**
     * Total token yang dipotong per order sukses.
     *
     * base_tokens    = BASE_TOKEN_PER_ORDER (5) = CORE_POS. Biaya inti POS yang
     *                  SELALU berlaku per order, bahkan bila seluruh fitur
     *                  tambahan dinonaktifkan pemilik merchant.
     * feature_tokens = SUM(fee_per_order) fitur tambahan yang aktif (value = 1).
     * total_tokens   = base_tokens + feature_tokens.
     *
     * @return array{base_tokens:int, feature_tokens:int, total_tokens:int}
     */
    public function perOrderTokenCost(int $merchantId): array
    {
        $base = (int) env('BASE_TOKEN_PER_ORDER', 5);

        // SUM(fee_per_order) fitur TAMBAHAN yang aktif, mengecualikan fitur
        // basis `BASE_TOKEN_PER_ORDER` (id=1) agar tidak dobel-hitung dengan
        // base_tokens di atas.
        $row = $this->db->table('tbl_merchant_settings ms')
            ->select('COALESCE(SUM(ms.fee_per_order), 0) AS feature_tokens', false)
            ->join('tbl_settings s', 's.id = ms.setting_id', 'inner')
            ->where('ms.merchant_id', $merchantId)
            ->where('ms.value', 1)
            ->where('s.feature_key !=', 'BASE_TOKEN_PER_ORDER')
            ->get()
            ->getRowArray();

        $feature = (int) ($row['feature_tokens'] ?? 0);

        return [
            'base_tokens'    => $base,
            'feature_tokens' => $feature,
            'total_tokens'   => $base + $feature,
        ];
    }

    /**
     * Apakah fitur tertentu aktif untuk merchant.
     */
    public function isFeatureActive(int $merchantId, string $featureKey): bool
    {
        $row = $this->db->table('tbl_merchant_settings ms')
            ->select('ms.value')
            ->join('tbl_settings s', 's.id = ms.setting_id', 'inner')
            ->where('ms.merchant_id', $merchantId)
            ->where('s.feature_key', $featureKey)
            ->get()
            ->getRowArray();

        return $row !== null && (int) $row['value'] === 1;
    }

    /**
     * Aktifkan fitur (idempotent — aman dipanggil ulang).
     */
    public function activate(int $merchantId, int $userId, int $settingId): bool
    {
        return $this->toggle($merchantId, $userId, $settingId, true);
    }

    /**
     * Nonaktifkan fitur.
     */
    public function deactivate(int $merchantId, int $settingId): bool
    {
        return $this->toggle($merchantId, null, $settingId, false);
    }

    private function toggle(int $merchantId, ?int $userId, int $settingId, bool $active): bool
    {
        $exists = $this->db->table('tbl_merchant_settings')
            ->where('merchant_id', $merchantId)
            ->where('setting_id', $settingId)
            ->countAllResults() > 0;

        $now = date('Y-m-d H:i:s');

        // Saat aktivasi, kunci biaya per order = cost fitur (dijumlahkan saat billing di Fase 4).
        $feePerOrder = 0;
        if ($active) {
            $setting = $this->db->table('tbl_settings')->where('id', $settingId)->get()->getRowArray();
            $feePerOrder = (int) ($setting['cost'] ?? 0);
        }

        if ($exists) {
            $data = $active
                ? ['value' => 1, 'fee_per_order' => $feePerOrder, 'activated_by' => $userId, 'activated_at' => $now, 'deactivated_at' => null]
                : ['value' => 0, 'deactivated_at' => $now];

            return $this->db->table('tbl_merchant_settings')
                ->where('merchant_id', $merchantId)
                ->where('setting_id', $settingId)
                ->update($data);
        }

        if (! $active) {
            return true; // sudah non-aktif.
        }

        return $this->db->table('tbl_merchant_settings')->insert([
            'merchant_id'   => $merchantId,
            'setting_id'    => $settingId,
            'value'         => 1,
            'fee_per_order' => $feePerOrder,
            'activated_by'  => $userId,
            'activated_at'  => $now,
        ]);
    }
}