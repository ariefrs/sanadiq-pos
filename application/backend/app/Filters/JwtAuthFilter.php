<?php

declare(strict_types=1);

namespace App\Filters;

use App\Services\CurrentUser;
use App\Services\JwtService;
use CodeIgniter\Filters\FilterInterface;
use CodeIgniter\HTTP\RequestInterface;
use CodeIgniter\HTTP\ResponseInterface;

/**
 * Autentikasi stateless JWT (Bearer token).
 *
 * Diterapkan hanya pada route yang dilindungi (grup `api/v1` selain endpoint
 * publik `auth/register` & `auth/login`). Pada token valid, identitas user
 * disimpan ke CurrentUser; sebaliknya mengembalikan 401.
 */
class JwtAuthFilter implements FilterInterface
{
    public function before(RequestInterface $request, $arguments = null)
    {
        $token = $this->extractBearer($request);

        if ($token === null) {
            return $this->unauthorized('Token autentikasi tidak ditemukan.');
        }

        try {
            $payload = (new JwtService())->decode($token);
        } catch (\Throwable $e) {
            return $this->unauthorized('Token tidak valid atau kedaluwarsa.');
        }

        if (($payload['type'] ?? null) !== 'access') {
            return $this->unauthorized('Tipe token tidak sesuai untuk request ini.');
        }

        CurrentUser::set([
            'id'          => (int) ($payload['sub'] ?? 0),
            'merchant_id' => isset($payload['merchant_id']) ? (int) $payload['merchant_id'] : null,
            'role_id'     => (int) ($payload['role_id'] ?? 0),
            'email'       => (string) ($payload['email'] ?? ''),
        ]);

        return $request;
    }

    public function after(RequestInterface $request, ResponseInterface $response, $arguments = null)
    {
        return $response;
    }

    private function extractBearer(RequestInterface $request): ?string
    {
        $header = $request->getHeaderLine('Authorization');

        if (preg_match('/^Bearer\s+(.+)$/i', $header, $m) === 1) {
            $token = trim($m[1]);

            return $token === '' ? null : $token;
        }

        return null;
    }

    private function unauthorized(string $message): ResponseInterface
    {
        return service('response')
            ->setJSON(['status' => 'error', 'message' => $message])
            ->setStatusCode(401);
    }
}