<?php

declare(strict_types=1);

namespace App\Models;

use CodeIgniter\Model;

class DeviceModel extends Model
{
    protected $table      = 'tbl_devices';
    protected $primaryKey = 'id';
    protected $returnType = 'array';
    protected $useTimestamps = false;

    protected $allowedFields = [
        'merchant_id', 'outlet_id', 'device_code', 'device_name',
        'last_sequence', 'is_active',
    ];
}