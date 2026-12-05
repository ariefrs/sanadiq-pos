<?php

declare(strict_types=1);

namespace App\Commands;

use App\Services\MailQueueService;
use CodeIgniter\CLI\BaseCommand;
use CodeIgniter\CLI\CLI;

/**
 * Proses antrean email: kirim semua yang berstatus pending dan sudah jatuh tempo.
 *
 * Dijadwalkan via cron, mis.:
 *   * * * * * /opt/alt/php85/usr/bin/php /home/u1776265/public_html/sanadiq/core/spark mail:process
 */
class MailProcess extends BaseCommand
{
    protected $group       = 'Mail';
    protected $name        = 'mail:process';
    protected $description = 'Kirim email tertunda di antrean (mail queue).';
    protected $usage       = 'mail:process [limit]';

    public function run(array $params)
    {
        $limit  = isset($params[0]) && is_numeric($params[0]) ? (int) $params[0] : 50;
        $result = (new MailQueueService())->processBatch($limit);

        CLI::write(
            sprintf(
                'Mail queue: processed=%d sent=%d failed=%d',
                $result['processed'],
                $result['sent'],
                $result['failed']
            ),
            $result['failed'] > 0 ? 'yellow' : 'green'
        );

        return EXIT_SUCCESS;
    }
}