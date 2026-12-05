<?php

declare(strict_types=1);

namespace App\Controllers\Api\V1;

use App\Services\CurrentUser;
use App\Services\SettingsService;

/**
 * Fitur modular (feature gating tanpa pemotongan token di muka).
 */
class SettingsController extends ApiController
{
    private SettingsService $service;

    public function __construct()
    {
        $this->service = new SettingsService();
    }

    public function index()
    {
        return $this->respond(
            $this->service->listFeatures((int) CurrentUser::merchantId()),
            'Daftar fitur & status aktivasi.'
        );
    }

    /**
     * Katalog fitur untuk mobile: field `is_enabled` (0/1) & `fee_per_order`.
     */
    public function catalog()
    {
        return $this->respond(
            $this->service->catalog((int) CurrentUser::merchantId()),
            'Katalog fitur.'
        );
    }

    /**
     * Aktifkan fitur berdasarkan `feature_key` (string) atau id numerik.
     */
    public function activateKey($key = null)
    {
        $settingId = $this->service->settingIdByKey((string) $key);

        if ($settingId === null) {
            return $this->fail('Fitur tidak ditemukan.', 404);
        }

        $ok = $this->service->activate((int) CurrentUser::merchantId(), (int) CurrentUser::id(), $settingId);

        return $ok ? $this->respond(null, 'Fitur diaktifkan.') : $this->fail('Gagal mengaktifkan fitur.', 500);
    }

    /**
     * Nonaktifkan fitur berdasarkan `feature_key` (string) atau id numerik.
     */
    public function deactivateKey($key = null)
    {
        $settingId = $this->service->settingIdByKey((string) $key);

        if ($settingId === null) {
            return $this->fail('Fitur tidak ditemukan.', 404);
        }

        $ok = $this->service->deactivate((int) CurrentUser::merchantId(), $settingId);

        return $ok ? $this->respond(null, 'Fitur dinonaktifkan.') : $this->fail('Gagal menonaktifkan fitur.', 500);
    }

    public function activate(int $id)
    {
        $ok = $this->service->activate((int) CurrentUser::merchantId(), (int) CurrentUser::id(), $id);

        return $ok ? $this->respond(null, 'Fitur diaktifkan.') : $this->fail('Gagal mengaktifkan fitur.', 500);
    }

    public function deactivate(int $id)
    {
        $ok = $this->service->deactivate((int) CurrentUser::merchantId(), $id);

        return $ok ? $this->respond(null, 'Fitur dinonaktifkan.') : $this->fail('Gagal menonaktifkan fitur.', 500);
    }
}