<?php

declare(strict_types=1);

namespace App\Controllers\Api\V1;

use App\Services\CurrentUser;
use App\Services\TopupService;

/**
 * Top-up token: paket, invoice, bukti transfer, verifikasi.
 */
class TopupController extends ApiController
{
    private TopupService $service;

    public function __construct()
    {
        $this->service = new TopupService();
    }

    public function packages()
    {
        $rows = $this->service->packages();

        // Katalog lengkap: paket + rekening tujuan + tarif token (kontrak mobile).
        return $this->respondRaw([
            'data'               => $rows,
            'banks'              => $this->service->bankAccounts(),
            'invoice_ttl_hours'  => 24,
            'token_rate'         => (int) env('PRICE_PER_TOKEN', 5),
        ], 'Daftar paket top-up.');
    }

    public function invoices()
    {
        return $this->respond(
            $this->service->listInvoices((int) CurrentUser::merchantId()),
            'Daftar invoice top-up.'
        );
    }

    /**
     * Buat invoice dari payload mobile (`package_code` / `tokens` + `amount_paid`).
     */
    public function request()
    {
        $input = $this->jsonBody();

        $packageCode   = trim((string) ($input['package_code'] ?? ''));
        $tokens        = (int) ($input['tokens'] ?? 0);
        $amountPaid    = (float) ($input['amount_paid'] ?? 0);
        $paymentMethod = isset($input['payment_method']) ? (string) $input['payment_method'] : null;

        try {
            if ($packageCode !== '') {
                $invoice = $this->service->createInvoiceByCode(
                    (int) CurrentUser::merchantId(),
                    (int) CurrentUser::id(),
                    $packageCode,
                    $paymentMethod
                );
            } else {
                $invoice = $this->service->createCustomInvoice(
                    (int) CurrentUser::merchantId(),
                    (int) CurrentUser::id(),
                    $amountPaid,
                    $tokens,
                    $paymentMethod
                );
            }
        } catch (\RuntimeException $e) {
            return $this->fail($e->getMessage(), 422);
        }

        // Objek tunggal → field di level atas body (bukan dibungkus `data`),
        // sesuai kontrak `TopupInvoice.fromJson(res)` di mobile.
        return $this->respondRaw($invoice, 'Invoice top-up dibuat.', 201);
    }

    public function createInvoice()
    {
        $input = $this->jsonBody();

        if (! $this->validate(['package_id' => 'required|integer'])) {
            return $this->fail(implode(' ', $this->validator->getErrors()), 422);
        }

        try {
            $invoice = $this->service->createInvoice(
                (int) CurrentUser::merchantId(),
                (int) CurrentUser::id(),
                (int) $input['package_id'],
                isset($input['payment_method']) ? (string) $input['payment_method'] : null
            );
        } catch (\RuntimeException $e) {
            return $this->fail($e->getMessage(), 422);
        }

        return $this->respond($invoice, 'Invoice top-up dibuat.', 201);
    }

    /**
     * Detail invoice via `order_id` (string) atau id numerik.
     */
    public function show(string $id)
    {
        $merchantId = (int) CurrentUser::merchantId();
        $invoiceId  = $this->service->resolveInvoiceId($id, $merchantId);

        if ($invoiceId === null) {
            return $this->fail('Invoice tidak ditemukan.', 404);
        }

        $invoice = $this->service->findInvoice($invoiceId, $merchantId);

        return $invoice === null
            ? $this->fail('Invoice tidak ditemukan.', 404)
            : $this->respondRaw($invoice, 'Detail invoice top-up.');
    }

    public function uploadProof(string $id)
    {
        $merchantId = (int) CurrentUser::merchantId();
        $invoiceId  = $this->service->resolveInvoiceId($id, $merchantId);

        if ($invoiceId === null) {
            return $this->fail('Invoice tidak ditemukan.', 404);
        }

        // Bukti bisa berupa file multipart `proof` (mobile) atau string base64/
        // path `proof_image` (kompatibilitas lama).
        $proofPath = null;
        $file = $this->request->getFile('proof');

        if ($file !== null && $file->isValid() && $file->getError() !== UPLOAD_ERR_NO_FILE) {
            $allowed = ['image/jpeg', 'image/jpg', 'image/png', 'image/webp', 'application/pdf'];
            if (! in_array(strtolower((string) $file->getMimeType()), $allowed, true)) {
                return $this->fail('Format bukti harus JPG, PNG, WEBP, atau PDF.', 422);
            }
            if ($file->getSize() > 4 * 1024 * 1024) {
                return $this->fail('Ukuran bukti maksimal 4 MB.', 422);
            }

            $dir = rtrim(FCPATH, '/\\') . DIRECTORY_SEPARATOR . 'uploads' . DIRECTORY_SEPARATOR . 'topup';
            if (! is_dir($dir) && ! mkdir($dir, 0775, true) && ! is_dir($dir)) {
                return $this->fail('Gagal menyiapkan penyimpanan bukti.', 500);
            }

            $ext  = strtolower($file->getClientExtension() ?: 'jpg');
            $ext  = $ext === 'jpeg' ? 'jpg' : $ext;
            $name = 'topup_' . $invoiceId . '_' . time() . '.' . $ext;

            try {
                $file->move($dir, $name, true);
            } catch (\Throwable $e) {
                return $this->fail('Gagal menyimpan bukti: ' . $e->getMessage(), 500);
            }

            $proofPath = '/uploads/topup/' . $name;
        } else {
            $input = $this->jsonBody();
            $proofPath = isset($input['proof_image']) ? (string) $input['proof_image'] : null;
        }

        if ($proofPath === null || $proofPath === '') {
            return $this->fail('Bukti transfer wajib dilampirkan.', 422);
        }

        $senderName = $this->request->getPost('sender_name');
        if ($senderName === null) {
            $input = $this->jsonBody();
            $senderName = $input['sender_name'] ?? null;
        }

        $result = $this->service->uploadProof(
            $merchantId,
            $invoiceId,
            $proofPath,
            $senderName !== null ? (string) $senderName : null
        );

        return $this->respondRaw([
            'telegram_sent' => $result['telegram_sent'],
            'invoice'       => $result['invoice'],
        ], 'Bukti transfer dilampirkan.');
    }

    public function verify(int $id)
    {
        if (CurrentUser::roleId() !== 1) {
            return $this->fail('Hanya Super Admin yang bisa memverifikasi top-up.', 403);
        }

        $result = $this->service->verifyInvoice($id, (int) CurrentUser::id());

        return match ($result['status']) {
            'verified'          => $this->respond($result, 'Top-up terverifikasi & token dikreditkan.'),
            'already_verified'  => $this->respond($result, 'Invoice sudah terverifikasi.'),
            default             => $this->fail('Invoice tidak ditemukan.', 404),
        };
    }
}