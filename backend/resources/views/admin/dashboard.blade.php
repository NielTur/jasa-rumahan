@extends('layouts.admin')

@section('title', 'Dashboard')

@section('content')
    <div class="hc-hero-banner">
        <div class="d-flex flex-wrap justify-content-between align-items-end gap-3 position-relative" style="z-index: 1;">
            <div>
                <span class="hc-hero-pill mb-2">
                    <span style="width: 7px; height: 7px; border-radius: 50%; background: #52B788;"></span>
                    Pantauan Operasional &middot; WIB
                </span>
                <h1 class="h3 fw-bold mb-1 text-white" style="letter-spacing: -0.02em;">Dashboard</h1>
                <p class="mb-0 small" style="color: rgba(216, 243, 220, 0.88);">
                    Ringkasan pesanan, penghasilan aplikasi, performa mitra, dan analitik katalog KlikBeres.
                </p>
            </div>
            <div class="d-flex flex-wrap gap-2">
                @if (Route::has('admin.dashboard.export'))
                    <a href="{{ route('admin.dashboard.export') }}" class="btn btn-sm fw-bold d-inline-flex align-items-center gap-2"
                        style="background: #52B788; color: #1B4332; border: none;">
                        <svg width="15" height="15" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.2" stroke-linecap="round" stroke-linejoin="round">
                            <path d="M14 2H6a2 2 0 0 0-2 2v16a2 2 0 0 0 2 2h12a2 2 0 0 0 2-2V8z" />
                            <polyline points="14 2 14 8 20 8" />
                            <path d="M12 18v-6" />
                            <path d="m9 15 3 3 3-3" />
                        </svg>
                        Export Excel (.xlsx)
                    </a>
                @endif
                @if (Route::has('admin.orders.index'))
                    <a href="{{ route('admin.orders.index') }}" class="btn btn-sm"
                        style="background: rgba(255,255,255,0.12); color: #fff; border: 1px solid rgba(255,255,255,0.22);">
                        Lihat Pesanan
                    </a>
                @endif
                @if (Route::has('admin.services.index'))
                    <a href="{{ route('admin.services.index') }}" class="btn btn-sm"
                        style="background: rgba(255,255,255,0.12); color: #fff; border: 1px solid rgba(255,255,255,0.22);">
                        Kelola Katalog
                    </a>
                @endif
            </div>
        </div>
    </div>

    <div class="row g-3 mb-4">
        <div class="col-sm-6 col-xl-3">
            <div class="hc-kpi-card">
                <div class="hc-kpi-icon" aria-hidden="true">
                    <svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M4 2v20l2-1 2 1 2-1 2 1 2-1 2 1 2-1 2 1V2l-2 1-2-1-2 1-2-1-2 1-2-1-2 1Z"/><path d="M8 7h8"/><path d="M8 11h8"/></svg>
                </div>
                <div class="hc-kpi-label">Total Pesanan</div>
                <div class="hc-kpi-value hc-mono">{{ number_format($summary['total_orders'], 0, ',', '.') }}</div>
                <div class="hc-kpi-sub">
                    {{ number_format($summary['completed_orders'], 0, ',', '.') }} selesai &middot; {{ number_format($summary['active_orders'], 0, ',', '.') }} berjalan
                </div>
            </div>
        </div>

        <div class="col-sm-6 col-xl-3">
            <div class="hc-kpi-card">
                <div class="hc-kpi-icon" aria-hidden="true">
                    <svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><rect x="3" y="4" width="18" height="18" rx="2"/><line x1="16" y1="2" x2="16" y2="6"/><line x1="8" y1="2" x2="8" y2="6"/><line x1="3" y1="10" x2="21" y2="10"/></svg>
                </div>
                <div class="hc-kpi-label">Pesanan Hari Ini</div>
                <div class="hc-kpi-value hc-mono">{{ number_format($summary['today_orders'], 0, ',', '.') }}</div>
                <div class="hc-kpi-sub">
                    {{ number_format($summary['scheduled_today'], 0, ',', '.') }} dijadwalkan hari ini
                </div>
            </div>
        </div>

        <div class="col-sm-6 col-xl-3">
            <div class="hc-kpi-card">
                <div class="hc-kpi-icon" aria-hidden="true">
                    <svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M19 7V4a1 1 0 0 0-1-1H5a2 2 0 0 0 0 4h15a1 1 0 0 1 1 1v4h-3a2 2 0 0 0 0 4h3a1 1 0 0 0 1-1v-2a1 1 0 0 0-1-1"/><path d="M3 5v14a2 2 0 0 0 2 2h15a1 1 0 0 0 1-1v-4"/></svg>
                </div>
                <div class="hc-kpi-label">Penghasilan Aplikasi</div>
                <div class="hc-kpi-value hc-mono hc-kpi-value-money">Rp {{ number_format($summary['app_revenue'], 0, ',', '.') }}</div>
                <div class="hc-kpi-sub">Total pembayaran lunas</div>
            </div>
        </div>

        <div class="col-sm-6 col-xl-3">
            <div class="hc-kpi-card">
                <div class="hc-kpi-icon" aria-hidden="true">
                    <svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M16 21v-2a4 4 0 0 0-4-4H6a4 4 0 0 0-4 4v2"/><circle cx="9" cy="7" r="4"/><path d="M22 21v-2a4 4 0 0 0-3-3.87"/><path d="M16 3.13a4 4 0 0 1 0 7.75"/></svg>
                </div>
                <div class="hc-kpi-label">Total Mitra</div>
                <div class="hc-kpi-value hc-mono">{{ number_format($summary['total_mitra'], 0, ',', '.') }}</div>
                <div class="hc-kpi-sub">
                    {{ number_format($summary['verified_mitra'], 0, ',', '.') }} terverifikasi
                </div>
            </div>
        </div>
    </div>

    <div class="row g-4 mb-4">
        <div class="col-xl-7">
            <div class="card h-100">
                <div class="card-header d-flex justify-content-between align-items-center flex-wrap gap-2">
                    <div>
                        <span>Pesanan Harian</span>
                        <span class="small fw-normal ms-1" style="color: var(--hc-muted);">(14 hari terakhir)</span>
                    </div>
                    <span class="hc-badge hc-badge-success">Bar Chart</span>
                </div>
                <div class="card-body">
                    <div class="hc-chart-wrap">
                        <canvas id="chartDailyOrders" data-height="265" aria-label="Grafik batang pesanan harian 14 hari terakhir"></canvas>
                    </div>
                </div>
            </div>
        </div>

        <div class="col-xl-5">
            <div class="card h-100">
                <div class="card-header d-flex justify-content-between align-items-center flex-wrap gap-2">
                    <span>Proporsi Pesanan per Kategori</span>
                    <span class="hc-badge hc-badge-success">Doughnut</span>
                </div>
                <div class="card-body d-flex flex-column justify-content-between">
                    <div class="hc-chart-wrap mb-3">
                        <canvas id="chartCategoryShare" data-height="210" aria-label="Grafik donat proporsi pesanan per kategori jasa"></canvas>
                    </div>
                    <div id="legendCategoryShare" class="hc-legend-list"></div>
                </div>
            </div>
        </div>
    </div>

    <div class="card">
        <div class="card-header d-flex justify-content-between align-items-center flex-wrap gap-2">
            <div>
                <span>Tren Pesanan Per Bulan</span>
                <span class="small fw-normal ms-1" style="color: var(--hc-muted);">(12 bulan terakhir &middot; arahkan kursor untuk melihat penghasilan)</span>
            </div>
            <span class="hc-badge hc-badge-success">Line Chart</span>
        </div>
        <div class="card-body">
            <div class="hc-chart-wrap">
                <canvas id="chartMonthlyOrders" data-height="270" aria-label="Grafik garis tren pesanan per bulan 12 bulan terakhir"></canvas>
            </div>
        </div>
    </div>
@endsection

@push('scripts')
    <script src="{{ asset('js/admin-charts.js') }}"></script>
    <script>
        document.addEventListener('DOMContentLoaded', function () {
            if (!window.KlikBeresCharts) return;
            window.KlikBeresCharts.initDashboard({
                dailyCanvasId: 'chartDailyOrders',
                monthlyCanvasId: 'chartMonthlyOrders',
                categoryCanvasId: 'chartCategoryShare',
                categoryLegendId: 'legendCategoryShare',
                daily: @json($summary['daily_orders']),
                monthly: @json($summary['monthly_orders']),
                categories: @json($summary['category_breakdown'])
            });
        });
    </script>
@endpush
