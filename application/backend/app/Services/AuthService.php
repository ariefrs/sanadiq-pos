<?php

declare(strict_types=1);

namespace App\Services;

use App\Models\DeviceModel;
use App\Models\MerchantModel;
use App\Models\OutletModel;
use App\Models\UserModel;

/**
 * Orkestrasi autentikasi & pendaftaran merchant (multi-tenant).
 *
 * Registrasi menciptakan merchant + owner + outlet default + device default
 * dalam satu transaksi database (atomic), lalu mengeluarkan token.
 */
class AuthService
{
    private JwtService $jwt;
    private MerchantCodeGenerator $codeGenerator;

    public function __construct()
    {
        $this->jwt = new JwtService();
        $this->codeGenerator = new MerchantCodeGenerator();
    }

    /**
     * Daftarkan merchant baru beserta owner (role_id=2) dan perangkat awal.
     *
     * @param array{merchant_name:string, name:string, email:string, password:string, phone?:string, timezone?:string} $data
     * @return array{user:array, merchant:array, tokens:array}
     */
    public function register(array $data): array
    {
        $merchantName = trim($data['merchant_name']);
        $email = strtolower(trim($data['email']));

        $db = db_connect();

        // Validasi duplikasi email di luar transaksi agar pesan error jelas.
        if ((new UserModel())->findByEmail($email) !== null) {
            throw new \RuntimeException('Email sudah terdaftar.');
        }

        $code = $this->codeGenerator->generateUnique($merchantName, $db);
        $passwordHash = password_hash($data['password'], PASSWORD_BCRYPT);

        $timezone = $data['timezone'] ?? 'Asia/Jakarta';
        $bonusTokens = (int) env('SIGNUP_BONUS_TOKENS', 200);
        $debtLimit = (int) env('TOKEN_DEBT_LIMIT_DEFAULT', 100);
        $lowThreshold = (int) env('LOW_TOKEN_DEFAULT', 50);

        $db->transBegin();

        try {
            $merchantId = (new MerchantModel())->insert([
                'name'                => $merchantName,
                'code'                => $code,
                'email'               => $email,
                'phone'               => $data['phone'] ?? null,
                'timezone'            => $timezone,
                'token_balance'       => $bonusTokens,
                'token_debt_limit'    => $debtLimit,
                'low_token_threshold' => $lowThreshold,
                'status'              => 1,
            ]);

            $ownerId = (new UserModel())->insert([
                'merchant_id' => $merchantId,
                'name'        => trim($data['name']),
                'email'       => $email,
                'password'    => $passwordHash,
                'role_id'     => 2, // Owner
                'status'      => 1,
            ]);

            $outletCode = sprintf('%s-OUT-%02d', $code, 1);
            $outletId = (new OutletModel())->insert([
                'merchant_id'  => $merchantId,
                'outlet_code'  => $outletCode,
                'nama_outlet'  => $merchantName,
                'slug'         => strtolower(preg_replace('/[^A-Za-z0-9]+/', '-', $outletCode) ?: 'outlet-01'),
                'hash'         => bin2hex(random_bytes(16)),
                'is_active'    => 1,
                'created_by'   => $ownerId,
            ]);

            (new DeviceModel())->insert([
                'merchant_id'  => $merchantId,
                'outlet_id'    => $outletId,
                'device_code'  => 'D1',
                'device_name'  => 'Kasir 1',
                'last_sequence' => 0,
                'is_active'    => 1,
            ]);

            $db->transCommit();
        } catch (\Throwable $e) {
            $db->transRollback();
            throw $e;
        }

        $user = (new UserModel())->find($ownerId);
        $merchant = (new MerchantModel())->find($merchantId);

        $tokens = $this->issueTokens($user, persistRefresh: true);

        // Jangan bocorkan kredensial pada respons.
        unset($user['password'], $user['refresh_token_hash'], $user['token_expired_at']);

        return [
            'user'     => $user,
            'merchant' => $merchant,
            'tokens'   => $tokens,
        ];
    }

    /**
     * Login dengan email + password.
     *
     * @return array{user:array, merchant:?array, tokens:array}|null
     */
    public function login(string $email, string $password): ?array
    {
        $user = (new UserModel())->findByEmail(strtolower(trim($email)));

        if ($user === null || ! password_verify($password, $user['password'])) {
            return null;
        }

        if ((int) $user['status'] !== 1) {
            throw new \RuntimeException('Akun dinonaktifkan.');
        }

        $merchant = null;
        if (! empty($user['merchant_id'])) {
            $merchant = (new MerchantModel())->find((int) $user['merchant_id']);
        }

        $tokens = $this->issueTokens($user, persistRefresh: true);

        unset($user['password'], $user['refresh_token_hash']);

        return [
            'user'     => $user,
            'merchant' => $merchant,
            'tokens'   => $tokens,
        ];
    }

    /**
     * Tukar refresh token dengan access token baru.
     *
     * @return array{user:array, tokens:array}|null
     */
    public function refresh(string $refreshToken): ?array
    {
        try {
            $payload = $this->jwt->decode($refreshToken);
        } catch (\Throwable $e) {
            return null;
        }

        if (($payload['type'] ?? null) !== 'refresh') {
            return null;
        }

        $userModel = new UserModel();
        $user = $userModel->find((int) ($payload['sub'] ?? 0));

        if ($user === null) {
            return null;
        }

        // Refresh token harus cocok dengan hash yang tersimpan (rotasi).
        $hash = hash('sha256', $refreshToken);
        if (empty($user['refresh_token_hash']) || ! hash_equals($user['refresh_token_hash'], $hash)) {
            return null;
        }

        if (! empty($user['token_expired_at']) && strtotime($user['token_expired_at']) < time()) {
            return null;
        }

        unset($user['password'], $user['refresh_token_hash']);

        return [
            'user'   => $user,
            'tokens' => $this->issueTokens($user, persistRefresh: true),
        ];
    }

    /**
     * @param array $user
     */
    private function issueTokens(array $user, bool $persistRefresh = false): array
    {
        $accessToken = $this->jwt->issueAccessToken([
            'id'          => (int) $user['id'],
            'merchant_id' => $user['merchant_id'] !== null ? (int) $user['merchant_id'] : null,
            'role_id'     => (int) $user['role_id'],
            'email'       => (string) $user['email'],
        ]);

        $refreshToken = $this->jwt->issueRefreshToken((int) $user['id']);

        if ($persistRefresh) {
            $ttlDays = (int) env('JWT_REFRESH_TTL_DAYS', 7);
            (new UserModel())->update($user['id'], [
                'refresh_token_hash' => hash('sha256', $refreshToken),
                'token_expired_at'   => date('Y-m-d H:i:s', time() + $ttlDays * 86400),
            ]);
        }

        $accessTtl = $this->accessTtlSeconds();

        return [
            'access_token'  => $accessToken,
            'refresh_token' => $refreshToken,
            'token_type'    => 'Bearer',
            'expires_in'    => $accessTtl,
        ];
    }

    private function accessTtlSeconds(): int
    {
        $ttl = (string) env('JWT_ACCESS_TTL', '15m');

        if (preg_match('/^(\d+)([smhd])$/', strtolower($ttl), $m) === 1) {
            return match ($m[2]) {
                's'     => (int) $m[1],
                'm'     => (int) $m[1] * 60,
                'h'     => (int) $m[1] * 3600,
                'd'     => (int) $m[1] * 86400,
                default => 900,
            };
        }

        return 900;
    }
}