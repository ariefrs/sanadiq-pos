<?php

declare(strict_types=1);

namespace App\Services;

use App\Models\DeviceModel;
use App\Models\MerchantModel;
use App\Models\OutletModel;
use App\Models\PasswordResetModel;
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

            // Hubungkan Owner ke outlet primer (dipakai untuk bootstrap sesi
            // kasir & resolusi outlet saat menambah kasir).
            $db->table('tbl_user_outlets')->insert([
                'merchant_id' => $merchantId,
                'user_id'     => $ownerId,
                'outlet_id'   => $outletId,
                'is_primary'  => 1,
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

    // ------------------------------------------------------------------
    // Lupa password / reset password
    // ------------------------------------------------------------------

    /**
     * Buat token reset & kirim tautan ke email pengguna.
     *
     * Tidak pernah melempar/bocor status akun: bila email tidak terdaftar
     * atau nonaktif, method ini diam saja (response tetap generik).
     */
    public function forgotPassword(string $email): void
    {
        $email = strtolower(trim($email));
        $user  = (new UserModel())->findByEmail($email);

        if ($user === null || (int) $user['status'] !== 1) {
            return;
        }

        $raw  = bin2hex(random_bytes(32));          // 64 karakter heksadesimal
        $hash = hash('sha256', $raw);
        $ttl  = (int) env('PASSWORD_RESET_TTL_MIN', 60);

        $db = db_connect();

        // Batalkan token lama yang belum dipakai agar hanya satu tautan aktif.
        $db->table('tbl_password_resets')
            ->where('user_id', (int) $user['id'])
            ->where('used_at', null)
            ->update(['used_at' => date('Y-m-d H:i:s')]);

        (new PasswordResetModel())->insert([
            'user_id'    => (int) $user['id'],
            'email'      => (string) $user['email'],
            'token_hash' => $hash,
            'expires_at' => date('Y-m-d H:i:s', time() + $ttl * 60),
        ]);

        $base     = rtrim((string) config(\Config\App::class)->baseURL, '/');
        $resetUrl = $base . '/reset-password?token=' . $raw;

        // Cooldown: jangan kirim ulang email reset ke alamat yang sama dalam
        // 15 menit terakhir (cegah flood/abuse yang terlihat seperti spam oleh
        // penyedia email).
        $recent = $db->table('tbl_mail_queue')
            ->where('to_email', (string) $user['email'])
            ->where('subject', 'Reset Password SNDQ')
            ->where('scheduled_at >=', date('Y-m-d H:i:s', time() - 900))
            ->get()
            ->getRowArray();

        // Masuk antrean; pengiriman sepenuhnya oleh cron `mail:process` (bukan
        // kirim langsung) agar laju pengiriman terkendali.
        if ($recent === null) {
            $html  = $this->resetEmailHtml((string) $user['name'], $resetUrl);
            $queue = new MailQueueService();
            $queue->enqueue((string) $user['email'], (string) $user['name'], 'Reset Password SNDQ', $html);
        }
    }

    /**
     * Validasi token reset lalu ganti password. Mengembalikan false bila token
     * tidak valid / kedaluwarsa / sudah dipakai.
     */
    public function resetPassword(string $token, string $newPassword): bool
    {
        $hash = hash('sha256', $token);
        $db   = db_connect();

        $row = $db->table('tbl_password_resets')
            ->where('token_hash', $hash)
            ->where('used_at', null)
            ->where('expires_at >=', date('Y-m-d H:i:s'))
            ->get()
            ->getRowArray();

        if ($row === null) {
            return false;
        }

        $userId = (int) $row['user_id'];
        $db->transBegin();

        try {
            // Ganti password + cabut seluruh sesi (refresh token) lama.
            (new UserModel())->update($userId, [
                'password'           => password_hash($newPassword, PASSWORD_BCRYPT),
                'refresh_token_hash' => null,
                'token_expired_at'   => null,
            ]);

            // Tandai semua token reset user ini terpakai.
            $db->table('tbl_password_resets')
                ->where('user_id', $userId)
                ->where('used_at', null)
                ->update(['used_at' => date('Y-m-d H:i:s')]);

            $db->transCommit();
        } catch (\Throwable $e) {
            $db->transRollback();
            throw $e;
        }

        return true;
    }

    private function resetEmailHtml(string $toName, string $resetUrl): string
    {
        $safeUrl  = htmlspecialchars($resetUrl, ENT_QUOTES, 'UTF-8');
        $safeName = htmlspecialchars($toName !== '' ? $toName : 'Pengguna', ENT_QUOTES, 'UTF-8');

        $html = <<<HTML
<!doctype html><html><body style="margin:0;background:#F6F7FB;font-family:Arial,Helvetica,sans-serif;color:#101828;">
<table role="presentation" width="100%" cellpadding="0" cellspacing="0" style="background:#F6F7FB;padding:32px 0;">
  <tr><td align="center">
    <table role="presentation" width="480" cellpadding="0" cellspacing="0" style="background:#fff;border:1px solid #E4E7EC;border-radius:16px;overflow:hidden;">
      <tr><td style="background:#0B1749;padding:20px 28px;color:#fff;font-size:20px;font-weight:bold;letter-spacing:.5px;">SNDQ</td></tr>
      <tr><td style="padding:28px;">
        <p style="margin:0 0 8px;font-size:16px;font-weight:bold;color:#0B1749;">Reset Password</p>
        <p style="margin:0 0 18px;font-size:14px;line-height:1.6;color:#475467;">Halo {$safeName}, kami menerima permintaan reset password untuk akun Anda. Klik tombol di bawah untuk membuat password baru. Tautan berlaku 60 menit.</p>
        <p style="margin:0 0 20px;"><a href="{$safeUrl}" style="display:inline-block;background:#960807;color:#fff;text-decoration:none;padding:12px 22px;border-radius:8px;font-size:14px;font-weight:bold;">Buat Password Baru</a></p>
        <p style="margin:0 0 6px;font-size:12px;color:#667085;">Atau salin tautan berikut ke browser Anda:</p>
        <p style="margin:0 0 18px;font-size:12px;color:#0B1749;word-break:break-all;">{$safeUrl}</p>
        <p style="margin:0;font-size:12px;color:#98A2B3;line-height:1.5;">Jika Anda tidak meminta reset password, abaikan email ini &mdash; password Anda tidak berubah.</p>
      </td></tr>
    </table>
    <p style="margin:16px 0 0;font-size:11px;color:#98A2B3;">&copy; SNDQ &mdash; Solusi Niaga &amp; Qasir</p>
  </td></tr>
</table>
</body></html>
HTML;

        return $html;
    }
}