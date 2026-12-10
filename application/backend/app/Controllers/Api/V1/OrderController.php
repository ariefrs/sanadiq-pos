<?php

declare(strict_types=1);

namespace App\Controllers\Api\V1;

use App\Services\CurrentUser;
use App\Services\OrderService;

/**
 * Daftar penjualan (riwayat) & detail/void order.
 */
class OrderController extends ApiController
{
    private OrderService $service;

    public function __construct()
    {
        $this->service = new OrderService();
    }

    public function index()
    {
        $from  = (string) ($this->request->getGet('from') ?? '');
        $to    = (string) ($this->request->getGet('to') ?? '');
        $q     = $this->request->getGet('q');
        $limit = (int) ($this->request->getGet('limit') ?? 100);

        $statusRaw = $this->request->getGet('status');
        $status = ($statusRaw !== null && $statusRaw !== '') ? (int) $statusRaw : null;

        $payment = $this->request->getGet('payment');

        $list = $this->service->list(
            (int) CurrentUser::merchantId(),
            $from,
            $to,
            $status,
            is_string($q) && $q !== '' ? $q : null,
            $limit,
            is_string($payment) && $payment !== '' ? $payment : null
        );

        return $this->respond($list, 'Daftar penjualan.');
    }

    public function show($id = null)
    {
        $detail = $this->service->detail((int) CurrentUser::merchantId(), (int) $id);

        return $detail === null
            ? $this->fail('Order tidak ditemukan.', 404)
            : $this->respondRaw($detail, 'Detail order.');
    }

    public function voidOrder($id = null)
    {
        $ok = $this->service->voidOrder((int) CurrentUser::merchantId(), (int) $id);

        return $ok
            ? $this->respondRaw(['order_id' => (int) $id, 'status' => 9], 'Order dibatalkan.')
            : $this->fail('Order tidak ditemukan.', 404);
    }
}
