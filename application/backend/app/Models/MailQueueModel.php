<?php

declare(strict_types=1);

namespace App\Models;

use CodeIgniter\Model;

/**
 * Antrean email keluar (disimpan di DB, dikirim oleh worker/cron).
 */
class MailQueueModel extends Model
{
    protected $table         = 'tbl_mail_queue';
    protected $primaryKey    = 'id';
    protected $returnType    = 'array';
    protected $useTimestamps = false;

    protected $allowedFields = [
        'to_email', 'to_name', 'subject', 'body',
        'status', 'attempts', 'last_error', 'scheduled_at', 'sent_at',
    ];
}