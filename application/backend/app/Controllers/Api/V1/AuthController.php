<?php

declare(strict_types=1);

namespace App\Controllers\Api\V1;

use App\Services\AuthService;
use App\Services\CurrentUser;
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
            'user'     => CurrentUser::get(),
        ], 'Profil pengguna aktif.');
    }
}