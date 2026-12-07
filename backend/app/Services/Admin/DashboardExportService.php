<?php

namespace App\Services\Admin;

use App\Models\Order;
use App\Services\AdminDashboardService;
use App\Support\OrderStatus;
use App\Support\PaymentStatus;

/**
 * Menghasilkan file Excel asli (.xlsx / OpenXML multi-sheet) tanpa dependency Composer tambahan.
 * Memakai ZipArchive bila tersedia, atau fallback PKZIP murni (zlib) agar selalu berjalan di PHP 8.3 Laragon.
 */
class DashboardExportService
{
    public function __construct(private AdminDashboardService $dashboard)
    {
    }

    public function buildXlsx(): string
    {
        $tz = (string) config('app.timezone', 'Asia/Jakarta');
        $summary = $this->dashboard->summary();
        $exportedAt = now($tz)->format('d/m/Y H:i') . ' WIB';

        $sheets = [
            [
                'name' => 'Ringkasan KPI',
                'widths' => [30, 22, 42],
                'rows' => $this->kpiRows($summary, $exportedAt),
            ],
            [
                'name' => 'Pesanan Harian',
                'widths' => [18, 12, 18, 24],
                'rows' => $this->dailyRows($summary['daily_orders']),
            ],
            [
                'name' => 'Pesanan Bulanan',
                'widths' => [16, 14, 18, 24],
                'rows' => $this->monthlyRows($summary['monthly_orders']),
            ],
            [
                'name' => 'Detail Pesanan',
                'widths' => [18, 20, 20, 24, 18, 24, 28, 20, 22, 24, 18, 18],
                'rows' => $this->orderDetailRows($tz),
            ],
        ];

        $files = [
            '[Content_Types].xml' => $this->contentTypesXml(count($sheets)),
            '_rels/.rels' => $this->rootRelsXml(),
            'xl/workbook.xml' => $this->workbookXml($sheets),
            'xl/_rels/workbook.xml.rels' => $this->workbookRelsXml(count($sheets)),
            'xl/styles.xml' => $this->stylesXml(),
        ];

        foreach ($sheets as $index => $sheet) {
            $sheetNo = $index + 1;
            $files["xl/worksheets/sheet{$sheetNo}.xml"] = $this->worksheetXml($sheet['rows'], $sheet['widths']);
        }

        return $this->packageZip($files);
    }

    private function kpiRows(array $summary, string $exportedAt): array
    {
        $rows = [
            [
                ['v' => 'Metrik', 'type' => 's', 'style' => 1],
                ['v' => 'Nilai', 'type' => 's', 'style' => 1],
                ['v' => 'Keterangan', 'type' => 's', 'style' => 1],
            ],
            [
                ['v' => 'Total Pesanan', 'type' => 's', 'style' => 3],
                ['v' => $summary['total_orders'], 'type' => 'n', 'style' => 2],
                ['v' => "{$summary['completed_orders']} selesai, {$summary['active_orders']} sedang berjalan", 'type' => 's', 'style' => 0],
            ],
            [
                ['v' => 'Pesanan Hari Ini', 'type' => 's', 'style' => 3],
                ['v' => $summary['today_orders'], 'type' => 'n', 'style' => 2],
                ['v' => "{$summary['scheduled_today']} pesanan dijadwalkan hari ini", 'type' => 's', 'style' => 0],
            ],
            [
                ['v' => 'Penghasilan Aplikasi (Rp)', 'type' => 's', 'style' => 3],
                ['v' => $summary['app_revenue'], 'type' => 'n', 'style' => 2],
                ['v' => 'Total pembayaran berstatus lunas (paid)', 'type' => 's', 'style' => 0],
            ],
            [
                ['v' => 'Total Mitra', 'type' => 's', 'style' => 3],
                ['v' => $summary['total_mitra'], 'type' => 'n', 'style' => 2],
                ['v' => "{$summary['verified_mitra']} mitra terverifikasi (approved)", 'type' => 's', 'style' => 0],
            ],
            [
                ['v' => 'Waktu Export', 'type' => 's', 'style' => 3],
                ['v' => $exportedAt, 'type' => 's', 'style' => 0],
                ['v' => 'Laporan Dashboard KlikBeres Admin', 'type' => 's', 'style' => 0],
            ],
            [],
            [
                ['v' => 'Kategori Jasa', 'type' => 's', 'style' => 1],
                ['v' => 'Jumlah Pesanan', 'type' => 's', 'style' => 1],
                ['v' => 'Persentase (%)', 'type' => 's', 'style' => 1],
            ],
        ];

        foreach ($summary['category_breakdown'] as $cat) {
            $rows[] = [
                ['v' => $cat['label'], 'type' => 's', 'style' => 0],
                ['v' => $cat['total'], 'type' => 'n', 'style' => 2],
                ['v' => number_format($cat['percentage'], 1, ',', '.') . '%', 'type' => 's', 'style' => 0],
            ];
        }

        return $rows;
    }

    private function dailyRows(array $daily): array
    {
        $rows = [[
            ['v' => 'Tanggal', 'type' => 's', 'style' => 1],
            ['v' => 'Label', 'type' => 's', 'style' => 1],
            ['v' => 'Jumlah Pesanan', 'type' => 's', 'style' => 1],
            ['v' => 'Penghasilan Lunas (Rp)', 'type' => 's', 'style' => 1],
        ]];

        foreach ($daily as $item) {
            $rows[] = [
                ['v' => $item['date_full'], 'type' => 's', 'style' => 0],
                ['v' => $item['label'], 'type' => 's', 'style' => 0],
                ['v' => $item['orders'], 'type' => 'n', 'style' => 2],
                ['v' => $item['revenue'], 'type' => 'n', 'style' => 2],
            ];
        }

        return $rows;
    }

    private function monthlyRows(array $monthly): array
    {
        $rows = [[
            ['v' => 'Bulan', 'type' => 's', 'style' => 1],
            ['v' => 'Periode', 'type' => 's', 'style' => 1],
            ['v' => 'Jumlah Pesanan', 'type' => 's', 'style' => 1],
            ['v' => 'Penghasilan Lunas (Rp)', 'type' => 's', 'style' => 1],
        ]];

        foreach ($monthly as $item) {
            $rows[] = [
                ['v' => $item['label'], 'type' => 's', 'style' => 0],
                ['v' => $item['month'], 'type' => 's', 'style' => 0],
                ['v' => $item['orders'], 'type' => 'n', 'style' => 2],
                ['v' => $item['revenue'], 'type' => 'n', 'style' => 2],
            ];
        }

        return $rows;
    }

    private function orderDetailRows(string $tz): array
    {
        $rows = [[
            ['v' => 'Kode Pesanan', 'type' => 's', 'style' => 1],
            ['v' => 'Dibuat (WIB)', 'type' => 's', 'style' => 1],
            ['v' => 'Jadwal (WIB)', 'type' => 's', 'style' => 1],
            ['v' => 'Customer', 'type' => 's', 'style' => 1],
            ['v' => 'Telepon', 'type' => 's', 'style' => 1],
            ['v' => 'Kategori', 'type' => 's', 'style' => 1],
            ['v' => 'Jasa', 'type' => 's', 'style' => 1],
            ['v' => 'Ukuran Properti', 'type' => 's', 'style' => 1],
            ['v' => 'Mitra', 'type' => 's', 'style' => 1],
            ['v' => 'Status Pesanan', 'type' => 's', 'style' => 1],
            ['v' => 'Status Bayar', 'type' => 's', 'style' => 1],
            ['v' => 'Total Harga (Rp)', 'type' => 's', 'style' => 1],
        ]];

        $orders = Order::with(['service.category', 'orderServices', 'propertySize', 'mitra.user', 'payments'])
            ->orderByDesc('id')
            ->get();

        foreach ($orders as $order) {
            $latestPayment = $order->payments->sortByDesc('id')->first();
            $payLabel = $latestPayment ? PaymentStatus::label($latestPayment->payment_status) : 'Belum ada';

            $rows[] = [
                ['v' => $order->order_code, 'type' => 's', 'style' => 0],
                ['v' => $order->created_at->timezone($tz)->format('d/m/Y H:i'), 'type' => 's', 'style' => 0],
                ['v' => $order->scheduled_at->timezone($tz)->format('d/m/Y H:i'), 'type' => 's', 'style' => 0],
                ['v' => $order->customer_name, 'type' => 's', 'style' => 0],
                ['v' => $order->customer_phone, 'type' => 's', 'style' => 0],
                ['v' => $order->service?->category?->category_name ?? '-', 'type' => 's', 'style' => 0],
                ['v' => $order->displayServiceName(), 'type' => 's', 'style' => 0],
                ['v' => $order->propertySize?->size_name ?? '-', 'type' => 's', 'style' => 0],
                ['v' => $order->mitra?->user?->full_name ?? '-', 'type' => 's', 'style' => 0],
                ['v' => OrderStatus::label($order->order_status), 'type' => 's', 'style' => 0],
                ['v' => $payLabel, 'type' => 's', 'style' => 0],
                ['v' => (int) $order->total_price, 'type' => 'n', 'style' => 2],
            ];
        }

        return $rows;
    }

    private function contentTypesXml(int $sheetCount): string
    {
        $overrides = '';
        for ($i = 1; $i <= $sheetCount; $i++) {
            $overrides .= '<Override PartName="/xl/worksheets/sheet' . $i . '.xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.worksheet+xml"/>';
        }

        return '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>'
            . '<Types xmlns="http://schemas.openxmlformats.org/package/2006/content-types">'
            . '<Default Extension="rels" ContentType="application/vnd.openxmlformats-package.relationships+xml"/>'
            . '<Default Extension="xml" ContentType="application/xml"/>'
            . '<Override PartName="/xl/workbook.xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.sheet.main+xml"/>'
            . '<Override PartName="/xl/styles.xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.styles+xml"/>'
            . $overrides
            . '</Types>';
    }

    private function rootRelsXml(): string
    {
        return '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>'
            . '<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships">'
            . '<Relationship Id="rId1" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/officeDocument" Target="xl/workbook.xml"/>'
            . '</Relationships>';
    }

    private function workbookXml(array $sheets): string
    {
        $tags = '';
        foreach ($sheets as $idx => $sheet) {
            $n = $idx + 1;
            $name = $this->xmlEscape($sheet['name']);
            $tags .= "<sheet name=\"{$name}\" sheetId=\"{$n}\" r:id=\"rId{$n}\"/>";
        }

        return '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>'
            . '<workbook xmlns="http://schemas.openxmlformats.org/spreadsheetml/2006/main" '
            . 'xmlns:r="http://schemas.openxmlformats.org/officeDocument/2006/relationships">'
            . '<sheets>' . $tags . '</sheets>'
            . '</workbook>';
    }

    private function workbookRelsXml(int $sheetCount): string
    {
        $rels = '';
        for ($i = 1; $i <= $sheetCount; $i++) {
            $rels .= '<Relationship Id="rId' . $i . '" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/worksheet" Target="worksheets/sheet' . $i . '.xml"/>';
        }
        $styleId = $sheetCount + 1;
        $rels .= '<Relationship Id="rId' . $styleId . '" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/styles" Target="styles.xml"/>';

        return '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>'
            . '<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships">'
            . $rels
            . '</Relationships>';
    }

    // Style: 0=normal, 1=header Eco Green (#1B4332) bold putih, 2=angka #,##0, 3=teks bold.
    private function stylesXml(): string
    {
        return '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>'
            . '<styleSheet xmlns="http://schemas.openxmlformats.org/spreadsheetml/2006/main">'
            . '<fonts count="3">'
            . '<font><sz val="11"/><name val="Calibri"/></font>'
            . '<font><b/><sz val="11"/><color rgb="FFFFFFFF"/><name val="Calibri"/></font>'
            . '<font><b/><sz val="11"/><color rgb="FF1A2E26"/><name val="Calibri"/></font>'
            . '</fonts>'
            . '<fills count="3">'
            . '<fill><patternFill patternType="none"/></fill>'
            . '<fill><patternFill patternType="gray125"/></fill>'
            . '<fill><patternFill patternType="solid"><fgColor rgb="FF1B4332"/><bgColor indexed="64"/></patternFill></fill>'
            . '</fills>'
            . '<borders count="2">'
            . '<border><left/><right/><top/><bottom/><diagonal/></border>'
            . '<border><left style="thin"><color rgb="FFE9E3D8"/></left><right style="thin"><color rgb="FFE9E3D8"/></right><top style="thin"><color rgb="FFE9E3D8"/></top><bottom style="thin"><color rgb="FFE9E3D8"/></bottom><diagonal/></border>'
            . '</borders>'
            . '<cellStyleXfs count="1"><xf numFmtId="0" fontId="0" fillId="0" borderId="0"/></cellStyleXfs>'
            . '<cellXfs count="4">'
            . '<xf numFmtId="0" fontId="0" fillId="0" borderId="1" xfId="0" applyBorder="1"/>'
            . '<xf numFmtId="0" fontId="1" fillId="2" borderId="1" xfId="0" applyFont="1" applyFill="1" applyBorder="1"/>'
            . '<xf numFmtId="3" fontId="0" fillId="0" borderId="1" xfId="0" applyNumberFormat="1" applyBorder="1"/>'
            . '<xf numFmtId="0" fontId="2" fillId="0" borderId="1" xfId="0" applyFont="1" applyBorder="1"/>'
            . '</cellXfs>'
            . '</styleSheet>';
    }

    private function worksheetXml(array $rows, array $widths): string
    {
        $colsXml = '<cols>';
        foreach ($widths as $idx => $w) {
            $colNum = $idx + 1;
            $colsXml .= "<col min=\"{$colNum}\" max=\"{$colNum}\" width=\"{$w}\" customWidth=\"1\"/>";
        }
        $colsXml .= '</cols>';

        $sheetData = '<sheetData>';
        foreach ($rows as $rowIdx => $cells) {
            $r = $rowIdx + 1;
            if (empty($cells)) {
                $sheetData .= "<row r=\"{$r}\"/>";
                continue;
            }
            $sheetData .= "<row r=\"{$r}\">";
            foreach ($cells as $colIdx => $cell) {
                $ref = $this->colLetter($colIdx) . $r;
                $style = (int) ($cell['style'] ?? 0);
                if (($cell['type'] ?? 's') === 'n') {
                    $num = is_numeric($cell['v']) ? (string) $cell['v'] : '0';
                    $sheetData .= "<c r=\"{$ref}\" s=\"{$style}\"><v>{$num}</v></c>";
                } else {
                    $val = $this->xmlEscape((string) ($cell['v'] ?? ''));
                    $sheetData .= "<c r=\"{$ref}\" s=\"{$style}\" t=\"inlineStr\"><is><t>{$val}</t></is></c>";
                }
            }
            $sheetData .= '</row>';
        }
        $sheetData .= '</sheetData>';

        return '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>'
            . '<worksheet xmlns="http://schemas.openxmlformats.org/spreadsheetml/2006/main">'
            . $colsXml
            . $sheetData
            . '</worksheet>';
    }

    private function colLetter(int $index): string
    {
        $letter = '';
        $n = $index + 1;
        while ($n > 0) {
            $mod = ($n - 1) % 26;
            $letter = chr(65 + $mod) . $letter;
            $n = intdiv($n - 1, 26);
        }

        return $letter;
    }

    private function xmlEscape(string $text): string
    {
        // Bersihkan karakter kontrol ilegal XML 1.0 sebelum escape entitas
        $clean = preg_replace('/[\x00-\x08\x0B\x0C\x0E-\x1F]/u', '', $text) ?? '';

        return htmlspecialchars($clean, ENT_XML1 | ENT_QUOTES, 'UTF-8');
    }

    // Kemas berkas XML menjadi arsip ZIP valid (.xlsx).
    private function packageZip(array $files): string
    {
        if (class_exists(\ZipArchive::class)) {
            $tmp = tempnam(sys_get_temp_dir(), 'hc_xlsx_');
            $zip = new \ZipArchive();
            if ($tmp !== false && $zip->open($tmp, \ZipArchive::CREATE | \ZipArchive::OVERWRITE) === true) {
                foreach ($files as $name => $content) {
                    $zip->addFromString($name, $content);
                }
                $zip->close();
                $binary = (string) file_get_contents($tmp);
                @unlink($tmp);

                return $binary;
            }
        }

        return $this->buildPurePhpZip($files);
    }

    // Fallback PKZIP standar (deflate + CRC32) memakai zlib bawaan PHP jika ekstensi php_zip tidak aktif.
    private function buildPurePhpZip(array $files): string
    {
        $body = '';
        $centralDir = '';
        $offset = 0;
        $count = 0;

        $now = getdate();
        $dosTime = (($now['hours'] & 0x1F) << 11) | (($now['minutes'] & 0x3F) << 5) | (($now['seconds'] >> 1) & 0x1F);
        $dosDate = ((max(1980, $now['year']) - 1980) << 9) | (($now['mon'] & 0x0F) << 5) | ($now['mday'] & 0x1F);

        foreach ($files as $name => $data) {
            $nameBytes = str_replace('\\', '/', $name);
            $nameLen = strlen($nameBytes);
            $uncompLen = strlen($data);
            $crc = crc32($data) & 0xFFFFFFFF;

            if (function_exists('gzdeflate')) {
                $compressed = gzdeflate($data, 6);
                $method = 8; // Deflate
            } else {
                $compressed = $data;
                $method = 0; // Store
            }
            $compLen = strlen($compressed);

            // Local file header (30 bytes + filename + compressed payload)
            $localHeader = pack(
                'VvvvvvVVVvv',
                0x04034B50, // signature PK\x03\x04
                20,         // version needed (2.0)
                0x0800,     // UTF-8 filename flag
                $method,
                $dosTime,
                $dosDate,
                $crc,
                $compLen,
                $uncompLen,
                $nameLen,
                0           // extra length
            );

            $body .= $localHeader . $nameBytes . $compressed;

            // Central directory file header (46 bytes + filename)
            $centralDir .= pack(
                'VvvvvvvVVVvvvvvVV',
                0x02014B50, // signature PK\x01\x02
                20,         // version made by
                20,         // version needed
                0x0800,     // UTF-8 flag
                $method,
                $dosTime,
                $dosDate,
                $crc,
                $compLen,
                $uncompLen,
                $nameLen,
                0,          // extra length
                0,          // comment length
                0,          // disk number start
                0,          // internal file attributes
                0,          // external file attributes
                $offset     // relative offset of local header
            ) . $nameBytes;

            $offset += strlen($localHeader) + $nameLen + $compLen;
            $count++;
        }

        // End of central directory record (22 bytes)
        $eocd = pack(
            'VvvvvVVv',
            0x06054B50,         // signature PK\x05\x06
            0,                  // disk number
            0,                  // disk with central dir
            $count,             // entries on this disk
            $count,             // total entries
            strlen($centralDir),
            $offset,            // offset of central dir
            0                   // comment length
        );

        return $body . $centralDir . $eocd;
    }
}
