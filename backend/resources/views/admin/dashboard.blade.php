@extends('layouts.admin')

@section('title', 'Dashboard')

@section('content')
    <div class="hc-hero-banner">
        <div class="d-flex flex-wrap justify-content-between align-items-end gap-3 position-relative" style="z-index: 1;">
            <div>
                <span class="hc-hero-pill mb-2">
                    <span style="width: 7px; height: 7px; border-radius: 50%; background: #52B788;"></span>
                    Pantauan Langsung &middot; WIB
                </span>
                <h1 class="h3 fw-bold mb-1 text-white" style="letter-spacing: -0.02em;">Dashboard</h1>
                <p class="mb-0 small" style="color: rgba(216, 243, 220, 0.88);">
                    Ringkasan operasional pesanan, verifikasi mitra, dan status pembayaran HomeCare.
                </p>
            </div>
            <div class="d-flex flex-wrap gap-2">
                @if (Route::has('admin.orders.index'))
                    <a href="{{ route('admin.orders.index') }}" class="btn btn-sm fw-bold"
                        style="background: #52B788; color: #1B4332; border: none;">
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
        <div class="col-6 col-lg-3">
            <div class="hc-kpi-card">
                <div class="hc-kpi-icon" aria-hidden="true">
                    <svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M4 2v20l2-1 2 1 2-1 2 1 2-1 2 1 2-1 2 1V2l-2 1-2-1-2 1-2-1-2 1-2-1-2 1Z"/><path d="M8 7h8"/><path d="M8 11h8"/></svg>
                </div>
                <div class="hc-kpi-label">Total pesanan</div>
                <div class="hc-kpi-value hc-mono">{{ $summary['total_orders'] }}</div>
            </div>
        </div>
        <div class="col-6 col-lg-3">
            <div class="hc-kpi-card">
                <div class="hc-kpi-icon" aria-hidden="true">
                    <svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><circle cx="12" cy="12" r="9"/><polyline points="12 7 12 12 15 15"/></svg>
                </div>
                <div class="hc-kpi-label">Sedang berjalan</div>
                <div class="hc-kpi-value hc-mono">{{ $summary['active_orders'] }}</div>
            </div>
        </div>
        <div class="col-6 col-lg-3">
            <div class="hc-kpi-card">
                <div class="hc-kpi-icon" aria-hidden="true">
                    <svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M12 5v14"/><path d="M5 12h14"/></svg>
                </div>
                <div class="hc-kpi-label">Dibuat hari ini</div>
                <div class="hc-kpi-value hc-mono">{{ $summary['created_today'] }}</div>
            </div>
        </div>
        <div class="col-6 col-lg-3">
            <div class="hc-kpi-card">
                <div class="hc-kpi-icon" aria-hidden="true">
                    <svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><rect x="3" y="4" width="18" height="18" rx="2"/><line x1="16" y1="2" x2="16" y2="6"/><line x1="8" y1="2" x2="8" y2="6"/><line x1="3" y1="10" x2="21" y2="10"/></svg>
                </div>
                <div class="hc-kpi-label">Dijadwalkan hari ini</div>
                <div class="hc-kpi-value hc-mono">{{ $summary['scheduled_today'] }}</div>
            </div>
        </div>
    </div>

    <div class="row g-3 mb-4">
        <div class="col-md-6">
            <div class="hc-attention-card {{ $summary['refund_pending_count'] > 0 ? 'is-alert' : '' }}">
                <div class="d-flex justify-content-between align-items-start gap-2 mb-2">
                    <div class="hc-kpi-label mb-0">Refund menunggu diproses</div>
                    @if ($summary['refund_pending_count'] > 0)
                        <span class="hc-badge hc-badge-warning">Perlu Tindakan</span>
                    @else
                        <span class="hc-badge hc-badge-success">Terkendali</span>
                    @endif
                </div>
                <div class="d-flex align-items-baseline gap-3 mb-2">
                    <div class="hc-kpi-value hc-mono">{{ $summary['refund_pending_count'] }}</div>
                    <div class="hc-mono fw-semibold small" style="color: var(--hc-muted);">
                        Rp {{ number_format($summary['refund_pending_amount'], 0, ',', '.') }}
                    </div>
                </div>
                @if (Route::has('admin.payments.index'))
                    <a href="{{ route('admin.payments.index', ['status' => 'refund_pending']) }}"
                        class="small fw-semibold text-decoration-none">
                        Lihat pembayaran &rarr;
                    </a>
                @endif
            </div>
        </div>
        <div class="col-md-6">
            <div class="hc-attention-card {{ $summary['mitra_pending'] > 0 ? 'is-alert' : '' }}">
                <div class="d-flex justify-content-between align-items-start gap-2 mb-2">
                    <div class="hc-kpi-label mb-0">Mitra menunggu persetujuan</div>
                    @if ($summary['mitra_pending'] > 0)
                        <span class="hc-badge hc-badge-warning">Menunggu Verifikasi</span>
                    @else
                        <span class="hc-badge hc-badge-success">Semua Terverifikasi</span>
                    @endif
                </div>
                <div class="hc-kpi-value hc-mono mb-2">{{ $summary['mitra_pending'] }}</div>
                @if (Route::has('admin.mitra.index'))
                    <a href="{{ route('admin.mitra.index', ['status' => 'pending']) }}"
                        class="small fw-semibold text-decoration-none">
                        Lihat mitra &rarr;
                    </a>
                @endif
            </div>
        </div>
    </div>

    @php
        $maxStatusTotal = max(1, (int) $summary['total_orders']);
    @endphp

    <div class="card">
        <div class="card-header d-flex justify-content-between align-items-center">
            <span>Pesanan per status</span>
            <span class="small fw-semibold hc-mono" style="color: var(--hc-muted);">
                Total: {{ $summary['total_orders'] }}
            </span>
        </div>
        <div class="table-responsive">
            <table class="table table-hover align-middle mb-0">
                <thead>
                    <tr>
                        <th>Status Pesanan</th>
                        <th style="width: 45%;">Distribusi</th>
                        <th class="text-end" style="width: 110px;">Jumlah</th>
                    </tr>
                </thead>
                <tbody>
                    @foreach ($summary['status_counts'] as $baris)
                        @php
                            $pct = $summary['total_orders'] > 0
                                ? round(($baris['total'] / $maxStatusTotal) * 100)
                                : 0;
                        @endphp
                        <tr>
                            <td class="fw-semibold">{{ $baris['label'] }}</td>
                            <td>
                                <div class="hc-progress">
                                    <div class="hc-progress-bar" style="width: {{ $pct }}%;"></div>
                                </div>
                            </td>
                            <td class="text-end hc-mono fw-bold" style="color: var(--hc-forest);">
                                {{ $baris['total'] }}
                            </td>
                        </tr>
                    @endforeach
                </tbody>
            </table>
        </div>
    </div>
@endsection
