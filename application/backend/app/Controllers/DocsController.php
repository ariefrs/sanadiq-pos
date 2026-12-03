<?php

declare(strict_types=1);

namespace App\Controllers;

use OpenApi\Attributes as OA;
use OpenApi\Generator;

/**
 * Membuat & menyajikan spesifikasi OpenAPI (mutakhir) dari anotasi pada
 * controller. Endpoint publik: GET /api/docs.
 */
#[OA\Info(
    title: 'Sanadiq POS API',
    version: '1.0.0',
    description: 'REST API Sanadiq POS — POS SaaS offline-first multi-tenant.',
)]
#[OA\Tag(name: 'auth', description: 'Registrasi, login, refresh token.')]
#[OA\Tag(name: 'catalog', description: 'Kategori, produk, inventori, resep.')]
#[OA\Tag(name: 'settings', description: 'Fitur modular & feature gating.')]
class DocsController extends BaseController
{
    public function index()
    {
        $openapi = (new Generator())->generate([APPPATH . 'Controllers']);

        if ($openapi === null) {
            return $this->response
                ->setStatusCode(500)
                ->setJSON(['status' => 'error', 'message' => 'Gagal membuat spesifikasi OpenAPI.']);
        }

        return $this->response
            ->setContentType('application/json')
            ->setBody($openapi->toJson());
    }
}