<?php

declare(strict_types=1);

namespace App\Controllers\Api\V1;

use App\Services\AdminService;
use App\Services\CurrentUser;
use CodeIgniter\HTTP\ResponseInterface;

/**
 * Endpoint panel admin Super Admin (role_id = 1).
 *
 * Seluruh metode menolak role selain Super Admin (403).
 */
class AdminController extends ApiController
{
    private AdminService $service;

    public function __construct()
    {
        $this->service = new AdminService();
    }

    /**
     * Cek role Super Admin. Mengembalikan respons 403 bila bukan admin.
     */
    private function denyUnlessAdmin(): ?ResponseInterface
    {
        if (CurrentUser::roleId() !== 1) {
            return $this->fail('Hanya Super Admin yang dapat mengakses endpoint ini.', 403);
        }

        return null;
    }

    // ---------------------------------------------------------------------
    // Dashboard
    // ---------------------------------------------------------------------

    public function dashboard()
    {
        $denied = $this->denyUnlessAdmin();
        if ($denied !== null) {
            return $denied;
        }

        return $this->respond($this->service->dashboard(), 'Ringkasan dashboard admin.');
    }

    // ---------------------------------------------------------------------
    // Merchant & token
    // ---------------------------------------------------------------------

    public function merchants()
    {
        $denied = $this->denyUnlessAdmin();
        if ($denied !== null) {
            return $denied;
        }

        $status = $this->request->getGet('status');
        $status = is_string($status) && $status !== '' ? $status : null;

        return $this->respond($this->service->listMerchants($status), 'Daftar merchant.');
    }

    public function adjustTokens(int $id)
    {
        $denied = $this->denyUnlessAdmin();
        if ($denied !== null) {
            return $denied;
        }

        $input = $this->jsonBody();
        $amount = (int) ($input['amount'] ?? 0);
        $note = trim((string) ($input['note'] ?? ''));
        $reference = isset($input['reference']) ? (string) $input['reference'] : null;

        if ($amount === 0) {
            return $this->fail('Jumlah token tidak boleh nol.', 422);
        }
        if ($note === '' || mb_strlen($note) > 200) {
            return $this->fail('Catatan (note) wajib diisi, maksimal 200 karakter.', 422);
        }

        try {
            $result = $this->service->adjustTokens($id, $amount, $note, $reference, (int) CurrentUser::id());
        } catch (\RuntimeException $e) {
            return $this->fail($e->getMessage(), 422);
        }

        return $this->respond($result, 'Saldo token disesuaikan.');
    }

    public function merchantLogs(int $id)
    {
        $denied = $this->denyUnlessAdmin();
        if ($denied !== null) {
            return $denied;
        }

        return $this->respond($this->service->merchantLogs($id), 'Ledger mutasi token.');
    }

    // ---------------------------------------------------------------------
    // Paket top-up (CRUD)
    // ---------------------------------------------------------------------

    public function packages()
    {
        $denied = $this->denyUnlessAdmin();
        if ($denied !== null) {
            return $denied;
        }

        return $this->respond($this->service->listPackages(), 'Daftar paket top-up.');
    }

    public function createPackage()
    {
        $denied = $this->denyUnlessAdmin();
        if ($denied !== null) {
            return $denied;
        }

        $data = $this->packagePayload();
        if ($data === null) {
            return $this->fail('Field paket tidak valid (code, name, price_before wajib; discount_pct 0–100).', 422);
        }

        try {
            $package = $this->service->createPackage($data);
        } catch (\Throwable $e) {
            return $this->fail('Gagal membuat paket: ' . $e->getMessage(), 422);
        }

        return $this->respond($package, 'Paket dibuat.', 201);
    }

    public function updatePackage(int $id)
    {
        $denied = $this->denyUnlessAdmin();
        if ($denied !== null) {
            return $denied;
        }

        $data = $this->packagePayload();
        if ($data === null) {
            return $this->fail('Field paket tidak valid.', 422);
        }

        $package = $this->service->updatePackage($id, $data);

        return $package === null
            ? $this->fail('Paket tidak ditemukan.', 404)
            : $this->respond($package, 'Paket diperbarui.');
    }

    public function deletePackage(int $id)
    {
        $denied = $this->denyUnlessAdmin();
        if ($denied !== null) {
            return $denied;
        }

        $this->service->deletePackage($id);

        return $this->respond(null, 'Paket dinonaktifkan.');
    }

    // ---------------------------------------------------------------------
    // Invoice top-up
    // ---------------------------------------------------------------------

    public function invoices()
    {
        $denied = $this->denyUnlessAdmin();
        if ($denied !== null) {
            return $denied;
        }

        $status = $this->request->getGet('status');
        $status = is_string($status) && $status !== '' ? $status : null;

        return $this->respond($this->service->listInvoices($status), 'Daftar invoice top-up.');
    }

    // ---------------------------------------------------------------------
    // Log sinkronisasi
    // ---------------------------------------------------------------------

    public function syncLogs()
    {
        $denied = $this->denyUnlessAdmin();
        if ($denied !== null) {
            return $denied;
        }

        $status = $this->request->getGet('status');
        $status = is_string($status) && $status !== '' ? $status : null;

        return $this->respond($this->service->listSyncLogs($status), 'Log sinkronisasi.');
    }

    // ---------------------------------------------------------------------
    // Notifikasi
    // ---------------------------------------------------------------------

    public function notifications()
    {
        $denied = $this->denyUnlessAdmin();
        if ($denied !== null) {
            return $denied;
        }

        $type = $this->request->getGet('type');
        $type = is_string($type) && $type !== '' ? $type : null;

        return $this->respond($this->service->listNotifications($type), 'Daftar notifikasi.');
    }

    public function broadcast()
    {
        $denied = $this->denyUnlessAdmin();
        if ($denied !== null) {
            return $denied;
        }

        $input = $this->jsonBody();
        $title = trim((string) ($input['title'] ?? ''));
        $message = trim((string) ($input['message'] ?? ''));

        if ($title === '' || mb_strlen($title) > 200) {
            return $this->fail('Judul wajib diisi, maksimal 200 karakter.', 422);
        }
        if ($message === '' || mb_strlen($message) > 5000) {
            return $this->fail('Pesan wajib diisi, maksimal 5000 karakter.', 422);
        }

        $recipients = $this->service->broadcast($title, $message, (int) CurrentUser::id());

        return $this->respond(['recipients' => $recipients], 'Broadcast terkirim.', 201);
    }

    // ---------------------------------------------------------------------
    // Helper
    // ---------------------------------------------------------------------

    /**
     * Bangun payload paket top-up dari request.
     *
     * Token (tokens) dan harga jual (price) TIDAK dikirim klien; keduanya
     * dihitung server dari price_before, discount_pct, dan env PRICE_PER_TOKEN.
     *
     * @return array<string, mixed>|null null bila field wajib tidak lengkap/invalid
     */
    private function packagePayload(): ?array
    {
        $input = $this->jsonBody();

        $code = trim((string) ($input['code'] ?? ''));
        $name = trim((string) ($input['name'] ?? ''));
        $rawPrice = $input['price_before'] ?? '';
        $priceBefore = is_numeric($rawPrice) ? (float) $rawPrice : 0.0;
        $discountPct = (int) ($input['discount_pct'] ?? 0);

        if ($code === '' || $name === '' || $priceBefore <= 0) {
            return null;
        }
        if ($discountPct < 0 || $discountPct > 100) {
            return null;
        }

        return [
            'code'         => $code,
            'name'         => $name,
            'price_before' => number_format($priceBefore, 2, '.', ''),
            'discount_pct' => $discountPct,
            'is_active'    => isset($input['is_active']) ? (int) (bool) $input['is_active'] : 1,
            'is_popular'   => isset($input['is_popular']) ? (int) (bool) $input['is_popular'] : 0,
            'sort_order'   => (int) ($input['sort_order'] ?? 0),
            'badge'        => isset($input['badge']) ? (string) $input['badge'] : null,
        ];
    }
}