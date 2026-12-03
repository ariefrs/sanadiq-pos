<?php

declare(strict_types=1);

namespace App\Models;

use CodeIgniter\Model;

class UserModel extends Model
{
    protected $table      = 'tbl_users';
    protected $primaryKey = 'id';
    protected $returnType = 'array';
    protected $useTimestamps = false;

    protected $allowedFields = [
        'merchant_id', 'name', 'email', 'password', 'role_id',
        'status', 'refresh_token_hash', 'token_expired_at',
        'user_image', 'updated_user_id',
    ];

    public function findByEmail(string $email): ?array
    {
        $row = $this->where('email', $email)->get()->getRowArray();

        return is_array($row) ? $row : null;
    }
}