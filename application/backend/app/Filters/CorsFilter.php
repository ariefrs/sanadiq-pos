<?php

declare(strict_types=1);

namespace App\Filters;

use CodeIgniter\Filters\FilterInterface;
use CodeIgniter\HTTP\RequestInterface;
use CodeIgniter\HTTP\ResponseInterface;

/**
 * CORS untuk API stateless.
 *
 * Menangani preflight OPTIONS (204 + header) dan menempelkan header
 * Access-Control-* pada setiap response, sehingga client Flutter (web/PWA)
 * bisa memanggil API lintas origin.
 */
class CorsFilter implements FilterInterface
{
    public function before(RequestInterface $request, $arguments = null)
    {
        if (strtoupper($request->getMethod()) === 'OPTIONS') {
            $response = service('response');

            return $this->applyHeaders($response)->setStatusCode(204);
        }

        return $request;
    }

    public function after(RequestInterface $request, ResponseInterface $response, $arguments = null)
    {
        return $this->applyHeaders($response);
    }

    private function applyHeaders(ResponseInterface $response): ResponseInterface
    {
        $allowed = (string) env('CORS_ALLOWED_ORIGINS', '*');

        return $response
            ->setHeader('Access-Control-Allow-Origin', $allowed)
            ->setHeader('Access-Control-Allow-Methods', 'GET, POST, PUT, PATCH, DELETE, OPTIONS')
            ->setHeader('Access-Control-Allow-Headers', 'Authorization, Content-Type, X-Requested-With')
            ->setHeader('Access-Control-Max-Age', '86400');
    }
}