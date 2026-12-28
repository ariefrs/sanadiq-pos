<?php

declare(strict_types=1);

namespace App\Services;

use CodeIgniter\Database\BaseConnection;

/**
 * Ekspor laporan merchant (XLSX & PDF) tanpa dependensi eksternal.
 *
 * XLSX dibuat sebagai SpreadsheetML (`.xlsx` = zip berisi XML) memakai
 * `ZipArchive` + inline-string, sehingga tidak butuh PhpSpreadsheet. PDF dibuat
 * dengan generator PDF minimal (font Helvetica core, WinAnsi) yang menghasilkan
 * berkas valid per halaman. Keduanya tidak memotong token.
 */
class ReportExportService
{
    private BaseConnection $db;
    private ReportService $report;

    public function __construct()
    {
        $this->db     = db_connect();
        $this->report = new ReportService();
    }

    /**
     * Ringkasan untuk pratinjau layar ekspor.
     *
     * @return array{order_count:int, revenue:float, shift_count:int}
     */
    public function preview(int $merchantId, string $from, string $to): array
    {
        [$start, $end] = DateRange::normalize($from !== '' ? $from : null, $to !== '' ? $to : null, 30);

        $row = $this->db->table('tbl_orders')
            ->select('COUNT(*) AS c, COALESCE(SUM(total),0) AS rev', false)
            ->where('merchant_id', $merchantId)
            ->where('status', 2)
            ->where('tgl_order >=', $start)
            ->where('tgl_order <=', $end)
            ->get()->getRowArray();

        $shift = (int) ($this->db->table('tbl_closings')
            ->where('merchant_id', $merchantId)
            ->where('is_closing', 1)
            ->countAllResults(false));

        return [
            'order_count' => (int) ($row['c'] ?? 0),
            'revenue'     => (float) ($row['rev'] ?? 0),
            'shift_count' => $shift,
        ];
    }

    /**
     * Kumpulkan semua data laporan sekaligus (satu rentang).
     *
     * @return array<string, mixed>
     */
    private function gather(int $merchantId, string $from, string $to, array $sheets): array
    {
        [$start, $end] = DateRange::normalize($from !== '' ? $from : null, $to !== '' ? $to : null, 30);

        $orders = $this->db->table('tbl_orders o')
            ->select('o.order_id, o.order_no, o.tgl_order, o.status, o.total, o.pembayaran_via, o.sumber, '
                . 'o.queue_number, o.customer_name, o.jumlah_item, u.name AS cashier_name')
            ->join('tbl_users u', 'u.id = o.created_by', 'left')
            ->where('o.merchant_id', $merchantId)
            ->where('o.tgl_order >=', $start)
            ->where('o.tgl_order <=', $end)
            ->orderBy('o.tgl_order', 'ASC')
            ->limit((int) env('EXPORT_MAX_ROWS', 5000))
            ->get()->getResultArray();

        // Nama produk per order (diagregasi per nama, jumlah dijumlahkan) untuk
        // kolom "Produk" di sheet Transaksi.
        $productsByOrder = [];
        if ($orders !== []) {
            $orderIds = array_values(array_filter(
                array_map('intval', array_column($orders, 'order_id')),
                static fn ($id) => $id > 0
            ));
            if ($orderIds !== []) {
                $detRows = $this->db->table('tbl_order_details')
                    ->select('id_order, nama_product, qty')
                    ->whereIn('id_order', $orderIds)
                    ->where('is_void', 0)
                    ->orderBy('id_order', 'ASC')
                    ->get()->getResultArray();

                foreach ($detRows as $det) {
                    $oid  = (int) $det['id_order'];
                    $name = trim((string) ($det['nama_product'] ?? ''));
                    if ($name === '') {
                        $name = 'Produk';
                    }
                    $qty = (int) ($det['qty'] ?? 0);
                    $key = strtolower($name);
                    $productsByOrder[$oid] ??= [];
                    if (isset($productsByOrder[$oid][$key])) {
                        $productsByOrder[$oid][$key]['qty'] += $qty;
                    } else {
                        $productsByOrder[$oid][$key] = ['nama' => $name, 'qty' => $qty];
                    }
                }
            }
        }

        $items = [];
        $sumRow = $this->db->table('tbl_orders')
            ->select('COUNT(*) AS c, COALESCE(SUM(total),0) AS rev, COALESCE(SUM(jumlah_item),0) AS items', false)
            ->where('merchant_id', $merchantId)
            ->where('status', 2)
            ->where('tgl_order >=', $start)
            ->where('tgl_order <=', $end)
            ->get()->getRowArray();

        $tokens = [];
        if (in_array('tokens', $sheets, true)) {
            $tokens = $this->report->tokenLogs($merchantId, 500);
        }

        $closings = [];
        if (in_array('audit', $sheets, true)) {
            $closings = $this->db->table('tbl_closings')
                ->select('closing_no, shift_number, opened_at, closed_at, total_sales_cash, total_sales_non_cash, discrepancy')
                ->where('merchant_id', $merchantId)
                ->where('opened_at >=', $start)
                ->where('opened_at <=', $end)
                ->orderBy('opened_at', 'DESC')
                ->get()->getResultArray();
        }

        return [
            'orders'   => $orders,
            'products' => $productsByOrder,
            'summary'  => $sumRow,
            'tokens'   => $tokens,
            'closings' => $closings,
        ];
    }

    /** Format datetime MySQL (UTC) ke waktu WIB untuk dokumen ekspor. */
    private function fmtWib(?string $value): string
    {
        if ($value === null || trim($value) === '') {
            return '';
        }

        $ts = strtotime(trim($value) . ' UTC');
        if ($ts === false) {
            return (string) $value;
        }

        return (new \DateTime('@' . $ts))
            ->setTimezone(new \DateTimeZone('Asia/Jakarta'))
            ->format('Y-m-d H:i:s');
    }

    /** @return array<int, array{name:string, rows:array<int, array<int, scalar|null>>}> */
    private function buildSheets(int $merchantId, string $from, string $to, array $sheets): array
    {
        $d = $this->gather($merchantId, $from, $to, $sheets);
        $out = [];

        if (in_array('summary', $sheets, true)) {
            $out[] = [
                'name' => 'Ringkasan',
                'rows' => [
                    ['Metrik', 'Nilai'],
                    ['Total Transaksi (selesai)', (int) ($d['summary']['c'] ?? 0)],
                    ['Omzet (Rp)', (float) ($d['summary']['rev'] ?? 0)],
                    ['Item Terjual', (int) ($d['summary']['items'] ?? 0)],
                ],
            ];
        }

        if (in_array('transactions', $sheets, true)) {
            $rows = [
                ['No. Struk', 'Waktu', 'Kasir', 'Metode', 'Pelanggan', 'Antrean', 'Item', 'Produk', 'Total (Rp)', 'Status'],
            ];
            foreach ($d['orders'] as $o) {
                $statusLabel = match ((int) ($o['status'] ?? 0)) {
                    2 => 'Selesai',
                    9 => 'Void',
                    1 => 'Proses',
                    default => 'Pending',
                };
                $items  = $d['products'][(int) ($o['order_id'] ?? 0)] ?? [];
                $produk = implode(', ', array_map(
                    static fn ($it) => $it['qty'] > 0
                        ? ($it['nama'] . ' ×' . $it['qty'])
                        : $it['nama'],
                    array_values($items)
                ));
                $rows[] = [
                    (string) $o['order_no'],
                    $this->fmtWib($o['tgl_order']),
                    (string) ($o['cashier_name'] ?? ''),
                    (string) ($o['pembayaran_via'] ?? ''),
                    (string) ($o['customer_name'] ?? ''),
                    $o['queue_number'] !== null ? (int) $o['queue_number'] : '',
                    (int) ($o['jumlah_item'] ?? 0),
                    $produk,
                    (float) ($o['total'] ?? 0),
                    $statusLabel,
                ];
            }
            $out[] = ['name' => 'Transaksi', 'rows' => $rows];
        }

        if (in_array('tokens', $sheets, true)) {
            $rows = [
                ['Waktu', 'Tipe', 'Deskripsi', 'Jumlah', 'Saldo Awal', 'Saldo Akhir'],
            ];
            foreach ($d['tokens'] as $t) {
                $rows[] = [
                    $this->fmtWib($t['created_at']),
                    (string) $t['type'],
                    (string) $t['description'],
                    (int) $t['amount'],
                    (int) $t['balance_before'],
                    (int) $t['balance_after'],
                ];
            }
            $out[] = ['name' => 'Log Token', 'rows' => $rows];
        }

        if (in_array('audit', $sheets, true)) {
            $rows = [
                ['No. Shift', 'Nomor', 'Buka', 'Tutup', 'Tunai', 'Non-tunai', 'Selisih'],
            ];
            foreach ($d['closings'] as $c) {
                $rows[] = [
                    (string) $c['closing_no'],
                    (int) ($c['shift_number'] ?? 0),
                    (string) $c['opened_at'],
                    (string) ($c['closed_at'] ?? ''),
                    (float) ($c['total_sales_cash'] ?? 0),
                    (float) ($c['total_sales_non_cash'] ?? 0),
                    (float) ($c['discrepancy'] ?? 0),
                ];
            }
            $out[] = ['name' => 'Log Shift', 'rows' => $rows];
        }

        return $out;
    }

    // -----------------------------------------------------------------
    // XLSX
    // -----------------------------------------------------------------

    public function buildXlsx(int $merchantId, string $from, string $to, array $sheets): string
    {
        $book = $this->buildSheets($merchantId, $from, $to, $sheets);

        // Col header untuk masing-masing sheet (A, B, C, ...).
        $xmlSheets = [];
        $rels      = [];
        $idx       = 1;
        foreach ($book as $sheet) {
            $sheetId   = $idx;
            $target    = "worksheets/sheet{$sheetId}.xml";
            $xmlSheets[] = "<?xml version=\"1.0\" encoding=\"UTF-8\" standalone=\"yes\"?>"
                . '<worksheet xmlns="http://schemas.openxmlformats.org/spreadsheetml/2006/main">'
                . '<sheetData>' . $this->sheetXml($sheet['rows']) . '</sheetData></worksheet>';
            $rels[] = sprintf(
                '<Relationship Id="rId%d" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/worksheet" Target="%s"/>',
                $sheetId,
                $target,
            );
            $idx++;
        }

        $workbookSheets = '';
        foreach ($book as $i => $sheet) {
            $n = $i + 1;
            $workbookSheets .= sprintf(
                '<sheet name="%s" sheetId="%d" r:id="rId%d"/>',
                htmlspecialchars($sheet['name'], ENT_QUOTES | ENT_XML1),
                $n,
                $n,
            );
        }

        $zip = new \ZipArchive();
        $tmp = tempnam(sys_get_temp_dir(), 'sndq_xlsx_');
        if ($zip->open($tmp, \ZipArchive::OVERWRITE) !== true) {
            throw new \RuntimeException('Gagal membuat berkas XLSX.');
        }

        $zip->addFromString('[Content_Types].xml', '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>'
            . '<Types xmlns="http://schemas.openxmlformats.org/package/2006/content-types">'
            . '<Default Extension="rels" ContentType="application/vnd.openxmlformats-package.relationships+xml"/>'
            . '<Default Extension="xml" ContentType="application/xml"/>'
            . '<Override PartName="/xl/workbook.xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.sheet.main+xml"/>'
            . implode('', array_map(static fn ($i) => sprintf(
                '<Override PartName="/xl/worksheets/sheet%d.xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.worksheet+xml"/>',
                $i,
            ), range(1, $idx - 1)))
            . '</Types>');

        $zip->addFromString('_rels/.rels', '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>'
            . '<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships">'
            . '<Relationship Id="rId1" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/officeDocument" Target="xl/workbook.xml"/>'
            . '</Relationships>');

        $zip->addFromString('xl/workbook.xml', '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>'
            . '<workbook xmlns="http://schemas.openxmlformats.org/spreadsheetml/2006/main" '
            . 'xmlns:r="http://schemas.openxmlformats.org/officeDocument/2006/relationships">'
            . '<sheets>' . $workbookSheets . '</sheets></workbook>');

        $zip->addFromString('xl/_rels/workbook.xml.rels', '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>'
            . '<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships">'
            . implode('', $rels) . '</Relationships>');

        foreach ($xmlSheets as $i => $xml) {
            $zip->addFromString("xl/worksheets/sheet" . ($i + 1) . ".xml", $xml);
        }

        if (! $zip->close()) {
            throw new \RuntimeException('Gagal menutup berkas XLSX.');
        }

        $data = (string) file_get_contents($tmp);
        @unlink($tmp);
        return $data;
    }

    /** @param array<int, array<int, scalar|null>> $rows */
    private function sheetXml(array $rows): string
    {
        $xml = '';
        $r   = 1;
        foreach ($rows as $row) {
            $xml .= '<row r="' . $r . '">';
            foreach ($row as $cell) {
                $xml .= '<c t="inlineStr"><is><t>' . $this->xmlEscape((string) $cell) . '</t></is></c>';
            }
            $xml .= '</row>';
            $r++;
        }
        return $xml;
    }

    private function xmlEscape(string $s): string
    {
        return htmlspecialchars($s, ENT_QUOTES | ENT_XML1, 'UTF-8');
    }

    // -----------------------------------------------------------------
    // PDF
    // -----------------------------------------------------------------

    public function buildPdf(int $merchantId, string $from, string $to, array $sheets): string
    {
        $book = $this->buildSheets($merchantId, $from, $to, $sheets);

        $lines = ["Laporan Penjualan", $from . ' s/d ' . $to, ''];
        foreach ($book as $sheet) {
            $lines[] = '== ' . $sheet['name'] . ' ==';
            foreach ($sheet['rows'] as $row) {
                $lines[] = implode(' | ', array_map(static fn ($c) => (string) $c, $row));
            }
            $lines[] = '';
        }

        return (new MinimalPdf())->render($lines);
    }
}

/**
 * Generator PDF teks minimal (font Helvetica, encoding WinAnsi) — tanpa
 * dependensi eksternal. Cukup untuk laporan sederhana satu/beberapa halaman.
 */
final class MinimalPdf
{
    private const PAGE_W = 595.0;
    private const PAGE_H = 842.0;
    private const MARGIN = 40.0;
    private const LINE_H = 14.0;
    private const FONT_NAME = 'F1';

    /**
     * @param array<int, string> $lines
     */
    public function render(array $lines): string
    {
        $pages = [];
        $pageLines = [];
        $maxLines = (int) floor((self::PAGE_H - 2 * self::MARGIN) / self::LINE_H) - 2;

        // Pecah baris panjang agar tidak melebihi lebar halaman.
        $flat = [];
        foreach ($lines as $line) {
            foreach ($this->wrap($line) as $w) {
                $flat[] = $w;
            }
        }

        foreach ($flat as $line) {
            if (count($pageLines) >= $maxLines && $pageLines !== []) {
                $pages[] = $pageLines;
                $pageLines = [];
            }
            $pageLines[] = $line;
        }
        $pages[] = $pageLines;

        $objects = [];
        $obj = function (int $id, string $body) use (&$objects): void {
            $objects[$id] = $body;
        };

        $obj(1, "<< /Type /Catalog /Pages 2 0 R >>");

        $pageRefs = [];
        $fontObj  = 3;
        $n        = $fontObj + 1;
        foreach ($pages as $i => $pageLines) {
            $contentId = $n++;
            $pageId    = $n++;
            $pageRefs[] = "$pageId 0 R";

            $stream = 'BT /' . self::FONT_NAME . ' 10 Tf ' . self::LINE_H . ' TL ' . (self::PAGE_H - self::MARGIN) . " Td\n";
            foreach ($pageLines as $line) {
                $stream .= '(' . $this->pdfEscape($line) . ") Tj T*\n";
            }
            $stream .= 'ET';

            $obj($contentId, "<< /Length " . strlen($stream) . " >>\nstream\n" . $stream . "\nendstream");
            $obj($pageId, "<< /Type /Page /Parent 2 0 R /MediaBox [0 0 " . self::PAGE_W . ' ' . self::PAGE_H . "] "
                . "/Resources << /Font << /" . self::FONT_NAME . " " . $fontObj . " 0 R >> >> "
                . "/Contents " . $contentId . " 0 R >>");
        }

        $obj(2, "<< /Type /Pages /Kids [" . implode(' ', $pageRefs) . "] /Count " . count($pages) . " >>");
        $obj($fontObj, "<< /Type /Font /Subtype /Type1 /BaseFont /Helvetica /Encoding /WinAnsiEncoding >>");

        // Rakit PDF + xref.
        $out = "%PDF-1.4\n";
        $offsets = [];
        foreach ($objects as $id => $body) {
            $offsets[$id] = strlen($out);
            $out .= "$id 0 obj\n" . $body . "\nendobj\n";
        }

        $xrefPos = strlen($out);
        $out .= "xref\n0 " . (count($objects) + 1) . "\n";
        $out .= "0000000000 65535 f \n";
        for ($i = 1; $i <= count($objects); $i++) {
            $out .= sprintf("%010d 00000 n \n", $offsets[$i]);
        }
        $out .= "trailer\n<< /Size " . (count($objects) + 1) . " /Root 1 0 R >>\nstartxref\n$xrefPos\n%%EOF";

        return $out;
    }

    /**
     * @return array<int, string>
     */
    private function wrap(string $line): array
    {
        $max = 95;
        if (strlen($line) <= $max) {
            return [$line];
        }
        $out = [];
        while (strlen($line) > $max) {
            $out[] = substr($line, 0, $max);
            $line  = substr($line, $max);
        }
        if ($line !== '') {
            $out[] = $line;
        }
        return $out;
    }

    /**
     * Transkode UTF-8 → Latin-1 (subset WinAnsi) + escape karakter PDF.
     * Tidak memakai mbstring/iconv agar tetap jalan di shared host minimal.
     */
    private function pdfEscape(string $s): string
    {
        $out = '';
        $len = strlen($s);
        for ($i = 0; $i < $len; $i++) {
            $c = ord($s[$i]);
            if ($c < 0x80) {
                $out .= $s[$i];
                continue;
            }

            $cp = null;
            if (($c & 0xE0) === 0xC0 && $i + 1 < $len) {
                $cp = (($c & 0x1F) << 6) | (ord($s[$i + 1]) & 0x3F);
                $i += 1;
            } elseif (($c & 0xF0) === 0xE0 && $i + 2 < $len) {
                $cp = (($c & 0x0F) << 12) | ((ord($s[$i + 1]) & 0x3F) << 6) | (ord($s[$i + 2]) & 0x3F);
                $i += 2;
            } elseif (($c & 0xF8) === 0xF0 && $i + 3 < $len) {
                $cp = (($c & 0x07) << 18) | ((ord($s[$i + 1]) & 0x3F) << 12)
                    | ((ord($s[$i + 2]) & 0x3F) << 6) | (ord($s[$i + 3]) & 0x3F);
                $i += 3;
            }

            $out .= ($cp !== null && $cp < 0x100) ? chr($cp) : '?';
        }

        return str_replace(['\\', '(', ')'], ['\\\\', '\\(', '\\)'], $out);
    }
}