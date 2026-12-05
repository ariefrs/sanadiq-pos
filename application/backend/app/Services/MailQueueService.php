<?php

declare(strict_types=1);

namespace App\Services;

use App\Models\MailQueueModel;

/**
 * Antrean email berbasis database.
 *
 * Request (mis. forgot-password) cukup meng-enqueue lalu langsung membalas.
 * Pengiriman sesungguhnya dilakukan oleh `spark mail:process` (cron) atau
 * kick-after-response (via fastcgi_finish_request) untuk pengiriman segera
 * tanpa menahan respons HTTP.
 */
class MailQueueService
{
    private int $maxAttempts;
    private string $lastError = '';

    public function __construct()
    {
        $this->maxAttempts = (int) env('MAIL_QUEUE_MAX_ATTEMPTS', 5);
    }

    public function enqueue(string $toEmail, ?string $toName, string $subject, string $html, int $delaySeconds = 0): int
    {
        return (int) (new MailQueueModel())->insert([
            'to_email'     => $toEmail,
            'to_name'      => $toName,
            'subject'      => $subject,
            'body'         => $html,
            'status'       => 'pending',
            'attempts'     => 0,
            'scheduled_at' => date('Y-m-d H:i:s', time() + max(0, $delaySeconds)),
        ]);
    }

    /**
     * Kirim antrean segera setelah response terkirim ke klien (butuh PHP-FPM).
     * Bila tidak tersedia, biarkan cron `mail:process` yang mengirim.
     *
     * Catatan: metode ini tidak lagi dipanggil — pengiriman sekarang sepenuhnya
     * oleh cron agar laju pengiriman terkendali (mencegah laporan spam host).
     */
    public function kickAfterResponse(int $limit = 10): void
    {
        if (! function_exists('fastcgi_finish_request')) {
            return;
        }

        $self = $this;
        register_shutdown_function(static function () use ($self, $limit): void {
            fastcgi_finish_request();
            try {
                $self->processBatch($limit);
            } catch (\Throwable $e) {
                log_message('error', 'mail queue flush: ' . $e->getMessage());
            }
        });
    }

    /**
     * @return array{processed:int,sent:int,failed:int}
     */
    public function processBatch(int $limit = 25): array
    {
        $db  = db_connect();
        $now = date('Y-m-d H:i:s');

        $rows = $db->table('tbl_mail_queue')
            ->where('status', 'pending')
            ->where('scheduled_at <=', $now)
            ->orderBy('id', 'asc')
            ->limit($limit)
            ->get()
            ->getResultArray();

        $sent   = 0;
        $failed = 0;

        foreach ($rows as $row) {
            $attempts = ((int) $row['attempts']) + 1;

            if ($this->deliver($row)) {
                $db->table('tbl_mail_queue')->where('id', (int) $row['id'])->update([
                    'status'     => 'sent',
                    'attempts'   => $attempts,
                    'sent_at'    => date('Y-m-d H:i:s'),
                    'last_error' => null,
                ]);
                $sent++;
            } else {
                $status  = $attempts >= $this->maxAttempts ? 'failed' : 'pending';
                $backoff = (int) min(60 * (2 ** ($attempts - 1)), 3600); // 60s,120s,…,1j
                $db->table('tbl_mail_queue')->where('id', (int) $row['id'])->update([
                    'status'       => $status,
                    'attempts'     => $attempts,
                    'last_error'   => mb_substr($this->lastError, 0, 1000),
                    'scheduled_at' => date('Y-m-d H:i:s', time() + $backoff),
                ]);
                $failed++;
            }
        }

        return ['processed' => count($rows), 'sent' => $sent, 'failed' => $failed];
    }

    private function deliver(array $row): bool
    {
        $this->lastError = '';

        try {
            $email = service('email');
            $email->setFrom(
                (string) env('email.fromEmail', 'no-reply@sndq.pexita.org'),
                (string) env('email.fromName', 'SNDQ'),
            );
            $email->setTo((string) $row['to_email']);
            $email->setSubject((string) $row['subject']);
            $email->setMessage((string) $row['body']);

            if ($email->send()) {
                return true;
            }

            $this->lastError = trim(strip_tags($email->printDebugger(['headers'])));
            if ($this->lastError === '') {
                $this->lastError = 'Pengiriman email gagal tanpa detail.';
            }

            return false;
        } catch (\Throwable $e) {
            $this->lastError = $e->getMessage();

            return false;
        }
    }
}