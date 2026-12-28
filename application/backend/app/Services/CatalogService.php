<?php

declare(strict_types=1);

namespace App\Services;

use App\Models\CategoryModel;
use App\Models\InventoryModel;
use App\Models\MerchantModel;
use App\Models\ProductModel;
use CodeIgniter\Database\BaseConnection;

/**
 * Logika bisnis katalog: kategori, produk, dan inventori.
 *
 * Seluruh operasi mengunci data pada `merchant_id` (tenant isolation) dan
 * memakai soft-delete (`deleted_at`). SKU digenerate mengikuti pola
 * `{MC}-PRD|INV-{CAT_3}-{SEQ_4}`.
 */
class CatalogService
{
    private BaseConnection $db;
    private SkuGenerator $sku;
    private $categoryModel;
    private $productModel;
    private $inventoryModel;

    public function __construct()
    {
        $this->db = db_connect();
        $this->sku = new SkuGenerator();
        $this->categoryModel = new CategoryModel();
        $this->productModel = new ProductModel();
        $this->inventoryModel = new InventoryModel();
    }

    // ---------------------------------------------------------------------
    // Kategori
    // ---------------------------------------------------------------------

    public function listCategories(int $merchantId, ?string $type = null): array
    {
        $builder = $this->categoryModel->where('merchant_id', $merchantId)->where('deleted_at', null);

        if ($type !== null && $type !== '') {
            $builder->where('category_type', $type);
        }

        return $builder->orderBy('category_name', 'ASC')->findAll();
    }

    public function createCategory(int $merchantId, string $name, string $type = 'product'): array
    {
        $name = trim($name);
        $type = $type === 'inventory' ? 'inventory' : 'product';

        return [
            'id' => $this->categoryModel->insert([
                'merchant_id'   => $merchantId,
                'category_name' => $name,
                'category_type' => $type,
                'slug'          => $this->slugify($name),
            ]),
        ];
    }

    public function updateCategory(int $merchantId, int $categoryId, string $name): bool
    {
        return $this->categoryModel
            ->where('id', $categoryId)
            ->where('merchant_id', $merchantId)
            ->set([
                'category_name' => trim($name),
                'slug'          => $this->slugify($name),
            ])
            ->update();
    }

    public function deleteCategory(int $merchantId, int $categoryId): bool
    {
        return $this->categoryModel
            ->where('id', $categoryId)
            ->where('merchant_id', $merchantId)
            ->set(['deleted_at' => date('Y-m-d H:i:s')])
            ->update();
    }

    // ---------------------------------------------------------------------
    // Produk
    // ---------------------------------------------------------------------

    public function listProducts(int $merchantId, ?int $categoryId = null): array
    {
        $builder = $this->productModel->where('merchant_id', $merchantId)->where('deleted_at', null);

        if ($categoryId !== null) {
            $builder->where('category_id', $categoryId);
        }

        $rows = $builder->orderBy('nama_product', 'ASC')->findAll();

        return array_map(fn ($r) => $this->castNumeric($r, ['harga', 'stok_saat_ini', 'min_stok']), $rows);
    }

    public function getProduct(int $merchantId, int $productId): ?array
    {
        $row = $this->productModel
            ->where('id', $productId)
            ->where('merchant_id', $merchantId)
            ->where('deleted_at', null)
            ->first();

        return is_array($row) ? $this->castNumeric($row, ['harga', 'stok_saat_ini', 'min_stok']) : null;
    }

    public function createProduct(int $merchantId, int $userId, array $data): array
    {
        $merchantCode = $this->merchantCode($merchantId);
        $categoryShort = $this->categoryShort($merchantId, $data['category_id'] ?? null, 'product');
        $sku = $this->sku->generate($merchantCode, 'PRD', $categoryShort, $this->nextSequence('tbl_products', $merchantId));

        $productId = $this->productModel->insert([
            'merchant_id'   => $merchantId,
            'category_id'   => $data['category_id'] ?? null,
            'sku'           => $sku,
            'nama_product'  => trim($data['nama_product']),
            'satuan'        => trim($data['satuan']),
            'slug'          => $this->slugify($data['nama_product']),
            'hash'          => bin2hex(random_bytes(16)),
            'stok_saat_ini' => (float) ($data['stok_saat_ini'] ?? 0),
            'min_stok'      => (float) ($data['min_stok'] ?? 0),
            'harga'         => (float) ($data['harga'] ?? 0),
            'foto'          => isset($data['foto']) && trim((string) $data['foto']) !== '' ? trim((string) $data['foto']) : null,
            'varian'        => isset($data['varian']) ? trim($data['varian']) : null,
            'is_active'     => (int) ($data['is_active'] ?? 1),
            'created_by'    => $userId,
        ]);

        return $this->getProduct($merchantId, (int) $productId) ?? [];
    }

    public function updateProduct(int $merchantId, int $userId, int $productId, array $data): ?array
    {
        $existing = $this->getProduct($merchantId, $productId);
        if ($existing === null) {
            return null;
        }

        $fields = [];
        foreach (['nama_product', 'satuan', 'foto', 'harga', 'varian'] as $k) {
            if (array_key_exists($k, $data)) {
                $fields[$k] = $data[$k] === null ? null : trim((string) $data[$k]);
            }
        }
        foreach (['category_id', 'is_active'] as $k) {
            if (array_key_exists($k, $data)) {
                $fields[$k] = $data[$k] === null ? null : (int) $data[$k];
            }
        }
        foreach (['stok_saat_ini', 'min_stok'] as $k) {
            if (array_key_exists($k, $data)) {
                $fields[$k] = (float) $data[$k];
            }
        }

        // Bila fitur Manajemen Stok (INVENTORY_MGMT) aktif, stok tidak boleh
        // diubah lewat edit produk — stok hanya boleh bergerak lewat mutasi
        // (penjualan/pembelian/opname). Jadi field ini diabaikan.
        if (array_key_exists('stok_saat_ini', $fields)
            && (new SettingsService())->isFeatureActive($merchantId, 'INVENTORY_MGMT')) {
            unset($fields['stok_saat_ini']);
        }

        if (isset($fields['nama_product'])) {
            $fields['slug'] = $this->slugify((string) $fields['nama_product']);
        }
        $fields['updated_by'] = $userId;

        $this->productModel
            ->where('id', $productId)
            ->where('merchant_id', $merchantId)
            ->set($fields)
            ->update();

        return $this->getProduct($merchantId, $productId);
    }

    public function deleteProduct(int $merchantId, int $productId): bool
    {
        return $this->productModel
            ->where('id', $productId)
            ->where('merchant_id', $merchantId)
            ->set(['deleted_at' => date('Y-m-d H:i:s')])
            ->update();
    }

    /**
     * Tambah stok produk (mutasi IN) — dipakai saat INVENTORY_MGMT aktif.
     * Menulis baris tbl_stock_mutations (type=0 IN, source=2 purchase /
     * source=3 opname) dan menaikkan tbl_products.stok_saat_ini secara atomik.
     *
     * @return array<string,mixed>|null produk terbaru, atau null bila tak ditemukan
     */
    public function stockIn(int $merchantId, int $productId, float $qty, int $source, ?int $outletId): ?array
    {
        if ($this->getProduct($merchantId, $productId) === null) {
            return null;
        }

        $resolvedOutlet = $this->resolveStockOutlet($merchantId, $outletId);
        if ($resolvedOutlet === null) {
            throw new \RuntimeException('Merchant belum memiliki outlet aktif.');
        }

        $this->db->transBegin();

        try {
            $current = (float) ($this->db->table('tbl_products')
                ->select('stok_saat_ini')
                ->where('id', $productId)
                ->where('merchant_id', $merchantId)
                ->get()
                ->getRowArray()['stok_saat_ini'] ?? 0);

            $newStock = $current + $qty;

            $this->db->table('tbl_stock_mutations')->insert([
                'merchant_id'   => $merchantId,
                'outlet_id'     => $resolvedOutlet,
                'product_id'    => $productId,
                'inventory_id'  => null,
                'type'          => 0,
                'source'        => $source,
                'reference_id'  => 0,
                'qty'           => $qty,
                'balance_after' => $newStock,
            ]);

            $this->db->table('tbl_products')
                ->where('id', $productId)
                ->where('merchant_id', $merchantId)
                ->update(['stok_saat_ini' => $newStock]);

            $this->db->transCommit();
        } catch (\Throwable $e) {
            $this->db->transRollback();
            throw $e;
        }

        return $this->getProduct($merchantId, $productId);
    }

    /**
     * Resolusi outlet untuk mutasi stok: id eksplisit valid milik merchant,
     * atau fallback ke outlet aktif pertama.
     */
    private function resolveStockOutlet(int $merchantId, ?int $outletId): ?int
    {
        if ($outletId !== null && $outletId > 0) {
            $row = $this->db->table('tbl_outlets')
                ->select('id')
                ->where('id', $outletId)
                ->where('merchant_id', $merchantId)
                ->where('is_active', 1)
                ->get()->getRowArray();

            if ($row !== null) {
                return (int) $row['id'];
            }
        }

        $fallback = $this->db->table('tbl_outlets')
            ->select('id')
            ->where('merchant_id', $merchantId)
            ->where('is_active', 1)
            ->orderBy('id', 'ASC')
            ->get(1)
            ->getRowArray();

        return $fallback !== null ? (int) $fallback['id'] : null;
    }

    // ---------------------------------------------------------------------
    // Inventori
    // ---------------------------------------------------------------------

    public function listInventories(int $merchantId, ?int $categoryId = null): array
    {
        $builder = $this->inventoryModel->where('merchant_id', $merchantId)->where('deleted_at', null);

        if ($categoryId !== null) {
            $builder->where('category_id', $categoryId);
        }

        $rows = $builder->orderBy('nama_item', 'ASC')->findAll();

        return array_map(fn ($r) => $this->castNumeric($r, ['stok_saat_ini', 'min_stok', 'harga']), $rows);
    }

    public function createInventory(int $merchantId, int $userId, array $data): array
    {
        $merchantCode = $this->merchantCode($merchantId);
        $categoryShort = $this->categoryShort($merchantId, $data['category_id'] ?? null, 'inventory');
        $sku = $this->sku->generate($merchantCode, 'INV', $categoryShort, $this->nextSequence('tbl_inventories', $merchantId));

        $inventoryId = $this->inventoryModel->insert([
            'merchant_id'   => $merchantId,
            'category_id'   => $data['category_id'] ?? null,
            'sku'           => $sku,
            'nama_item'     => trim($data['nama_item']),
            'satuan'        => trim($data['satuan']),
            'slug'          => $this->slugify($data['nama_item']),
            'hash'          => bin2hex(random_bytes(16)),
            'stok_saat_ini' => (float) ($data['stok_saat_ini'] ?? 0),
            'min_stok'      => (float) ($data['min_stok'] ?? 0),
            'created_by'    => $userId,
        ]);

        return $this->castNumeric($this->inventoryModel->find((int) $inventoryId) ?? [], ['stok_saat_ini', 'min_stok', 'harga']);
    }

    // ---------------------------------------------------------------------
    // Resep / BOM (tbl_product_recipes)
    // ---------------------------------------------------------------------

    public function listRecipes(int $merchantId, int $productId): array
    {
        $rows = $this->db->table('tbl_product_recipes r')
            ->select('r.id, r.inventory_id, r.qty_usage, r.satuan, r.harga, i.nama_item, i.sku')
            ->join('tbl_inventories i', 'i.id = r.inventory_id', 'left')
            ->where('r.merchant_id', $merchantId)
            ->where('r.product_id', $productId)
            ->where('r.deleted_at', null)
            ->get()
            ->getResultArray();

        return array_map(fn ($r) => $this->castNumeric($r, ['qty_usage', 'harga']), $rows);
    }

    /**
     * Ganti seluruh BOM produk (soft-delete lama, insert baru) secara atomik.
     *
     * @param array<int, array{inventory_id:int, qty_usage:float, satuan?:string}> $items
     */
    public function setRecipe(int $merchantId, int $productId, array $items): bool
    {
        $this->db->transBegin();

        try {
            $this->db->table('tbl_product_recipes')
                ->where('merchant_id', $merchantId)
                ->where('product_id', $productId)
                ->where('deleted_at', null)
                ->set(['deleted_at' => date('Y-m-d H:i:s')])
                ->update();

            foreach ($items as $item) {
                $inventoryId = (int) ($item['inventory_id'] ?? 0);
                $satuan = isset($item['satuan']) ? trim((string) $item['satuan']) : $this->inventorySatuan($inventoryId);

                $this->db->table('tbl_product_recipes')->insert([
                    'merchant_id'  => $merchantId,
                    'product_id'   => $productId,
                    'inventory_id' => $inventoryId,
                    'qty_usage'    => (float) ($item['qty_usage'] ?? 0),
                    'satuan'       => $satuan,
                ]);
            }

            $this->db->transCommit();
        } catch (\Throwable $e) {
            $this->db->transRollback();
            throw $e;
        }

        return true;
    }

    private function inventorySatuan(int $inventoryId): string
    {
        $row = $this->inventoryModel->find($inventoryId);

        return is_array($row) ? (string) ($row['satuan'] ?? 'pcs') : 'pcs';
    }

    // ---------------------------------------------------------------------
    // Helper
    // ---------------------------------------------------------------------

    /**
     * Normalisasi kolom kolom DECIMAL (MySQL mengembalikan sebagai string)
     * menjadi float, agar konsumen (Dart) bisa `as num` tanpa error tipe.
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

    private function merchantCode(int $merchantId): string
    {
        $row = (new MerchantModel())->find($merchantId);

        return isset($row['code']) ? (string) $row['code'] : 'XXXX';
    }

    private function categoryShort(int $merchantId, ?int $categoryId, string $type): string
    {
        if ($categoryId !== null) {
            $cat = (new CategoryModel())
                ->where('id', $categoryId)
                ->where('merchant_id', $merchantId)
                ->first();

            if (is_array($cat)) {
                return $this->sku->abbreviate($cat['category_name']);
            }
        }

        return $type === 'inventory' ? 'INV' : 'GEN';
    }

    /**
     * Urutan SKU berikutnya: MAX dari 4 digit terakhir SKU merchant + 1.
     * Aman terhadap soft-delete (baris terhapus tetap menempati nomor).
     */
    private function nextSequence(string $table, int $merchantId): int
    {
        $row = $this->db->table($table)
            ->select('MAX(CAST(SUBSTRING(sku, -4) AS UNSIGNED)) AS max_seq', false)
            ->where('merchant_id', $merchantId)
            ->get()
            ->getRowArray();

        return ((int) ($row['max_seq'] ?? 0)) + 1;
    }

    private function slugify(string $name): string
    {
        $slug = strtolower(preg_replace('/[^A-Za-z0-9]+/', '-', trim($name)) ?? '');
        $slug = trim($slug, '-');

        return $slug === '' ? substr(bin2hex(random_bytes(4)), 0, 8) : $slug;
    }
}