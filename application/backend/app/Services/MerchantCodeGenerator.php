<?php

declare(strict_types=1);

namespace App\Services;

/**
 * Generator kode merchant 4 huruf kapital [A-Z]{4}.
 *
 * Aturan (`.agents/rules/database-and-naming.md`):
 *  - Buang kata badan usaha/prefix umum dan karakter non-alfabet.
 *  - Ambil konsonan berurutan; jika < 4, lengkapi vokal; pad `X` jika masih < 4.
 *  - Collision: ubah karakter ke-4 menjadi angka 1..9 (KPKN -> KPK1).
 */
class MerchantCodeGenerator
{
    /** @var string[] */
    private const STOP_WORDS = [
        'PT', 'CV', 'UD', 'TBK', 'TOKO', 'WARUNG', 'KEDAI',
        'CAFE', 'RESTORAN', 'RESTO', 'OUTLET', 'STORE', 'SHOP',
    ];

    /**
     * Bangun kode dasar (tanpa pengecekan duplikat).
     */
    public function generate(string $merchantName): string
    {
        // Normalisasi ke uppercase, buang prefix badan usaha sebagai kata utuh.
        $name = strtoupper(trim($merchantName));
        $name = preg_replace('/\b(?:' . implode('|', self::STOP_WORDS) . ')\b/i', ' ', $name) ?? $name;

        // Sisakan huruf saja.
        $letters = preg_replace('/[^A-Z]/', '', $name) ?? '';

        if ($letters === '') {
            return 'XXXX';
        }

        $consonants = '';
        $vowels = '';

        foreach (str_split($letters) as $ch) {
            if (str_contains('AIUEO', $ch)) {
                $vowels .= $ch;
            } else {
                $consonants .= $ch;
            }
        }

        // Konsonan dulu, lalu vokal, lalu padding X.
        $code = $consonants . $vowels;
        $code = str_pad(substr($code, 0, 4), 4, 'X');

        return $code;
    }

    /**
     * Hasilkan kode unik yang belum terpakai di tabel tbl_merchants.
     */
    public function generateUnique(string $merchantName, \CodeIgniter\Database\BaseConnection $db): string
    {
        $base = $this->generate($merchantName);
        $code = $base;

        for ($digit = 1; $digit <= 9; $digit++) {
            $exists = $db->table('tbl_merchants')
                ->where('code', $code)
                ->countAllResults();

            if ($exists === 0) {
                return $code;
            }

            // Ubah karakter terakhir menjadi digit urut (KPKN -> KPK1).
            $code = substr($base, 0, 3) . $digit;
        }

        throw new \RuntimeException("Tidak dapat membuat kode merchant unik untuk: {$merchantName}");
    }
}