<?php

declare(strict_types=1);

namespace App\Controllers\Api\V1;

use App\Services\AuthService;
use App\Services\CurrentUser;
use App\Models\UserModel;
use OpenApi\Attributes as OA;

class AuthController extends ApiController
{
    #[OA\Post(
        path: '/api/v1/auth/register',
        tags: ['auth'],
        summary: 'Registrasi merchant baru',
        responses: [new OA\Response(response: 201, description: 'Registrasi berhasil')]
    )]
    public function register()
    {
        $input = $this->jsonBody();

        $required = ['merchant_name', 'name', 'email', 'password'];
        $missing = array_values(array_filter($required, fn ($k) => ! isset($input[$k]) || trim((string) $input[$k]) === ''));

        if ($missing !== []) {
            return $this->fail('Field wajib tidak lengkap: ' . implode(', ', $missing) . '.', 422);
        }

        if (! filter_var($input['email'], FILTER_VALIDATE_EMAIL)) {
            return $this->fail('Format email tidak valid.', 422);
        }

        if (strlen((string) $input['password']) < 8) {
            return $this->fail('Password minimal 8 karakter.', 422);
        }

        try {
            $result = (new AuthService())->register([
                'merchant_name' => (string) $input['merchant_name'],
                'name'          => (string) $input['name'],
                'email'         => (string) $input['email'],
                'password'      => (string) $input['password'],
                'phone'         => isset($input['phone']) ? (string) $input['phone'] : null,
                'timezone'      => isset($input['timezone']) ? (string) $input['timezone'] : null,
            ]);
        } catch (\RuntimeException $e) {
            return $this->fail($e->getMessage(), 409);
        } catch (\Throwable $e) {
            log_message('error', 'register: ' . $e->getMessage());

            return $this->fail('Gagal mendaftarkan merchant.', 500);
        }

        return $this->respond($result, 'Registrasi berhasil.', 201);
    }

    #[OA\Post(
        path: '/api/v1/auth/login',
        tags: ['auth'],
        summary: 'Login pengguna',
        responses: [new OA\Response(response: 200, description: 'Login berhasil')]
    )]
    public function login()
    {
        $input = $this->jsonBody();
        $email = trim((string) ($input['email'] ?? ''));
        $password = (string) ($input['password'] ?? '');

        if ($email === '' || $password === '') {
            return $this->fail('Email dan password wajib diisi.', 422);
        }

        try {
            $result = (new AuthService())->login($email, $password);
        } catch (\RuntimeException $e) {
            return $this->fail($e->getMessage(), 403);
        }

        if ($result === null) {
            return $this->fail('Email atau password salah.', 401);
        }

        return $this->respond($result, 'Login berhasil.');
    }

    #[OA\Post(
        path: '/api/v1/auth/forgot-password',
        tags: ['auth'],
        summary: 'Minta tautan reset password',
        responses: [new OA\Response(response: 200, description: 'Permintaan diterima')]
    )]
    public function forgotPassword()
    {
        $input = $this->jsonBody();
        $email = trim((string) ($input['email'] ?? ''));

        if ($email === '' || ! filter_var($email, FILTER_VALIDATE_EMAIL)) {
            return $this->fail('Email tidak valid.', 422);
        }

        try {
            (new AuthService())->forgotPassword($email);
        } catch (\Throwable $e) {
            log_message('error', 'forgot-password: ' . $e->getMessage());
        }

        // Response generik — tidak membocorkan apakah email terdaftar.
        return $this->respond(null, 'Jika email terdaftar, tautan reset password telah dikirim.');
    }

    #[OA\Post(
        path: '/api/v1/auth/reset-password',
        tags: ['auth'],
        summary: 'Set password baru via token',
        responses: [new OA\Response(response: 200, description: 'Password diubah')]
    )]
    public function resetPassword()
    {
        $input    = $this->jsonBody();
        $token    = trim((string) ($input['token'] ?? ''));
        $password = (string) ($input['password'] ?? '');

        if ($token === '' || strlen($password) < 8) {
            return $this->fail('Token wajib diisi dan password minimal 8 karakter.', 422);
        }

        $ok = (new AuthService())->resetPassword($token, $password);

        if (! $ok) {
            return $this->fail('Tautan reset tidak valid atau sudah kedaluwarsa.', 422);
        }

        return $this->respond(null, 'Password berhasil diubah. Silakan login.');
    }

    public function refresh()
    {
        $input = $this->jsonBody();
        $refreshToken = trim((string) ($input['refresh_token'] ?? ''));

        if ($refreshToken === '') {
            return $this->fail('Refresh token wajib diisi.', 422);
        }

        $result = (new AuthService())->refresh($refreshToken);

        if ($result === null) {
            return $this->fail('Refresh token tidak valid atau kedaluwarsa.', 401);
        }

        return $this->respond($result, 'Token diperbarui.');
    }

    public function me()
    {
        return $this->respond([
            'user' => $this->currentUserProfile(),
        ], 'Profil pengguna aktif.');
    }

    /**
     * Perbarui profil pengguna aktif (saat ini: nama tampilan).
     * Mobile memakai PATCH /auth/me.
     */
    public function updateMe()
    {
        $input = $this->jsonBody();
        $name  = trim((string) ($input['name'] ?? ''));

        if ($name === '') {
            return $this->fail('Nama wajib diisi.', 422);
        }

        if (mb_strlen($name) > 255) {
            return $this->fail('Nama maksimal 255 karakter.', 422);
        }

        $userId = (int) CurrentUser::id();
        (new UserModel())->update($userId, [
            'name'            => $name,
            'updated_user_id' => $userId,
        ]);

        return $this->respond([
            'user' => $this->currentUserProfile(),
        ], 'Profil pengguna diperbarui.');
    }

    /**
     * Ubah password pengguna aktif. Mobile memakai POST /auth/me/password.
     *
     * Setelah password diganti, seluruh refresh token dicabut (sesi di
     * perangkat lain berakhir); access token aktif tetap berlaku sampai
     * masa berlakunya habis.
     */
    public function changePassword()
    {
        $input       = $this->jsonBody();
        $current     = (string) ($input['current_password'] ?? '');
        $newPassword = (string) ($input['new_password'] ?? '');

        if ($current === '' || $newPassword === '') {
            return $this->fail('Password lama dan password baru wajib diisi.', 422);
        }

        if (strlen($newPassword) < 8) {
            return $this->fail('Password baru minimal 8 karakter.', 422);
        }

        $userModel = new UserModel();
        $user      = $userModel->find((int) CurrentUser::id());

        if (! is_array($user) || ! password_verify($current, $user['password'])) {
            return $this->fail('Password lama salah.', 422);
        }

        $userModel->update($user['id'], [
            'password'           => password_hash($newPassword, PASSWORD_BCRYPT),
            'refresh_token_hash' => null,
            'token_expired_at'   => null,
        ]);

        return $this->respond(null, 'Password berhasil diubah.');
    }

    /**
     * Akhiri SEMUA sesi pengguna aktif (semua perangkat): cabut refresh token.
     * Access token yang sudah terbit tetap berlaku sampai masa berlakunya habis
     * (paling lama beberapa menit), setelah itu perangkat dipaksa login ulang.
     *
     * POST /auth/logout-all
     */
    public function logoutAll()
    {
        $userId = (int) CurrentUser::id();

        (new UserModel())->update($userId, [
            'refresh_token_hash' => null,
            'token_expired_at'   => null,
        ]);

        return $this->respond(null, 'Semua sesi perangkat telah diakhiri.');
    }

    /**
     * Unggah foto profil (multipart `photo`) → simpan ke /uploads/avatars dan
     * perbarui `tbl_users.user_image`. Mobile memakai POST /auth/me/photo.
     */
    public function uploadPhoto()
    {
        $file = $this->request->getFile('photo');

        if ($file === null || ! $file->isValid() || $file->getError() === UPLOAD_ERR_NO_FILE) {
            return $this->fail('Berkas foto tidak ditemukan atau tidak valid.', 422);
        }

        $allowed = ['image/jpeg', 'image/png', 'image/webp', 'image/jpg'];
        if (! in_array(strtolower((string) $file->getMimeType()), $allowed, true)) {
            return $this->fail('Format foto harus JPG, PNG, atau WEBP.', 422);
        }

        if ($file->getSize() > 4 * 1024 * 1024) {
            return $this->fail('Ukuran foto maksimal 4 MB.', 422);
        }

        $userId = (int) CurrentUser::id();

        // Direktori publik: <docroot>/uploads/avatars (FCPATH = public_html/sanadiq).
        $dir = rtrim(FCPATH, '/\\') . DIRECTORY_SEPARATOR . 'uploads' . DIRECTORY_SEPARATOR . 'avatars';
        if (! is_dir($dir) && ! mkdir($dir, 0775, true) && ! is_dir($dir)) {
            return $this->fail('Gagal membuat direktori unggahan.', 500);
        }

        $ext  = strtolower($file->getClientExtension() ?: 'jpg');
        $ext  = $ext === 'jpeg' ? 'jpg' : $ext;
        $name = 'user_' . $userId . '_' . time() . '.' . $ext;

        try {
            $file->move($dir, $name, true);
        } catch (\Throwable $e) {
            return $this->fail('Gagal menyimpan foto: ' . $e->getMessage(), 500);
        }

        $path = '/uploads/avatars/' . $name;

        // Hapus foto lama (bila ada) agar tidak menumpuk.
        $userModel = new UserModel();
        $old       = $userModel->find($userId);
        if (is_array($old) && ! empty($old['user_image'])) {
            $oldFile = rtrim(FCPATH, '/\\') . str_replace('/', DIRECTORY_SEPARATOR, (string) $old['user_image']);
            if (is_file($oldFile)) {
                @unlink($oldFile);
            }
        }

        $userModel->update($userId, ['user_image' => $path]);

        return $this->respondRaw(['user_image' => $path], 'Foto profil diperbarui.');
    }

    /**
     * Baris pengguna aktif tanpa kolom kredensial sensitif.
     */
    private function currentUserProfile(): ?array
    {
        $user = (new UserModel())->find((int) CurrentUser::id());

        if (is_array($user)) {
            unset($user['password'], $user['refresh_token_hash'], $user['token_expired_at']);
        }

        return is_array($user) ? $user : CurrentUser::get();
    }
}