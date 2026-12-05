<?php

declare(strict_types=1);

namespace App\Controllers\Api\V1;

use App\Services\CurrentUser;
use App\Services\TokenStatsService;

/**
 * Statistik pemakaian token & log mutasi (terpaginasi).
 */
class TokenController extends ApiController
{
    private TokenStatsService $service;

    public function __construct()
    {
        $this->service = new TokenStatsService();
    }

    public function stats()
    {
        $range = (string) ($this->request->getGet('range') ?? '30d');
        $allowed = ['7d', '30d', 'month'];

        if (! in_array($range, $allowed, true)) {
            $range = '30d';
        }

        $from = $this->request->getGet('from');
        $to   = $this->request->getGet('to');

        $data = $this->service->stats(
            (int) CurrentUser::merchantId(),
            $range,
            is_string($from) ? $from : null,
            is_string($to) ? $to : null
        );

        return $this->respondRaw($data, 'Statistik token.');
    }

    public function logs()
    {
        $type  = $this->request->getGet('type');
        $q     = $this->request->getGet('q');
        $page  = (int) ($this->request->getGet('page') ?? 1);
        $limit = (int) ($this->request->getGet('limit') ?? 20);

        $result = $this->service->logs(
            (int) CurrentUser::merchantId(),
            is_string($type) ? $type : null,
            is_string($q) && $q !== '' ? $q : null,
            $page,
            $limit
        );

        return $this->respondRaw([
            'data' => $result['entries'],
            'meta' => ['total' => $result['total'], 'page' => max(1, $page), 'limit' => $limit],
        ], 'Log mutasi token.');
    }
}
