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

        // is_popular & is_active disimpan TINYINT(0/1); kirim sebagai bool agar
        // klien (Dart `as bool?`) tidak gagal cast dari int.
        $rows = array_map(static function (array $r): array {
            foreach (['is_popular', 'is_active'] as $flag) {
                if (array_key_exists($flag, $r)) {
                    $r[$flag] = (int) $r[$flag] === 1;
                }
            }

            return $r;
        }, $rows);

        cache()->save('topup_packages', $rows, (int) env('CACHE_MASTER_TTL', 21600));

        return $rows;
    }

    /**
     * Daftar metode pembayaran / rekening tujuan aktif dari env (katalog top-up).
     *
     * Bank ditulis `BANK_<KODE>_ACCOUNT` / `BANK_<KODE>_NAME`; e-wallet
     * `WALLET_<KODE>_ACCOUNT` / `WALLET_<KODE>_NAME`. Kosongkan nilainya
     * untuk menonaktifkan metode.
     *
     * @return array<int, array{code:string, account_no:string, account_name:string, kind:string}>
     */
    public function bankAccounts(): array
    {
        $result = [];

        foreach (['BANK', 'WALLET'] as $prefix) {
            foreach (['MANDIRI', 'BCA', 'BRI', 'OVO', 'GOPAY', 'DANA', 'SHOPEEPAY', 'LINKAJA'] as $code) {
                $no   = trim((string) env("{$prefix}_{$code}_ACCOUNT", ''));
                $name = trim((string) env("{$prefix}_{$code}_NAME", ''));

                // Hanya pasangan lengkap (nomor + nama) yang tersedia.
                if ($no === '' || $name === '') {
                    continue;
                }

                $result[] = [
                    'code'         => $code,
                    'account_no'   => $no,
                    'account_name' => $name,
                    'kind'         => $prefix === 'BANK' ? 'bank' : 'ewallet',
                ];
            }
        }

        return $result;
    }

    /**
     * Rekening tujuan untuk sebuah metode pembayaran.
     *
     * Metode tidak dikenal/dinonaktifkan → rekening pertama yang tersedia,
     * atau `null` bila tidak ada satu pun (endpoint tetap menjawab, invoice
     * dibuat tanpa rekening tujuan).
     */
    private function accountForMethod(?string $code): array
    {
        $accounts = $this->bankAccounts();

        foreach ($accounts as $account) {
            if ($code !== null && $code !== '' && strcasecmp($account['code'], $code) === 0) {
                return $account;
            }
        }

        return $accounts[0] ?? ['code' => null, 'account_no' => null, 'account_name' => null, 'kind' => null];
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

        return $this->createInvoiceFromPackage($merchantId, $userId, $package, $paymentMethod);
    }

    /**
     * Buat invoice dari kode paket (kontrak mobile: `package_code`).
     */
    public function createInvoiceByCode(int $merchantId, int $userId, string $code, ?string $paymentMethod = null): array
    {
        $package = $this->db->table('tbl_topup_packages')
            ->where('code', $code)
            ->where('is_active', 1)
            ->get()
            ->getRowArray();

        if ($package === null) {
            throw new \RuntimeException('Paket tidak ditemukan atau nonaktif.');
        }

        return $this->createInvoiceFromPackage($merchantId, $userId, $package, $paymentMethod);
    }

    /**
     * Buat invoice top-up nominal bebas (slider), token dihitung dari
     * `PRICE_PER_TOKEN` bila tidak diberikan eksplisit.
     */
    public function createCustomInvoice(int $merchantId, int $userId, float $amountPaid, int $tokens, ?string $paymentMethod = null): array
    {
        $rate   = (int) env('PRICE_PER_TOKEN', 5);
        $tokens = $tokens > 0 ? $tokens : ($rate > 0 ? (int) floor($amountPaid / $rate) : 0);

        if ($amountPaid <= 0 || $tokens <= 0) {
            throw new \RuntimeException('Nominal top-up tidak valid.');
        }

        return $this->createInvoiceFromPackage($merchantId, $userId, [
            'price'  => $amountPaid,
            'tokens' => $tokens,
        ], $paymentMethod);
    }

    /**
     * Susun & simpan invoice top-up dari sebuah paket (atau nominal custom).
     *
     * @param array<string, mixed> $package (minimal: price, tokens)
     */
    private function createInvoiceFromPackage(int $merchantId, int $userId, array $package, ?string $paymentMethod = null): array
    {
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

        // Rekening tujuan mengikuti metode yang dipilih pengguna (mis. OVO →
        // nomor OVO), bukan selalu rekening bank pertama.
        $account = $this->accountForMethod($paymentMethod);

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
            'bank_account_no'   => $account['account_no'],
            'bank_account_name' => $account['account_name'],
            'expires_at'        => date('Y-m-d H:i:s', time() + 86400),
        ]);

        $invoiceId = (int) $this->db->insertID();

        return $this->findInvoice($invoiceId, $merchantId) ?? [];
    }

    /**
     * Lampirkan bukti transfer (menunggu verifikasi) + kirim notifikasi Telegram.
     *
     * @return array{invoice:?array, telegram_sent:bool}
     */
    public function uploadProof(int $merchantId, int $invoiceId, string $proofImage, ?string $senderName = null): array
    {
        $invoice = $this->findInvoice($invoiceId, $merchantId);
        if ($invoice === null) {
            return ['invoice' => null, 'telegram_sent' => false];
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

        // Kirim notifikasi ke Telegram (bila bot dikonfigurasi) & catat jejak.
        $telegramMessageId = $this->notifyTelegram($merchantId, $invoiceId);
        $telegramSent = $telegramMessageId !== null;

        if ($telegramSent) {
            $this->db->table('tbl_topup_invoices')->where('id', $invoiceId)->update([
                'telegram_sent_at'     => date('Y-m-d H:i:s'),
                'telegram_message_id'  => $telegramMessageId,
            ]);
        }

        return [
            'invoice'       => $this->findInvoice($invoiceId, $merchantId),
            'telegram_sent' => $telegramSent,
        ];
    }

    /**
     * Resolusi id invoice dari `order_id` (string) ATAU id numerik — mobile
     * mengirim `order_id` string pada path, bukan id integer.
     */
    public function resolveInvoiceId(string $orderIdOrId, int $merchantId): ?int
    {
        if ($orderIdOrId === '') {
            return null;
        }

        $numeric = filter_var($orderIdOrId, FILTER_VALIDATE_INT);
        if ($numeric !== false && $numeric > 0) {
            $row = $this->db->table('tbl_topup_invoices')
                ->select('id')
                ->where('id', (int) $numeric)
                ->where('merchant_id', $merchantId)
                ->get()->getRowArray();
            if ($row !== null) {
                return (int) $row['id'];
            }
        }

        $row = $this->db->table('tbl_topup_invoices')
            ->select('id')
            ->where('order_id', $orderIdOrId)
            ->where('merchant_id', $merchantId)
            ->get()->getRowArray();

        return $row !== null ? (int) $row['id'] : null;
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

    /**
     * Kirim notifikasi Telegram "bukti top-up baru" ke admin. Mengembalikan
     * `message_id` bila terkirim, atau `null` bila bot belum dikonfigurasi /
     * gagal — alur unggah bukti TIDAK digagalkan oleh kegagalan notifikasi.
     */
    private function notifyTelegram(int $merchantId, int $invoiceId): ?int
    {
        $token  = trim((string) env('TELEGRAM_BOT_TOKEN', ''));
        // Nama key sesuai .env: TELEGRAM_ADMIN_CHAT_ID (fallback nama lama).
        $chatId = trim((string) (env('TELEGRAM_ADMIN_CHAT_ID') ?? env('TELEGRAM_CHAT_ID', '')));

        if ($token === '' || $chatId === '') {
            return null; // belum dikonfigurasi — bukan error fatal.
        }

        $invoice = $this->findInvoice($invoiceId, $merchantId);
        $merchant = (new MerchantModel())->find($merchantId);
        $merchantName = is_array($merchant) ? trim((string) ($merchant['name'] ?? '')) : '-';

        $text = "🔔 Bukti top-up baru\n\n"
            . 'Order: ' . ($invoice['order_id'] ?? '-') . "\n"
            . 'Merchant: ' . $merchantName . "\n"
            . 'Pengirim: ' . (trim((string) ($invoice['sender_name'] ?? '')) !== '' ? (string) $invoice['sender_name'] : '-') . "\n"
            . 'Nominal: Rp ' . number_format((float) ($invoice['transfer_total'] ?? 0), 0, ',', '.') . "\n"
            . 'Token: ' . (int) ($invoice['tokens_rewarded'] ?? 0) . "\n"
            . 'Metode: ' . $this->methodLabel($invoice) . "\n\n"
            . 'Segera verifikasi di panel admin.';

        $url = 'https://api.telegram.org/bot' . $token . '/sendMessage';
        $ch  = curl_init($url);
        if ($ch === false) {
            return null;
        }

        curl_setopt_array($ch, [
            CURLOPT_POST           => true,
            CURLOPT_POSTFIELDS     => http_build_query([
                'chat_id'              => $chatId,
                'text'                 => $text,
                'disable_web_page_preview' => true,
            ]),
            CURLOPT_RETURNTRANSFER => true,
            CURLOPT_TIMEOUT        => 10,
            CURLOPT_CONNECTTIMEOUT => 5,
        ]);

        $resp    = curl_exec($ch);
        $curlErr = curl_error($ch);
        curl_close($ch);

        if ($resp === false) {
            log_message('error', 'Telegram send failed: ' . $curlErr);

            return null;
        }

        $data = json_decode((string) $resp, true);
        if (! is_array($data) || empty($data['ok'])) {
            log_message('error', 'Telegram API error: ' . substr((string) $resp, 0, 500));

            return null;
        }

        return (int) ($data['result']['message_id'] ?? 0);
    }

    public function findInvoice(int $invoiceId, int $merchantId): ?array
    {
        $row = $this->db->table('tbl_topup_invoices')
            ->where('id', $invoiceId)
            ->where('merchant_id', $merchantId)
            ->get()
            ->getRowArray();

        return is_array($row) ? $this->castNumeric($row, ['amount_paid', 'transfer_total']) : null;
    }

    /**
     * Label metode pembayaran untuk notifikasi: kode + nomor tujuan
     * (mis. `OVO 08975339171`), agar admin tahu bukti harus dicocokkan ke mana.
     *
     * @param array<string, mixed> $invoice
     */
    private function methodLabel(array $invoice): string
    {
        $code   = trim((string) ($invoice['payment_method'] ?? ''));
        $number = trim((string) ($invoice['bank_account_no'] ?? ''));

        if ($code === '') {
            return $number !== '' ? $number : '-';
        }

        return $number !== '' ? "{$code} {$number}" : $code;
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