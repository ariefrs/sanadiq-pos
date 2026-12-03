<?php

declare(strict_types=1);

namespace App\Services;

use Firebase\JWT\JWT;
use Firebase\JWT\Key;

/**
 * Pembungkus tipis untuk encode/decode JWT (HS256) memakai firebase/php-jwt.
 *
 * Access token bersifat stateless (berisi sub/merchant_id/role_id/email) dan
 * berumur pendek; refresh token dipakai untuk menerbitkan access token baru.
 */
class JwtService
{
    private string $secret;
    private int $accessTtl;
    private int $refreshTtl;

    public function __construct()
    {
        $this->secret = (string) env('JWT_SECRET', '');
        $this->accessTtl = $this->parseTtl((string) env('JWT_ACCESS_TTL', '15m'));
        $this->refreshTtl = (int) env('JWT_REFRESH_TTL_DAYS', 7) * 86400;
    }

    /**
     * Terbitkan access token untuk pengguna terautentikasi.
     *
     * @param array{id:int, merchant_id:int|null, role_id:int, email:string} $user
     */
    public function issueAccessToken(array $user): string
    {
        $now = time();

        return JWT::encode([
            'iss'         => 'sanadiq-pos',
            'sub'         => $user['id'],
            'merchant_id' => $user['merchant_id'],
            'role_id'     => $user['role_id'],
            'email'       => $user['email'],
            'type'        => 'access',
            'iat'         => $now,
            'exp'         => $now + $this->accessTtl,
        ], $this->secret, 'HS256');
    }

    /**
     * Terbitkan refresh token (claim `type=refresh`, umur lebih panjang).
     */
    public function issueRefreshToken(int $userId): string
    {
        $now = time();

        return JWT::encode([
            'iss'  => 'sanadiq-pos',
            'sub'  => $userId,
            'type' => 'refresh',
            'iat'  => $now,
            'exp'  => $now + $this->refreshTtl,
        ], $this->secret, 'HS256');
    }

    /**
     * Decode dan validasi token. Melempar exception bila tidak valid/kedaluwarsa.
     *
     * @return array{sub:int, merchant_id:int|null, role_id:int, email?:string, type?:string}
     */
    public function decode(string $token): array
    {
        $decoded = JWT::decode($token, new Key($this->secret, 'HS256'));

        return (array) $decoded;
    }

    private function parseTtl(string $ttl): int
    {
        if (preg_match('/^(\d+)([smhd])$/', strtolower(trim($ttl)), $m) !== 1) {
            return 900; // default 15 menit
        }

        $value = (int) $m[1];

        return match ($m[2]) {
            's'     => $value,
            'm'     => $value * 60,
            'h'     => $value * 3600,
            'd'     => $value * 86400,
            default => $value * 60,
        };
    }
}