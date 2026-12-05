<?php

declare(strict_types=1);

namespace App\Models;

use CodeIgniter\Model;

/**
 * Token reset password (disimpan sebagai SHA-256 hash, bukan token mentah).
 */
class PasswordResetModel extends Model
{
    protected $table         = 'tbl_password_resets';
    protected $primaryKey    = 'id';
    protected $returnType    = 'array';
    protected $useTimestamps = false;

    protected $allowedFields = ['user_id', 'email', 'token_hash', 'expires_at', 'used_at'];
}