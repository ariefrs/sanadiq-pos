<?php

declare(strict_types=1);

namespace App\Models;

use CodeIgniter\Model;

class OutletModel extends Model
{
    protected $table      = 'tbl_outlets';
    protected $primaryKey = 'id';
    protected $returnType = 'array';
    protected $useTimestamps = false;

    protected $allowedFields = [
        'merchant_id', 'outlet_code', 'nama_outlet', 'alamat', 'slug',
        'hash', 'qr', 'is_active', 'created_by', 'updated_by',
    ];
}