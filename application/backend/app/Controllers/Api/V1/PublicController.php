<?php

declare(strict_types=1);

namespace App\Controllers\Api\V1;

/**
 * Endpoint publik (tanpa JWT) — dipakai layar onboarding sebelum login.
 *
 * Menyajikan tarif token, katalog fitur, dan paket top-up untuk kalkulator
 * biaya di langkah onboarding. Field dibaca konsumen Dart di level atas body.
 */
class PublicController extends ApiController
{
    public function catalog()
    {
        $db = db_connect();

        $features = $db->table('tbl_settings')
            ->select('feature_key, name, cost')
            ->where('is_active', 1)
            ->orderBy('id', 'ASC')
            ->get()->getResultArray();

        foreach ($features as &$feature) {
            $feature['cost'] = (int) $feature['cost'];
        }
        unset($feature);

        $packages = $db->table('tbl_topup_packages')
            ->select('code, name, tokens, price')
            ->where('is_active', 1)
            ->orderBy('sort_order', 'ASC')
            ->get()->getResultArray();

        foreach ($packages as &$package) {
            $package['tokens'] = (int) $package['tokens'];
            $package['price']  = (float) $package['price'];
        }
        unset($package);

        return $this->respondRaw([
            'token_rate'           => (int) env('PRICE_PER_TOKEN', 5),
            'base_token_per_order' => (int) env('BASE_TOKEN_PER_ORDER', 5),
            'features'             => $features,
            'packages'             => $packages,
        ], 'Katalog publik.');
    }
}
