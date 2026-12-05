<?php

declare(strict_types=1);

namespace App\Controllers;

/**
 * Halaman web publik untuk alur lupa password & reset password.
 *
 * - GET /lupa-password         → formulir minta tautan reset
 * - GET /reset-password?token= → formulir set password baru (dari tautan email)
 *
 * Halaman ini hanya menyajikan UI; aksi sesungguhnya memanggil REST API
 * `POST /api/v1/auth/forgot-password` dan `POST /api/v1/auth/reset-password`.
 */
class PasswordController extends BaseController
{
    public function forgotForm(): string
    {
        return view('forgot_password');
    }

    public function resetForm(): string
    {
        return view('reset_password', [
            'token' => (string) ($this->request->getGet('token') ?? ''),
        ]);
    }
}