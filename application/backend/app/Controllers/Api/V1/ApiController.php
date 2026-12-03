<?php

declare(strict_types=1);

namespace App\Controllers\Api\V1;

use App\Controllers\BaseController;
use CodeIgniter\HTTP\ResponseInterface;

/**
 * Basis untuk seluruh controller API v1.
 *
 * Menyeragamkan format respons `{status, message, data}` sesuai kontrak di
 * IMPLEMENTATION.md, serta helper membaca payload JSON.
 */
abstract class ApiController extends BaseController
{
    /**
     * Respons sukses (2xx).
     */
    protected function respond(mixed $data = null, string $message = 'OK', int $code = 200): ResponseInterface
    {
        return $this->response
            ->setStatusCode($code)
            ->setJSON([
                'status'  => 'success',
                'message' => $message,
                'data'    => $data,
            ]);
    }

    /**
     * Respons gagal/error (4xx/5xx).
     */
    protected function fail(string $message, int $code = 400): ResponseInterface
    {
        return $this->response
            ->setStatusCode($code)
            ->setJSON([
                'status'  => 'error',
                'message' => $message,
                'data'    => null,
            ]);
    }

    /**
     * Payload JSON request sebagai array asosiatif (atau [] bila kosong/invalid).
     *
     * @return array<string, mixed>
     */
    protected function jsonBody(): array
    {
        $body = $this->request->getJSON(true);

        return is_array($body) ? $body : [];
    }
}