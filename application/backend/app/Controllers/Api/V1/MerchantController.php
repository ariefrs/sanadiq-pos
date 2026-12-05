<?php

declare(strict_types=1);

namespace App\Controllers\Api\V1;

use App\Models\MerchantModel;
use App\Services\CurrentUser;

/**
 * Profil merchant, ringkasan billing (saldo token), dan log mutasi token.
 */
class MerchantController extends ApiController
{
    public function me()
    {
        $merchant = (new MerchantModel())->find((int) CurrentUser::merchantId());

        if (! is_array($merchant)) {
            return $this->fail('Merchant tidak ditemukan.', 404);
        }

        // Kolom `status` (aktif/nonaktif gerai) diganti nama agar tidak
        // menimpa kunci envelope `status` pada respons.
        if (array_key_exists('status', $merchant)) {
            $merchant['merchant_status'] = (int) $merchant['status'];
            unset($merchant['status']);
        }

        return $this->respondRaw($merchant, 'Profil merchant.');
    }

    public function billing()
    {
        $row = db_connect()->table('tbl_merchants')
            ->select('token_balance, token_debt_limit, billing_state')
            ->where('id', (int) CurrentUser::merchantId())
            ->get()->getRowArray();

        if ($row === null) {
            return $this->fail('Merchant tidak ditemukan.', 404);
        }

        $balance = (int) $row['token_balance'];
        $limit   = (int) $row['token_debt_limit'];

        return $this->respondRaw([
            'billing_state'    => (int) $row['billing_state'],
            'token_balance'    => $balance,
            'token_debt_limit' => $limit,
            'debt_remaining'   => $limit + min(0, $balance),
        ], 'Ringkasan billing.');
    }

    public function logs()
    {
        $limit = (int) ($this->request->getGet('limit') ?? 25);
        $limit = max(1, min($limit, 200));

        $rows = db_connect()->table('tbl_logs')
            ->select('id, type, description, amount, balance_before, balance_after, order_count, reference_id, created_at')
            ->where('merchant_id', (int) CurrentUser::merchantId())
            ->orderBy('id', 'DESC')
            ->limit($limit)
            ->get()->getResultArray();

        return $this->respond($rows, 'Riwayat mutasi token.');
    }
}
