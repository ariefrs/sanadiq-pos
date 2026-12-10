<?php

declare(strict_types=1);

namespace App\Controllers\Api\V1;

use App\Services\CurrentUser;
use App\Services\SettingsService;
use App\Services\UserManagementService;

/**
 * Manajemen Pengguna (khusus Owner merchant, role_id=2).
 *
 * Menambah/menonaktifkan akun kasir. Owner-only; merchant diambil dari JWT
 * (isolasi tenant). Penambahan kasir mensyaratkan fitur USER_MANAGEMENT aktif.
 */
class UserController extends ApiController
{
    private UserManagementService $service;

    public function __construct()
    {
        $this->service = new UserManagementService();
    }

    public function index()
    {
        if (($deny = $this->denyUnlessOwner()) !== null) {
            return $deny;
        }

        return $this->respond(
            $this->service->listCashiers((int) CurrentUser::merchantId()),
            'Daftar kasir.'
        );
    }

    public function store()
    {
        if (($deny = $this->denyUnlessOwner()) !== null) {
            return $deny;
        }

        $merchantId = (int) CurrentUser::merchantId();

        if (! (new SettingsService())->isFeatureActive($merchantId, 'USER_MANAGEMENT')) {
            return $this->fail('Fitur Manajemen Pengguna belum diaktifkan.', 403);
        }

        if (! $this->validate([
            'name'     => 'required|max_length[255]',
            'email'    => 'required|valid_email|max_length[100]',
            'password' => 'required|min_length[8]',
        ])) {
            return $this->fail(implode(' ', $this->validator->getErrors()), 422);
        }

        $input = $this->jsonBody();
        $outletIds = $input['outlet_ids'] ?? null;
        if (is_array($outletIds)) {
            $outletIds = array_values(array_filter(array_map('intval', $outletIds), static fn ($v) => $v > 0));
        } else {
            $outletIds = null;
        }

        try {
            $created = $this->service->createCashier($merchantId, [
                'name'       => (string) ($input['name'] ?? ''),
                'email'      => (string) ($input['email'] ?? ''),
                'password'   => (string) ($input['password'] ?? ''),
                'outlet_ids' => $outletIds,
            ]);
        } catch (\InvalidArgumentException $e) {
            return $this->fail($e->getMessage(), 422);
        } catch (\RuntimeException $e) {
            return $this->fail($e->getMessage(), 409);
        }

        return $this->respond($created, 'Kasir ditambahkan.', 201);
    }

    public function deactivate($id = null)
    {
        if (($deny = $this->denyUnlessOwner()) !== null) {
            return $deny;
        }

        $ok = $this->service->deactivateCashier((int) CurrentUser::merchantId(), (int) $id);

        return $ok
            ? $this->respond(null, 'Kasir dinonaktifkan.')
            : $this->fail('Kasir tidak ditemukan.', 404);
    }

    /**
     * Tolak bila bukan Owner merchant. Super Admin (merchant_id NULL) juga
     * ditolak karena tidak mengelola kasir merchant.
     */
    private function denyUnlessOwner()
    {
        if ((int) (CurrentUser::roleId() ?? 0) !== 2 || CurrentUser::merchantId() === null) {
            return $this->fail('Akses hanya untuk Owner merchant.', 403);
        }

        return null;
    }
}