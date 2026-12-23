<?php

declare(strict_types=1);

namespace App\Models;

use CodeIgniter\Model;

class MerchantModel extends Model
{
    protected $table      = 'tbl_merchants';
    protected $primaryKey = 'id';
    protected $returnType = 'array';
    protected $useTimestamps = false;

    protected $allowedFields = [
        'name', 'description', 'code', 'logo',
        'token_balance', 'token_debt_limit', 'low_token_threshold',
        'address', 'city', 'province', 'timezone', 'zip_code',
        'phone', 'email', 'website', 'npwp',
        'billing_address', 'billing_city', 'billing_province',
        'billing_zip_code', 'billing_phone', 'billing_email', 'billing_tax_id',
        'billing_state', 'receipt_template', 'merchants_qr', 'status', 'last_billed_at',
    ];
}