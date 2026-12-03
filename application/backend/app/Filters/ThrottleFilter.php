<?php

declare(strict_types=1);

namespace App\Filters;

use CodeIgniter\Filters\FilterInterface;
use CodeIgniter\HTTP\RequestInterface;
use CodeIgniter\HTTP\ResponseInterface;

/**
 * Rate limiting berbasis CodeIgniter Throttler.
 *
 * Diterapkan pada route rentan brute-force (`/auth/*`), memakai kunci per
 * alamat IP. Kapasitas & jendela bisa diatur via env.
 */
class ThrottleFilter implements FilterInterface
{
    public function before(RequestInterface $request, $arguments = null)
    {
        $throttler = service('throttler');
        $capacity = (int) env('RATE_LIMIT_AUTH_MAX', 10);
        $window = (int) env('RATE_LIMIT_AUTH_WINDOW', 60);

        $key = 'auth_' . $request->getIPAddress();

        if ($throttler->check($key, $capacity, $window) === false) {
            $wait = max(1, $throttler->getTokenTime());

            $response = service('response')
                ->setStatusCode(429)
                ->setJSON([
                    'status'  => 'error',
                    'message' => 'Terlalu banyak percobaan. Coba lagi dalam ' . $wait . ' detik.',
                    'data'    => ['retry_after' => $wait],
                ]);

            return $response->setHeader('Retry-After', (string) $wait);
        }

        return $request;
    }

    public function after(RequestInterface $request, ResponseInterface $response, $arguments = null)
    {
        return $response;
    }
}