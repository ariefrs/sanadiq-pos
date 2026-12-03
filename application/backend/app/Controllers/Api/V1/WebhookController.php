<?php

declare(strict_types=1);

namespace App\Controllers\Api\V1;

use App\Services\TopupService;

/**
 * Webhook verifikasi top-up dari pihak eksternal (payment gateway/telegram).
 *
 * Autentikasi memakai shared secret; pemrosesan idempotent (verifyByOrderId
 * mewarisi logika FOR UPDATE + is_verified check yang sama).
 */
class WebhookController extends ApiController
{
    public function topupVerify()
    {
        $secret = (string) env('PAYMENT_WEBHOOK_SECRET', '');
        $provided = (string) $this->request->getHeaderLine('X-Webhook-Secret');

        if ($secret === '' || ! hash_equals($secret, $provided)) {
            return $this->fail('Signature webhook tidak valid.', 401);
        }

        $input = $this->jsonBody();
        $orderId = trim((string) ($input['order_id'] ?? ''));

        if ($orderId === '') {
            return $this->fail('Field "order_id" wajib diisi.', 422);
        }

        $result = (new TopupService())->verifyByOrderId($orderId, 0);

        return match ($result['status']) {
            'verified', 'already_verified'
                => $this->respond($result, 'Webhook diproses.'),
            'not_found'
                => $this->fail('Invoice tidak ditemukan.', 404),
        };
    }
}