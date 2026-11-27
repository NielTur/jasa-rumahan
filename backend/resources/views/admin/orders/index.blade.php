@extends('layouts.admin')

@section('title', 'Pesanan')

@section('content')
    <div class="hc-page-head">
        <div>
            <h1 class="hc-page-title">Pesanan</h1>
            <p class="hc-page-subtitle">Pantau seluruh transaksi pesanan customer, jadwal layanan, dan progres mitra.</p>
        </div>
    </div>

    <div class="hc-filter-card">
        <form method="GET" action="{{ route('admin.orders.index') }}" class="row g-2 align-items-center">
            <div class="col-md-3">
                <select name="status" class="form-select">
                    <option value="">Semua status</option>
                    @foreach (array_keys(\App\Support\OrderStatus::TRANSITIONS) as $s)
                        <option value="{{ $s }}" @selected(($filters['status'] ?? '') === $s)>{{ \App\Support\OrderStatus::label($s) }}</option>
                    @endforeach
                </select>
            </div>
            <div class="col-md-6">
                <input type="text" name="q" value="{{ $filters['q'] ?? '' }}" class="form-control"
                    placeholder="Cari kode, nama, atau telepon customer">
            </div>
            <div class="col-md-3 d-flex gap-2">
                <button type="submit" class="btn btn-primary flex-grow-1">Cari</button>
                <a href="{{ route('admin.orders.index') }}" class="btn btn-outline-secondary">Reset</a>
            </div>
        </form>
    </div>

    <div class="card">
        <div class="table-responsive">
            <table class="table table-hover align-middle mb-0">
                <thead>
                    <tr>
                        <th>Kode</th>
                        <th>Customer</th>
                        <th>Jasa</th>
                        <th>Jadwal</th>
                        <th>Mitra</th>
                        <th class="text-end">Total</th>
                        <th>Status</th>
                        <th>Dibuat</th>
                    </tr>
                </thead>
                <tbody>
                    @forelse ($orders as $o)
                        <tr>
                            <td>
                                <a href="{{ route('admin.orders.show', ['id' => $o->id]) }}" class="hc-code-link">
                                    {{ $o->order_code }}
                                </a>
                            </td>
                            <td>
                                <div class="fw-semibold">{{ $o->customer_name }}</div>
                                <div class="hc-mono small" style="color: var(--hc-muted);">{{ $o->customer_phone }}</div>
                            </td>
                            <td class="fw-medium">{{ $o->service->service_name }}</td>
                            <td class="hc-mono small">{{ $o->scheduled_at->format('d/m/Y H:i') }}</td>
                            <td>{{ $o->mitra?->user->full_name ?? '-' }}</td>
                            <td class="text-end hc-mono fw-bold" style="color: var(--hc-forest);">
                                Rp {{ number_format($o->total_price, 0, ',', '.') }}
                            </td>
                            <td>@include('admin.partials.order-badge', ['status' => $o->order_status])</td>
                            <td class="hc-mono small" style="color: var(--hc-muted);">{{ $o->created_at->format('d/m/Y H:i') }}</td>
                        </tr>
                    @empty
                        <tr>
                            <td colspan="8" class="text-center py-5" style="color: var(--hc-muted);">
                                Tidak ada pesanan yang cocok.
                            </td>
                        </tr>
                    @endforelse
                </tbody>
            </table>
        </div>
    </div>

    <div class="mt-3">
        {{ $orders->links() }}
    </div>
@endsection
