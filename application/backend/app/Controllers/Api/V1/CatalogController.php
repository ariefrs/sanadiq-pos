<?php

declare(strict_types=1);

namespace App\Controllers\Api\V1;

use App\Services\CatalogService;
use App\Services\CurrentUser;
use App\Services\SettingsService;

/**
 * Katalog: kategori, produk, inventori (tenant-scoped).
 */
class CatalogController extends ApiController
{
    private CatalogService $service;

    public function __construct()
    {
        $this->service = new CatalogService();
    }

    // -----------------------------------------------------------------
    // Kategori
    // -----------------------------------------------------------------

    public function categories()
    {
        $type = $this->request->getGet('type');
        $merchantId = CurrentUser::merchantId();
        if ($merchantId === null) {
            return $this->fail('Merchant tidak teridentifikasi.', 403);
        }

        return $this->respond($this->service->listCategories($merchantId, $type), 'Daftar kategori.');
    }

    public function createCategory()
    {
        $merchantId = CurrentUser::merchantId();
        if ($merchantId === null) {
            return $this->fail('Merchant tidak teridentifikasi.', 403);
        }

        if (! $this->validate([
            'category_name' => 'required|max_length[100]',
            'category_type' => 'permit_empty|in_list[product,inventory]',
        ])) {
            return $this->fail(implode(' ', $this->validator->getErrors()), 422);
        }

        $input = $this->jsonBody();

        return $this->respond(
            $this->service->createCategory($merchantId, (string) $input['category_name'], (string) ($input['category_type'] ?? 'product')),
            'Kategori dibuat.',
            201
        );
    }

    public function updateCategory(int $id)
    {
        $merchantId = CurrentUser::merchantId();

        if (! $this->validate(['category_name' => 'required|max_length[100]'])) {
            return $this->fail(implode(' ', $this->validator->getErrors()), 422);
        }

        $input = $this->jsonBody();
        $ok = $this->service->updateCategory($merchantId, $id, (string) $input['category_name']);

        return $ok ? $this->respond(null, 'Kategori diperbarui.') : $this->fail('Kategori tidak ditemukan.', 404);
    }

    public function deleteCategory(int $id)
    {
        $ok = $this->service->deleteCategory((int) CurrentUser::merchantId(), $id);

        return $ok ? $this->respond(null, 'Kategori dihapus.') : $this->fail('Kategori tidak ditemukan.', 404);
    }

    // -----------------------------------------------------------------
    // Produk
    // -----------------------------------------------------------------

    public function products()
    {
        $categoryId = $this->request->getGet('category_id');

        return $this->respond(
            $this->service->listProducts((int) CurrentUser::merchantId(), $categoryId !== null ? (int) $categoryId : null),
            'Daftar produk.'
        );
    }

    public function product(int $id)
    {
        $product = $this->service->getProduct((int) CurrentUser::merchantId(), $id);

        return $product === null
            ? $this->fail('Produk tidak ditemukan.', 404)
            : $this->respond($product, 'Detail produk.');
    }

    public function createProduct()
    {
        $merchantId = (int) CurrentUser::merchantId();

        if (! $this->validate([
            'nama_product'  => 'required|max_length[255]',
            'satuan'        => 'required|max_length[50]',
            'harga'         => 'required|numeric|greater_than_equal_to[0]',
            'category_id'   => 'permit_empty|integer',
            'stok_saat_ini' => 'permit_empty|numeric',
            'min_stok'      => 'permit_empty|numeric',
            'varian'        => 'permit_empty|max_length[255]',
            'is_active'     => 'permit_empty|in_list[0,1]',
        ])) {
            return $this->fail(implode(' ', $this->validator->getErrors()), 422);
        }

        return $this->respond(
            $this->service->createProduct($merchantId, (int) CurrentUser::id(), $this->jsonBody()),
            'Produk dibuat.',
            201
        );
    }

    public function updateProduct(int $id)
    {
        if (! $this->validate([
            'nama_product'  => 'permit_empty|max_length[255]',
            'satuan'        => 'permit_empty|max_length[50]',
            'harga'         => 'permit_empty|numeric|greater_than_equal_to[0]',
            'stok_saat_ini' => 'permit_empty|numeric',
            'min_stok'      => 'permit_empty|numeric',
            'varian'        => 'permit_empty|max_length[255]',
            'is_active'     => 'permit_empty|in_list[0,1]',
        ])) {
            return $this->fail(implode(' ', $this->validator->getErrors()), 422);
        }

        $updated = $this->service->updateProduct((int) CurrentUser::merchantId(), (int) CurrentUser::id(), $id, $this->jsonBody());

        return $updated === null
            ? $this->fail('Produk tidak ditemukan.', 404)
            : $this->respond($updated, 'Produk diperbarui.');
    }

    public function deleteProduct(int $id)
    {
        $ok = $this->service->deleteProduct((int) CurrentUser::merchantId(), $id);

        return $ok ? $this->respond(null, 'Produk dihapus.') : $this->fail('Produk tidak ditemukan.', 404);
    }

    /**
     * Unggah foto produk (multipart `foto`) → simpan ke /uploads/products dan
     * perbarui kolom `tbl_products.foto`. Path relatif dikembalikan agar mobile
     * membangun URL absolut. Foto lama dihapus agar tidak menumpuk.
     */
    public function uploadPhoto(int $id)
    {
        $merchantId = (int) CurrentUser::merchantId();
        $product = $this->service->getProduct($merchantId, $id);

        if ($product === null) {
            return $this->fail('Produk tidak ditemukan.', 404);
        }

        $file = $this->request->getFile('foto');

        if ($file === null || ! $file->isValid() || $file->getError() === UPLOAD_ERR_NO_FILE) {
            return $this->fail('Berkas foto tidak ditemukan atau tidak valid.', 422);
        }

        $allowed = ['image/jpeg', 'image/png', 'image/webp', 'image/jpg'];
        if (! in_array(strtolower((string) $file->getMimeType()), $allowed, true)) {
            return $this->fail('Format foto harus JPG, PNG, atau WEBP.', 422);
        }

        if ($file->getSize() > 4 * 1024 * 1024) {
            return $this->fail('Ukuran foto maksimal 4 MB.', 422);
        }

        // Direktori publik: <docroot>/uploads/products (FCPATH = public_html/sanadiq).
        $dir = rtrim(FCPATH, '/\\') . DIRECTORY_SEPARATOR . 'uploads' . DIRECTORY_SEPARATOR . 'products';
        if (! is_dir($dir) && ! mkdir($dir, 0775, true) && ! is_dir($dir)) {
            return $this->fail('Gagal membuat direktori unggahan.', 500);
        }

        $ext  = strtolower($file->getClientExtension() ?: 'jpg');
        $ext  = $ext === 'jpeg' ? 'jpg' : $ext;
        $name = 'product_' . $merchantId . '_' . $id . '_' . time() . '.' . $ext;

        try {
            $file->move($dir, $name, true);
        } catch (\Throwable $e) {
            return $this->fail('Gagal menyimpan foto: ' . $e->getMessage(), 500);
        }

        $path = '/uploads/products/' . $name;

        // Hapus foto lama (bila ada) agar tidak menumpuk.
        $old = $product['foto'] ?? null;
        if (! empty($old)) {
            $oldFile = rtrim(FCPATH, '/\\') . str_replace('/', DIRECTORY_SEPARATOR, (string) $old);
            if (is_file($oldFile)) {
                @unlink($oldFile);
            }
        }

        $this->service->updateProduct($merchantId, (int) CurrentUser::id(), $id, ['foto' => $path]);

        return $this->respondRaw(['foto' => $path], 'Foto produk diperbarui.');
    }

    /**
     * Tambah stok produk (mutasi IN: pembelian/opname). Hanya saat fitur
     * Manajemen Stok (INVENTORY_MGMT) aktif — stok tak boleh diedit langsung.
     *
     * POST /products/{id}/stock-in  {qty, source: purchase|opname, outlet_id?}
     */
    public function stockIn(int $id)
    {
        $merchantId = (int) CurrentUser::merchantId();

        if (! (new SettingsService())->isFeatureActive($merchantId, 'INVENTORY_MGMT')) {
            return $this->fail('Fitur Manajemen Stok belum diaktifkan.', 403);
        }

        if (! $this->validate([
            'qty'       => 'required|numeric|greater_than[0]',
            'source'    => 'required|in_list[purchase,opname]',
            'outlet_id' => 'permit_empty|integer',
        ])) {
            return $this->fail(implode(' ', $this->validator->getErrors()), 422);
        }

        $input    = $this->jsonBody();
        $qty      = (float) $input['qty'];
        $source   = $input['source'] === 'opname' ? 3 : 2;
        $outletId = isset($input['outlet_id']) && $input['outlet_id'] !== null
            ? (int) $input['outlet_id']
            : null;

        try {
            $updated = $this->service->stockIn($merchantId, $id, $qty, $source, $outletId);
        } catch (\RuntimeException $e) {
            return $this->fail($e->getMessage(), 422);
        }

        return $updated === null
            ? $this->fail('Produk tidak ditemukan.', 404)
            : $this->respond($updated, 'Stok bertambah.');
    }

    // -----------------------------------------------------------------
    // Resep / BOM
    // -----------------------------------------------------------------

    public function productRecipes(int $id)
    {
        return $this->respond(
            $this->service->listRecipes((int) CurrentUser::merchantId(), $id),
            'Daftar resep produk.'
        );
    }

    public function setProductRecipe(int $id)
    {
        $input = $this->jsonBody();
        $items = $input['items'] ?? null;

        if (! is_array($items)) {
            return $this->fail('Field "items" wajib berupa array.', 422);
        }

        $normalized = [];
        foreach ($items as $item) {
            if (! is_array($item) || ! isset($item['inventory_id']) || ! isset($item['qty_usage'])) {
                return $this->fail('Setiap item resep wajib punya inventory_id dan qty_usage.', 422);
            }
            $normalized[] = $item;
        }

        $this->service->setRecipe((int) CurrentUser::merchantId(), $id, $normalized);

        return $this->respond(null, 'Resep produk diperbarui.');
    }

    // -----------------------------------------------------------------
    // Inventori
    // -----------------------------------------------------------------

    public function inventories()
    {
        $categoryId = $this->request->getGet('category_id');

        return $this->respond(
            $this->service->listInventories((int) CurrentUser::merchantId(), $categoryId !== null ? (int) $categoryId : null),
            'Daftar inventori.'
        );
    }

    public function createInventory()
    {
        $merchantId = (int) CurrentUser::merchantId();

        if (! $this->validate([
            'nama_item'     => 'required|max_length[255]',
            'satuan'        => 'required|max_length[50]',
            'category_id'   => 'permit_empty|integer',
            'stok_saat_ini' => 'permit_empty|numeric',
            'min_stok'      => 'permit_empty|numeric',
        ])) {
            return $this->fail(implode(' ', $this->validator->getErrors()), 422);
        }

        return $this->respond(
            $this->service->createInventory($merchantId, (int) CurrentUser::id(), $this->jsonBody()),
            'Inventori dibuat.',
            201
        );
    }
}