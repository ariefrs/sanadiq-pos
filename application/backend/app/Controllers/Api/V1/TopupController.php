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
        return $this->respond($this->service->packages(), 'Daftar paket top-up.');
    }

    public function invoices()
    {
        return $this->respond(
            $this->service->listInvoices((int) CurrentUser::merchantId()),
            'Daftar invoice top-up.'
        );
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

    public function uploadProof(int $id)
    {
        $input = $this->jsonBody();

        if (! $this->validate([
            'proof_image' => 'required|max_length[255]',
            'sender_name' => 'permit_empty|max_length[150]',
        ])) {
            return $this->fail(implode(' ', $this->validator->getErrors()), 422);
        }

        $invoice = $this->service->uploadProof(
            (int) CurrentUser::merchantId(),
            $id,
            (string) $input['proof_image'],
            isset($input['sender_name']) ? (string) $input['sender_name'] : null
        );

        return $invoice === null
            ? $this->fail('Invoice tidak ditemukan.', 404)
            : $this->respond($invoice, 'Bukti transfer dilampirkan.');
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