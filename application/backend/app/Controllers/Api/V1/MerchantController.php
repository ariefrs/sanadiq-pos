<?php

declare(strict_types=1);

namespace App\Controllers\Api\V1;

use App\Models\MerchantModel;
use App\Services\CurrentUser;

/**
 * Profil merchant, ringkasan billing (saldo token), dan log mutasi token.
 */
class MerchantController extends ApiController
{
    public function me()
    {
        $merchant = (new MerchantModel())->find((int) CurrentUser::merchantId());

        if (! is_array($merchant)) {
            return $this->fail('Merchant tidak ditemukan.', 404);
        }

        // Kolom `status` (aktif/nonaktif gerai) diganti nama agar tidak
        // menimpa kunci envelope `status` pada respons.
        if (array_key_exists('status', $merchant)) {
            $merchant['merchant_status'] = (int) $merchant['status'];
            unset($merchant['status']);
        }

        return $this->respondRaw($merchant, 'Profil merchant.');
    }

    public function billing()
    {
        $row = db_connect()->table('tbl_merchants')
            ->select('token_balance, token_debt_limit, billing_state')
            ->where('id', (int) CurrentUser::merchantId())
            ->get()->getRowArray();

        if ($row === null) {
            return $this->fail('Merchant tidak ditemukan.', 404);
        }

        $balance = (int) $row['token_balance'];
        $limit   = (int) $row['token_debt_limit'];

        return $this->respondRaw([
            'billing_state'    => (int) $row['billing_state'],
            'token_balance'    => $balance,
            'token_debt_limit' => $limit,
            'debt_remaining'   => $limit + min(0, $balance),
        ], 'Ringkasan billing.');
    }

    public function logs()
    {
        $limit = (int) ($this->request->getGet('limit') ?? 25);
        $limit = max(1, min($limit, 200));

        $rows = db_connect()->table('tbl_logs')
            ->select('id, type, description, amount, balance_before, balance_after, order_count, reference_id, created_at')
            ->where('merchant_id', (int) CurrentUser::merchantId())
            ->orderBy('id', 'DESC')
            ->limit($limit)
            ->get()->getResultArray();

        return $this->respond($rows, 'Riwayat mutasi token.');
    }

    /**
     * Unggah logo merchant (multipart `logo`) → simpan ke /uploads/logo dan
     * perbarui kolom `tbl_merchants.logo`. Path relatif dikembalikan agar
     * mobile membangun URL absolut dari basis API.
     */
    public function logo()
    {
        $file = $this->request->getFile('logo');

        if ($file === null || ! $file->isValid() || $file->getError() === UPLOAD_ERR_NO_FILE) {
            return $this->fail('Berkas logo tidak ditemukan atau tidak valid.', 422);
        }

        $allowed = ['image/jpeg', 'image/png', 'image/webp', 'image/jpg'];
        if (! in_array(strtolower((string) $file->getMimeType()), $allowed, true)) {
            return $this->fail('Format logo harus JPG, PNG, atau WEBP.', 422);
        }

        if ($file->getSize() > 4 * 1024 * 1024) {
            return $this->fail('Ukuran logo maksimal 4 MB.', 422);
        }

        $merchantId = (int) CurrentUser::merchantId();

        // Direktori publik: <docroot>/uploads/logo (FCPATH = public_html/sanadiq).
        $dir = rtrim(FCPATH, '/\\') . DIRECTORY_SEPARATOR . 'uploads' . DIRECTORY_SEPARATOR . 'logo';
        if (! is_dir($dir) && ! mkdir($dir, 0775, true) && ! is_dir($dir)) {
            return $this->fail('Gagal membuat direktori unggahan.', 500);
        }

        $ext   = strtolower($file->getClientExtension() ?: 'jpg');
        $ext   = $ext === 'jpeg' ? 'jpg' : $ext;
        $name  = 'merchant_' . $merchantId . '_' . time() . '.' . $ext;

        try {
            $file->move($dir, $name, true);
        } catch (\Throwable $e) {
            return $this->fail('Gagal menyimpan logo: ' . $e->getMessage(), 500);
        }

        $path = '/uploads/logo/' . $name;

        // Hapus logo lama (bila ada) agar tidak menumpuk.
        $old = (new MerchantModel())->find($merchantId);
        if (is_array($old) && ! empty($old['logo'])) {
            $oldFile = rtrim(FCPATH, '/\\') . str_replace('/', DIRECTORY_SEPARATOR, (string) $old['logo']);
            if (is_file($oldFile)) {
                @unlink($oldFile);
            }
        }

        (new MerchantModel())->update($merchantId, ['logo' => $path]);

        return $this->respondRaw(['logo' => $path], 'Logo merchant diperbarui.');
    }
}
