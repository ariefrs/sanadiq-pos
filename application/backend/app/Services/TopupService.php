<?php

declare(strict_types=1);

namespace App\Services;

use App\Models\MerchantModel;
use CodeIgniter\Database\BaseConnection;

/**
 * Modul top-up token: paket, invoice, unggah bukti, verifikasi (idempotent).
 *
 * Verifikasi memakai pessimistic lock + `is_verified=0` agar kredit token
 * tidak pernah terjadi dua kali (webhook idempotency).
 */
class TopupService
{
    private BaseConnection $db;

    public function __construct()
    {
        $this->db = db_connect();
    }

    /**
     * Daftar paket aktif (di-cache file, jarang berubah).
     */
    public function packages(): array
    {
        $cached = cache('topup_packages');
        if ($cached !== null) {
            return $cached;
        }

        $rows = $this->db->table('tbl_topup_packages')
            ->where('is_active', 1)
            ->orderBy('sort_order', 'ASC')
            ->get()
            ->getResultArray();

        $rows = array_map(fn ($r) => $this->castNumeric($r, ['price', 'price_before']), $rows);

        cache()->save('topup_packages', $rows, (int) env('CACHE_MASTER_TTL', 21600));

        return $rows;
    }

    /**
     * Buat invoice top-up (status pending).
     */
    public function createInvoice(int $merchantId, int $userId, int $packageId, ?string $paymentMethod = null): array
    {
        $package = $this->db->table('tbl_topup_packages')
            ->where('id', $packageId)
            ->where('is_active', 1)
            ->get()
            ->getRowArray();

        if ($package === null) {
            throw new \RuntimeException('Paket tidak ditemukan atau nonaktif.');
        }

        $merchant = (new MerchantModel())->find($merchantId);
        $merchantCode = isset($merchant['code']) ? (string) $merchant['code'] : 'XXXX';

        $orderId = sprintf(
            'SNDQ-%s-TOP-%s-%04X',
            $merchantCode,
            date('ymd'),
            random_int(0, 0xFFFF)
        );

        $amountPaid = (float) $package['price'];
        $uniqueCode = random_int(0, 999);
        $transferTotal = $amountPaid + $uniqueCode;
        $tokensRewarded = (int) $package['tokens'];

        $bank = $this->firstBankAccount();

        $this->db->table('tbl_topup_invoices')->insert([
            'merchant_id'       => $merchantId,
            'user_id'           => $userId,
            'order_id'          => $orderId,
            'amount_paid'       => $amountPaid,
            'unique_code'       => $uniqueCode,
            'transfer_total'    => $transferTotal,
            'tokens_rewarded'   => $tokensRewarded,
            'payment_status'    => 'pending',
            'is_verified'       => 0,
            'payment_method'    => $paymentMethod,
            'bank_account_no'   => $bank['no'] ?? null,
            'bank_account_name' => $bank['name'] ?? null,
            'expires_at'        => date('Y-m-d H:i:s', time() + 86400),
        ]);

        $invoiceId = (int) $this->db->insertID();

        return $this->findInvoice($invoiceId, $merchantId) ?? [];
    }

    /**
     * Lampirkan bukti transfer (menunggu verifikasi).
     */
    public function uploadProof(int $merchantId, int $invoiceId, string $proofImage, ?string $senderName = null): ?array
    {
        $invoice = $this->findInvoice($invoiceId, $merchantId);
        if ($invoice === null) {
            return null;
        }

        $this->db->table('tbl_topup_invoices')
            ->where('id', $invoiceId)
            ->where('merchant_id', $merchantId)
            ->update([
                'proof_image'       => $proofImage,
                'sender_name'       => $senderName,
                'payment_status'    => 'waiting_verification',
                'proof_uploaded_at' => date('Y-m-d H:i:s'),
                'uploaded_at'       => date('Y-m-d H:i:s'),
            ]);

        return $this->findInvoice($invoiceId, $merchantId);
    }

    /**
     * Verifikasi invoice & kreditkan token (idempotent).
     *
     * @return array{status:string, invoice:?array, token_balance:?int}
     */
    public function verifyInvoice(int $invoiceId, int $verifierId, ?int $merchantId = null): array
    {
        $this->db->transBegin();

        try {
            $builder = $this->db->table('tbl_topup_invoices')->where('id', $invoiceId);
            if ($merchantId !== null) {
                $builder->where('merchant_id', $merchantId);
            }

            $invoice = $builder->get()->getRowArray();

            if ($invoice === null) {
                $this->db->transRollback();

                return ['status' => 'not_found', 'invoice' => null, 'token_balance' => null];
            }

            // Sudah terverifikasi → idempotent success.
            if ((int) $invoice['is_verified'] === 1) {
                $this->db->transRollback();

                return ['status' => 'already_verified', 'invoice' => $invoice, 'token_balance' => null];
            }

            // Kunci baris invoice agar tidak kredit ganda (idempotency).
            $locked = $this->db->query(
                'SELECT id, is_verified, tokens_rewarded, merchant_id, order_id FROM tbl_topup_invoices WHERE id = ? FOR UPDATE',
                [$invoiceId]
            )->getRowArray();

            if ($locked === null || (int) $locked['is_verified'] === 1) {
                $this->db->transRollback();

                return ['status' => 'already_verified', 'invoice' => $locked ?? $invoice, 'token_balance' => null];
            }

            $tokens = (int) $locked['tokens_rewarded'];
            $invoiceMerchantId = (int) $locked['merchant_id'];

            // Kredit saldo merchant (boleh keluar dari status grace).
            $merchant = $this->db->query(
                'SELECT token_balance FROM tbl_merchants WHERE id = ? FOR UPDATE',
                [$invoiceMerchantId]
            )->getRowArray();

            if ($merchant === null) {
                throw new \RuntimeException('Merchant tidak ditemukan.');
            }

            $balanceBefore = (int) $merchant['token_balance'];
            $balanceAfter = $balanceBefore + $tokens;

            $this->db->table('tbl_merchants')->where('id', $invoiceMerchantId)->update([
                'token_balance' => $balanceAfter,
                'billing_state' => $this->billingStateAfterTopup($balanceAfter),
            ]);

            $this->db->table('tbl_logs')->insert([
                'merchant_id'    => $invoiceMerchantId,
                'user_id'        => $verifierId,
                'type'           => 'topup',
                'description'    => "Top-up terverifikasi: {$locked['order_id']} (+{$tokens} token).",
                'amount'         => $tokens,
                'order_count'    => 0,
                'balance_before' => $balanceBefore,
                'balance_after'  => $balanceAfter,
                'reference_id'   => (string) $locked['order_id'],
            ]);

            $this->db->table('tbl_topup_invoices')->where('id', $invoiceId)->update([
                'is_verified'    => 1,
                'payment_status' => 'verified',
                'verified_at'    => date('Y-m-d H:i:s'),
                'verified_by'    => $verifierId,
            ]);

            $this->db->transCommit();
        } catch (\Throwable $e) {
            $this->db->transRollback();
            throw $e;
        }

        $invoice = $this->db->table('tbl_topup_invoices')->where('id', $invoiceId)->get()->getRowArray();

        return [
            'status'        => 'verified',
            'invoice'       => is_array($invoice) ? $this->castNumeric($invoice, ['amount_paid', 'transfer_total']) : null,
            'token_balance' => $balanceAfter,
        ];
    }

    public function listInvoices(int $merchantId): array
    {
        $rows = $this->db->table('tbl_topup_invoices')
            ->where('merchant_id', $merchantId)
            ->orderBy('id', 'DESC')
            ->get()
            ->getResultArray();

        return array_map(fn ($r) => $this->castNumeric($r, ['amount_paid', 'transfer_total']), $rows);
    }

    /**
     * Verifikasi via order_id (untuk webhook eksternal).
     *
     * @return array{status:string, invoice:?array, token_balance:?int}
     */
    public function verifyByOrderId(string $orderId, int $verifierId): array
    {
        $invoice = $this->db->table('tbl_topup_invoices')
            ->where('order_id', $orderId)
            ->get()
            ->getRowArray();

        if ($invoice === null) {
            return ['status' => 'not_found', 'invoice' => null, 'token_balance' => null];
        }

        // Webhook sistem tanpa sesi user — atribusikan ke Super Admin.
        if ($verifierId <= 0) {
            $verifierId = $this->superAdminId();
        }

        return $this->verifyInvoice((int) $invoice['id'], $verifierId);
    }

    private function superAdminId(): int
    {
        $admin = $this->db->table('tbl_users')
            ->where('role_id', 1)
            ->where('status', 1)
            ->orderBy('id', 'ASC')
            ->limit(1)
            ->get()
            ->getRowArray();

        if ($admin === null) {
            throw new \RuntimeException('Tidak ada Super Admin untuk verifikasi webhook.');
        }

        return (int) $admin['id'];
    }

    // ---------------------------------------------------------------------
    // Helper
    // ---------------------------------------------------------------------

    private function findInvoice(int $invoiceId, int $merchantId): ?array
    {
        $row = $this->db->table('tbl_topup_invoices')
            ->where('id', $invoiceId)
            ->where('merchant_id', $merchantId)
            ->get()
            ->getRowArray();

        return is_array($row) ? $this->castNumeric($row, ['amount_paid', 'transfer_total']) : null;
    }

    /**
     * Normalisasi kolom DECIMAL (MySQL mengembalikan sebagai string) menjadi
     * float agar konsumen Dart bisa `as num` tanpa error tipe.
     *
     * @param array<string, mixed> $row
     * @param array<int, string>   $fields
     * @return array<string, mixed>
     */
    private function castNumeric(array $row, array $fields): array
    {
        foreach ($fields as $field) {
            if (array_key_exists($field, $row) && $row[$field] !== null && $row[$field] !== '') {
                $row[$field] = (float) $row[$field];
            }
        }

        return $row;
    }

    /**
     * @return array{no:?string, name:?string}
     */
    private function firstBankAccount(): array
    {
        $banks = [
            ['BANK_MANDIRI_ACCOUNT', 'BANK_MANDIRI_NAME'],
            ['BANK_BCA_ACCOUNT', 'BANK_BCA_NAME'],
            ['BANK_BRI_ACCOUNT', 'BANK_BRI_NAME'],
        ];

        foreach ($banks as [$noKey, $nameKey]) {
            $no = (string) env($noKey, '');
            $name = (string) env($nameKey, '');
            if ($no !== '' && $name !== '') {
                return ['no' => $no, 'name' => $name];
            }
        }

        return ['no' => null, 'name' => null];
    }

    private function billingStateAfterTopup(int $balanceAfter): int
    {
        if ($balanceAfter < 0) {
            return 2; // grace
        }
        if ($balanceAfter < (int) env('LOW_TOKEN_DEFAULT', 50)) {
            return 1; // low
        }

        return 0; // active
    }
}