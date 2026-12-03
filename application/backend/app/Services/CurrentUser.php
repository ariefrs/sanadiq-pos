<?php

declare(strict_types=1);

namespace App\Services;

/**
 * Identitas pengguna terautentikasi untuk siklus request berjalan.
 *
 * Stateless: JwtAuthFilter mengisi nilainya di awal request dan dibaca oleh
 * controller/model. Dipakai sebagai pengganti properti dinamis pada `$request`
 * (yang memicu deprecation PHP 8.2+).
 */
final class CurrentUser
{
    /** @var array{id:int, merchant_id:int|null, role_id:int, email:string}|null */
    private static ?array $user = null;

    /**
     * @param array{id:int, merchant_id:int|null, role_id:int, email:string}|null $user
     */
    public static function set(?array $user): void
    {
        self::$user = $user;
    }

    /**
     * @return array{id:int, merchant_id:int|null, role_id:int, email:string}|null
     */
    public static function get(): ?array
    {
        return self::$user;
    }

    public static function id(): ?int
    {
        return self::$user['id'] ?? null;
    }

    public static function merchantId(): ?int
    {
        return self::$user['merchant_id'] ?? null;
    }

    public static function roleId(): ?int
    {
        return self::$user['role_id'] ?? null;
    }

    public static function email(): ?string
    {
        return self::$user['email'] ?? null;
    }
}