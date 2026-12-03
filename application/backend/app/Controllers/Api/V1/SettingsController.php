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