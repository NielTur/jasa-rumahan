<?php

namespace App\Http\Controllers\Admin;

use App\Http\Controllers\Controller;
use App\Services\Admin\DashboardExportService;
use App\Services\AdminDashboardService;
use Illuminate\Http\Response;
use Illuminate\View\View;

class DashboardController extends Controller
{
    public function __construct(private AdminDashboardService $dashboard)
    {
    }

    public function index(): View
    {
        return view('admin.dashboard', ['summary' => $this->dashboard->summary()]);
    }

    // Unduh laporan ringkasan KPI, grafik harian/bulanan, dan detail pesanan sebagai file Excel (.xlsx).
    public function export(DashboardExportService $exporter): Response
    {
        $binary = $exporter->buildXlsx();
        $tz = (string) config('app.timezone', 'Asia/Jakarta');
        $filename = 'laporan-dashboard-klikberes-' . now($tz)->format('Ymd-Hi') . '.xlsx';

        return response($binary, 200, [
            'Content-Type' => 'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet',
            'Content-Disposition' => 'attachment; filename="' . $filename . '"',
            'Content-Length' => (string) strlen($binary),
            'Cache-Control' => 'private, no-store, max-age=0',
        ]);
    }
}
