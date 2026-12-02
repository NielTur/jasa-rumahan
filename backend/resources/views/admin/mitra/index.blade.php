@extends('layouts.admin')

@section('title', 'Mitra')

@section('content')
    @php
        $labelVerif = ['pending' => 'Menunggu', 'approved' => 'Disetujui', 'rejected' => 'Ditolak'];
        $warnaVerif = ['pending' => 'warning', 'approved' => 'success', 'rejected' => 'danger'];
        $labelAkun = ['active' => 'Aktif', 'inactive' => 'Nonaktif', 'suspended' => 'Suspended'];
    @endphp

    <div class="hc-page-head">
        <div>
            <h1 class="hc-page-title">Mitra</h1>
            <p class="hc-page-subtitle">Kelola persetujuan verifikasi mitra, foto profil, rating ulasan, wilayah layanan, dan ketersediaan aktif.</p>
        </div>
    </div>

    <div class="hc-filter-card">
        <form method="GET" action="{{ route('admin.mitra.index') }}" class="row g-2 align-items-center">
            <div class="col-md-3">
                <select name="status" class="form-select">
                    <option value="">Semua verifikasi</option>
                    @foreach ($labelVerif as $nilai => $label)
                        <option value="{{ $nilai }}" @selected(($filters['status'] ?? '') === $nilai)>{{ $label }}</option>
                    @endforeach
                </select>
            </div>
            <div class="col-md-6">
                <input type="text" name="q" value="{{ $filters['q'] ?? '' }}" class="form-control"
                    placeholder="Cari nama atau telepon">
            </div>
            <div class="col-md-3 d-flex gap-2">
                <button type="submit" class="btn btn-primary flex-grow-1">Cari</button>
                <a href="{{ route('admin.mitra.index') }}" class="btn btn-outline-secondary">Reset</a>
            </div>
        </form>
    </div>

    <div class="card">
        <div class="table-responsive">
            <table class="table table-hover align-middle mb-0">
                <thead>
                    <tr>
                        <th style="width: 60px;">#</th>
                        <th>Nama</th>
                        <th>Telepon</th>
                        <th>Wilayah</th>
                        <th>Rating</th>
                        <th class="text-center">Jasa aktif</th>
                        <th class="text-center">Pesanan</th>
                        <th>Tersedia</th>
                        <th>Verifikasi</th>
                        <th>Akun</th>
                        <th class="text-end">Aksi</th>
                    </tr>
                </thead>
                <tbody>
                    @forelse ($mitras as $m)
                        @php
                            $namaParts = preg_split('/\s+/', trim($m->user->full_name ?? 'M'));
                            $inisial = strtoupper(substr($namaParts[0] ?? 'M', 0, 1) . (isset($namaParts[1]) ? substr($namaParts[1], 0, 1) : ''));
                            $photoUrl = $m->photoUrl();
                            $totalReviews = (int) ($m->total_reviews ?? 0);
                            $avgRating = $totalReviews > 0 && $m->average_rating !== null
                                ? number_format((float) $m->average_rating, 1)
                                : null;
                        @endphp
                        <tr>
                            <td class="hc-mono small" style="color: var(--hc-muted);">{{ $m->id }}</td>
                            <td>
                                <div class="d-flex align-items-center gap-2">
                                    @if ($photoUrl)
                                        <img src="{{ $photoUrl }}" alt="Foto {{ $m->user->full_name }}"
                                            class="hc-mitra-avatar" loading="lazy">
                                    @else
                                        <span class="hc-mitra-avatar-fallback" aria-hidden="true">{{ $inisial }}</span>
                                    @endif
                                    <span class="fw-semibold">{{ $m->user->full_name }}</span>
                                </div>
                            </td>
                            <td class="hc-mono small">{{ $m->user->phone }}</td>
                            <td>{{ $m->service_area ?? '-' }}</td>
                            <td class="text-nowrap">
                                @if ($avgRating !== null)
                                    <span class="hc-rating-pill hc-mono">
                                        <span class="hc-rating-star" aria-hidden="true">&#9733;</span>
                                        <span>{{ $avgRating }}</span>
                                        <span class="hc-rating-count">({{ $totalReviews }})</span>
                                    </span>
                                @else
                                    <span class="hc-mono small" style="color: var(--hc-muted);">-</span>
                                @endif
                            </td>
                            <td class="text-center hc-mono fw-semibold">{{ $m->active_services_count }}</td>
                            <td class="text-center hc-mono fw-semibold">{{ $m->orders_count }}</td>
                            <td>
                                @if ($m->is_available)
                                    <span class="hc-badge hc-badge-success">Ya</span>
                                @else
                                    <span class="hc-badge hc-badge-neutral">Tidak</span>
                                @endif
                            </td>
                            <td>
                                <span class="hc-badge hc-badge-{{ $warnaVerif[$m->verification_status] ?? 'neutral' }}">
                                    {{ $labelVerif[$m->verification_status] ?? $m->verification_status }}
                                </span>
                            </td>
                            <td class="small">{{ $labelAkun[$m->user->account_status] ?? $m->user->account_status }}</td>
                            <td class="text-end">
                                <div class="d-inline-flex gap-1 justify-content-end">
                                    @if ($m->verification_status !== 'approved')
                                        <form method="POST" action="{{ route('admin.mitra.verification', ['id' => $m->id]) }}"
                                            class="d-inline" onsubmit="return confirm('Setujui mitra ini?');">
                                            @csrf
                                            @method('PATCH')
                                            <input type="hidden" name="verification_status" value="approved">
                                            <button type="submit" class="btn btn-outline-success btn-sm">Setujui</button>
                                        </form>
                                    @endif
                                    @if ($m->verification_status !== 'rejected')
                                        <form method="POST" action="{{ route('admin.mitra.verification', ['id' => $m->id]) }}"
                                            class="d-inline"
                                            onsubmit="return confirm('{{ $m->verification_status === 'approved' ? 'Cabut persetujuan mitra ini? Ia tidak akan ditawari pesanan baru.' : 'Tolak mitra ini?' }}');">
                                            @csrf
                                            @method('PATCH')
                                            <input type="hidden" name="verification_status" value="rejected">
                                            <button type="submit" class="btn btn-outline-danger btn-sm">
                                                {{ $m->verification_status === 'approved' ? 'Cabut' : 'Tolak' }}
                                            </button>
                                        </form>
                                    @endif
                                </div>
                            </td>
                        </tr>
                    @empty
                        <tr>
                            <td colspan="11" class="text-center py-5" style="color: var(--hc-muted);">
                                Tidak ada mitra yang cocok.
                            </td>
                        </tr>
                    @endforelse
                </tbody>
            </table>
        </div>
    </div>

    <div class="mt-3">
        {{ $mitras->links() }}
    </div>
@endsection
