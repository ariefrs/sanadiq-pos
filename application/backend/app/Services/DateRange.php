<?php

declare(strict_types=1);

namespace App\Services;

/**
 * Normalisasi rentang tanggal untuk query laporan.
 *
 * Mobile mengirim bound sebagai ISO-8601 UTC (mis. `2026-12-04T17:00:00.000Z`
 * yang merepresentasikan tengah malam WIB) atau `range` preset. Basis data
 * (`tgl_order`, `created_at`) menyimpan waktu dalam UTC (appTimezone=UTC).
 * Kelas ini menerjemahkan keduanya menjadi string `Y-m-d H:i:s` UTC yang siap
 * dipakai di klausa WHERE.
 */
final class DateRange
{
    private const APP_TZ = 'Asia/Jakarta'; // zona tampilan merchant Indonesia

    /**
     * Rentang dari query `from`/`to` (instan UTC atau tanggal polos).
     *
     * @return array{0:string, 1:string} [start, end] format `Y-m-d H:i:s` UTC
     */
    public static function normalize(?string $from, ?string $to, int $defaultDays = 30): array
    {
        $start = self::instant($from, false, date('Y-m-d H:i:s', time() - $defaultDays * 86400));
        $end   = self::instant($to, true, date('Y-m-d H:i:s'));

        if (strtotime($end) < strtotime($start)) {
            [$start, $end] = [$end, $start];
        }

        return [$start, $end];
    }

    /**
     * Rentang preset untuk dashboard/statistik: today | 7d | 30d | month.
     *
     * Batas dihitung pada zona WIB lalu dikonversi ke instan UTC agar cocok
     * dengan nilai `tgl_order`/`created_at` tersimpan (UTC).
     *
     * @return array{0:string, 1:string} [start, end] format `Y-m-d H:i:s` UTC
     */
    public static function preset(string $range): array
    {
        $tz  = new \DateTimeZone(self::APP_TZ);
        $utc = new \DateTimeZone('UTC');
        $now = new \DateTime('now', $tz);

        $start = clone $now;
        $end   = clone $now;
        $end->setTime(23, 59, 59);

        switch ($range) {
            case 'today':
                $start->setTime(0, 0, 0);
                break;
            case '7d':
                $start->modify('-6 days')->setTime(0, 0, 0);
                break;
            case 'month':
                $start->setDate((int) $now->format('Y'), (int) $now->format('n'), 1)->setTime(0, 0, 0);
                break;
            case '30d':
            default:
                $start->modify('-29 days')->setTime(0, 0, 0);
                break;
        }

        $start->setTimezone($utc);
        $end->setTimezone($utc);

        return [$start->format('Y-m-d H:i:s'), $end->format('Y-m-d H:i:s')];
    }

    /**
     * Konversi satu nilai batas menjadi string UTC `Y-m-d H:i:s`.
     */
    private static function instant(?string $value, bool $endOfDay, string $fallback): string
    {
        $value = $value !== null ? trim($value) : '';

        if ($value === '') {
            return $fallback;
        }

        $hasTime = str_contains($value, 'T') || str_contains($value, ':');

        try {
            $dt = new \DateTime($value, new \DateTimeZone('UTC'));

            // Tanggal polos diperlakukan sebagai hari pada zona WIB.
            if (! $hasTime) {
                $wib = new \DateTimeZone(self::APP_TZ);
                $dt->setTimezone($wib);
                $dt->setTime($endOfDay ? 23 : 0, $endOfDay ? 59 : 0, $endOfDay ? 59 : 0);
            }

            $dt->setTimezone(new \DateTimeZone('UTC'));

            return $dt->format('Y-m-d H:i:s');
        } catch (\Throwable) {
            // Nilai tak lazim: ambil 10 karakter pertama sebagai tanggal.
            $date = substr($value, 0, 10);
            $ts   = strtotime($date);

            return $ts ? date('Y-m-d H:i:s', $ts) : $fallback;
        }
    }
}
