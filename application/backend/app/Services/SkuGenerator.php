<?php

declare(strict_types=1);

namespace App\Services;

/**
 * Generator SKU produk/inventori: `{MC}-{TYPE}-{CAT_3}-{SEQ_4}`.
 *
 * Contoh: `KPKN-PRD-COF-0015` (product, kategori "Kopi"), `KPKN-INV-SAU-0008`.
 */
class SkuGenerator
{
    /**
     * Singkatan 3 huruf kapital dari nama (untuk CAT_3).
     * Jatuh ke pad 'X' bila tidak cukup karakter alfanumerik.
     */
    public function abbreviate(string $name): string
    {
        $clean = strtoupper(preg_replace('/[^A-Za-z0-9]/', '', $name) ?? '');

        return str_pad(substr($clean, 0, 3), 3, 'X');
    }

    /**
     * Rakit SKU penuh.
     *
     * @param string $merchantCode    4 huruf merchant code (mis. KPKN)
     * @param string $type            'PRD' | 'INV'
     * @param string $categoryShort   singkatan kategori (mis. COF)
     * @param int    $sequence        nomor urut (1..9999)
     */
    public function generate(string $merchantCode, string $type, string $categoryShort, int $sequence): string
    {
        return sprintf(
            '%s-%s-%s-%04d',
            strtoupper($merchantCode),
            strtoupper($type),
            strtoupper(substr($categoryShort, 0, 3)),
            max(1, $sequence)
        );
    }
}