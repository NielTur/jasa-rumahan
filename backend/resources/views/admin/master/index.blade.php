@extends('layouts.admin')

@section('title', $title)

@section('content')
    <div class="hc-page-head">
        <div>
            <h1 class="hc-page-title">{{ $title }}</h1>
            <p class="hc-page-subtitle">Kelola data master yang tampil pada aplikasi Customer dan Mitra.</p>
        </div>
        <a href="{{ route($routeBase . '.create') }}" class="btn btn-primary">+ Tambah</a>
    </div>

    <div class="card">
        <div class="table-responsive">
            <table class="table table-hover align-middle mb-0">
                <thead>
                    <tr>
                        <th style="width: 60px;">#</th>
                        @foreach ($headers as $judul)
                            <th>{{ $judul }}</th>
                        @endforeach
                        <th>Status</th>
                        <th class="text-end">Aksi</th>
                    </tr>
                </thead>
                <tbody>
                    @forelse ($rows as $row)
                        <tr class="{{ $row['active'] ? '' : 'hc-row-inactive' }}">
                            <td class="hc-mono small" style="color: var(--hc-muted);">{{ $row['id'] }}</td>
                            @foreach ($row['cells'] as $idx => $isi)
                                <td class="{{ $idx === 0 ? 'fw-semibold' : '' }} {{ str_starts_with((string) $isi, 'Rp ') ? 'hc-mono fw-semibold' : '' }}">
                                    {{ $isi }}
                                </td>
                            @endforeach
                            <td>
                                @if ($row['active'])
                                    <span class="hc-badge hc-badge-success">Aktif</span>
                                @else
                                    <span class="hc-badge hc-badge-neutral">Nonaktif</span>
                                @endif
                            </td>
                            <td class="text-end">
                                <div class="d-inline-flex gap-1 justify-content-end">
                                    <a href="{{ route($routeBase . '.edit', ['id' => $row['id']]) }}"
                                        class="btn btn-outline-primary btn-sm">Edit</a>

                                    <form method="POST" action="{{ route($routeBase . '.toggle', ['id' => $row['id']]) }}"
                                        class="d-inline"
                                        onsubmit="return confirm('{{ $row['active'] ? 'Nonaktifkan' : 'Aktifkan' }} data ini?');">
                                        @csrf
                                        @method('PATCH')
                                        @if ($row['active'])
                                            <button type="submit" class="btn btn-outline-warning btn-sm">Nonaktifkan</button>
                                        @else
                                            <button type="submit" class="btn btn-outline-success btn-sm">Aktifkan</button>
                                        @endif
                                    </form>
                                </div>
                            </td>
                        </tr>
                    @empty
                        <tr>
                            <td colspan="{{ count($headers) + 3 }}" class="text-center py-5" style="color: var(--hc-muted);">
                                Belum ada data.
                            </td>
                        </tr>
                    @endforelse
                </tbody>
            </table>
        </div>
    </div>

    <div class="mt-3">
        {{ $items->links() }}
    </div>
@endsection
