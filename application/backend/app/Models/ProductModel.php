<?php

declare(strict_types=1);

namespace App\Models;

use CodeIgniter\Model;

class ProductModel extends Model
{
    protected $table      = 'tbl_products';
    protected $primaryKey = 'id';
    protected $returnType = 'array';
    protected $useTimestamps = false;

    protected $allowedFields = [
        'merchant_id', 'category_id', 'sku', 'nama_product', 'satuan',
        'foto', 'slug', 'hash', 'stok_saat_ini', 'min_stok', 'harga',
        'varian', 'is_active', 'created_by', 'updated_by',
        'deleted_at',
    ];
}