@extends('layouts.admin')

@section('title', 'Akun')

@section('content')
    @php
        $labelRole = ['customer' => 'Customer', 'mitra' => 'Mitra', 'admin' => 'Admin'];
        $labelStatus = ['active' => 'Aktif', 'inactive' => 'Nonaktif', 'suspended' => 'Suspended'];
        $warnaStatus = ['active' => 'success', 'inactive' => 'neutral', 'suspended' => 'danger'];
    @endphp

    <div class="hc-page-head">
        <div>
            <h1 class="hc-page-title">Akun</h1>
            <p class="hc-page-subtitle">Daftar akun customer, mitra, dan administrator terdaftar.</p>
        </div>
    </div>

    <div class="hc-filter-card">
        <form method="GET" action="{{ route('admin.users.index') }}" class="row g-2 align-items-center">
            <div class="col-md-3">
                <select name="role" class="form-select">
                    <option value="">Semua role</option>
                    @foreach ($labelRole as $nilai => $label)
                        <option value="{{ $nilai }}" @selected(($filters['role'] ?? '') === $nilai)>{{ $label }}</option>
                    @endforeach
                </select>
            </div>
            <div class="col-md-3">
                <select name="status" class="form-select">
                    <option value="">Semua status</option>
                    @foreach ($labelStatus as $nilai => $label)
                        <option value="{{ $nilai }}" @selected(($filters['status'] ?? '') === $nilai)>{{ $label }}</option>
                    @endforeach
                </select>
            </div>
            <div class="col-md-3">
                <input type="text" name="q" value="{{ $filters['q'] ?? '' }}" class="form-control"
                    placeholder="Cari nama atau telepon">
            </div>
            <div class="col-md-3 d-flex gap-2">
                <button type="submit" class="btn btn-primary flex-grow-1">Cari</button>
                <a href="{{ route('admin.users.index') }}" class="btn btn-outline-secondary">Reset</a>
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
                        <th>Role</th>
                        <th>Status akun</th>
                        <th>Terdaftar</th>
                        <th class="text-end">Aksi</th>
                    </tr>
                </thead>
                <tbody>
                    @forelse ($users as $u)
                        <tr class="{{ $u->account_status === 'active' ? '' : 'hc-row-inactive' }}">
                            <td class="hc-mono small" style="color: var(--hc-muted);">{{ $u->id }}</td>
                            <td class="fw-semibold">{{ $u->full_name }}</td>
                            <td class="hc-mono small">{{ $u->phone }}</td>
                            <td>
                                <span class="hc-badge hc-badge-{{ $u->role === 'admin' ? 'info' : ($u->role === 'mitra' ? 'primary' : 'neutral') }}">
                                    {{ $labelRole[$u->role] ?? $u->role }}
                                </span>
                            </td>
                            <td>
                                <span class="hc-badge hc-badge-{{ $warnaStatus[$u->account_status] ?? 'neutral' }}">
                                    {{ $labelStatus[$u->account_status] ?? $u->account_status }}
                                </span>
                            </td>
                            <td class="hc-mono small" style="color: var(--hc-muted);">{{ $u->created_at->format('d/m/Y H:i') }}</td>
                            <td class="text-end">
                                @if ($u->role === 'admin')
                                    <span class="small" style="color: var(--hc-muted);">-</span>
                                @else
                                    <div class="d-inline-flex gap-1 justify-content-end">
                                        @if ($u->account_status === 'active')
                                            <form method="POST" action="{{ route('admin.users.status', ['id' => $u->id]) }}"
                                                class="d-inline"
                                                onsubmit="return confirm('Suspend akun ini? Pengguna akan dikeluarkan dan tidak bisa masuk lagi.');">
                                                @csrf
                                                @method('PATCH')
                                                <input type="hidden" name="status" value="suspended">
                                                <button type="submit" class="btn btn-outline-warning btn-sm">Suspend</button>
                                            </form>
                                        @else
                                            <form method="POST" action="{{ route('admin.users.status', ['id' => $u->id]) }}"
                                                class="d-inline" onsubmit="return confirm('Aktifkan akun ini?');">
                                                @csrf
                                                @method('PATCH')
                                                <input type="hidden" name="status" value="active">
                                                <button type="submit" class="btn btn-outline-success btn-sm">Aktifkan</button>
                                            </form>
                                        @endif

                                        <form method="POST" action="{{ route('admin.users.destroy', ['id' => $u->id]) }}"
                                            class="d-inline"
                                            onsubmit="return confirm('Hapus akun {{ addslashes($u->full_name) }} secara permanen?');">
                                            @csrf
                                            @method('DELETE')
                                            <button type="submit" class="btn btn-outline-danger btn-sm">Hapus</button>
                                        </form>
                                    </div>
                                @endif
                            </td>
                        </tr>
                    @empty
                        <tr>
                            <td colspan="7" class="text-center py-5" style="color: var(--hc-muted);">
                                Tidak ada akun yang cocok.
                            </td>
                        </tr>
                    @endforelse
                </tbody>
            </table>
        </div>
    </div>

    <div class="mt-3">
        {{ $users->links() }}
    </div>
@endsection
