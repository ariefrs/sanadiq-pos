<?php

declare(strict_types=1);

namespace App\Controllers\Api\V1;

use App\Services\CurrentUser;
use App\Services\SyncService;
use OpenApi\Attributes as OA;

/**
 * Sinkronisasi batch order offline (idempotent).
 */
class SyncController extends ApiController
{
    #[OA\Post(
        path: '/api/v1/sync/orders',
        tags: ['catalog'],
        summary: 'Batch sync order offline',
        responses: [new OA\Response(response: 200, description: 'Batch diproses')]
    )]
    public function orders()
    {
        // Validasi payload SEBELUM menyentuh database (lazy connection).
        $input = $this->jsonBody();

        // Terima dua bentuk payload: {"orders":[...]} maupun array order
        // mentah [...]. Versi APK lama mengirim daftar order secara langsung.
        $orders = $input['orders'] ?? null;
        if (! is_array($orders) && array_is_list($input)) {
            $orders = $input;
        }

        if (! is_array($orders)) {
            return $this->fail('Field "orders" wajib berupa array.', 422);
        }

        $maxBatch = (int) env('SYNC_MAX_BATCH_SIZE', 50);

        if (count($orders) === 0) {
            return $this->fail('Batch tidak boleh kosong.', 422);
        }

        if (count($orders) > $maxBatch) {
            return $this->fail("Maksimal {$maxBatch} order per batch.", 422);
        }

        $merchantId = CurrentUser::merchantId();

        try {
            $result = (new SyncService())->syncOrders(
                (int) $merchantId,
                (int) CurrentUser::id(),
                $orders
            );
        } catch (\Throwable $e) {
            log_message('error', 'sync/orders: ' . $e->getMessage());

            return $this->fail('Gagal memproses batch sync.', 500);
        }

        return $this->respondRaw($result, 'Batch sync selesai diproses.');
    }
}