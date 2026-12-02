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
                                @if (is_array($isi) && ($isi['type'] ?? null) === 'image')
                                    <td style="width: 84px;">
                                        @if (!empty($isi['url']))
                                            <img src="{{ $isi['url'] }}"
                                                alt="{{ $isi['alt'] ?? 'Foto' }}"
                                                class="hc-thumb-64"
                                                loading="lazy">
                                        @else
                                            <div class="hc-thumb-placeholder" title="Belum ada foto" aria-label="Belum ada foto">
                                                <svg width="20" height="20" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round">
                                                    <rect x="3" y="5" width="18" height="14" rx="2" />
                                                    <circle cx="9" cy="11" r="2" />
                                                    <path d="m21 15-4.5-4.5a2 2 0 0 0-2.8 0L7 17" />
                                                </svg>
                                            </div>
                                        @endif
                                    </td>
                                @elseif (is_array($isi) && ($isi['type'] ?? null) === 'price_summary')
                                    <td>
                                        @if (!empty($isi['empty']))
                                            <span class="hc-badge hc-badge-neutral">{{ $isi['text'] }}</span>
                                        @else
                                            <div class="hc-mono fw-semibold small" style="color: var(--hc-forest);">
                                                {{ $isi['text'] }}
                                            </div>
                                            @if (!empty($isi['sub']))
                                                <div class="small" style="color: var(--hc-muted); font-size: 0.74rem;">
                                                    {{ $isi['sub'] }}
                                                </div>
                                            @endif
                                        @endif
                                    </td>
                                @else
                                    @php
                                        $teks = (string) $isi;
                                        $isFirstText = $idx === 0 || ($idx === 1 && is_array($row['cells'][0] ?? null) && ($row['cells'][0]['type'] ?? null) === 'image');
                                    @endphp
                                    <td class="{{ $isFirstText ? 'fw-semibold' : '' }} {{ str_starts_with($teks, 'Rp ') ? 'hc-mono fw-semibold' : '' }}">
                                        {{ $teks }}
                                    </td>
                                @endif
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

                                    @if (Route::has($routeBase . '.destroy'))
                                        <form method="POST" action="{{ route($routeBase . '.destroy', ['id' => $row['id']]) }}"
                                            class="d-inline"
                                            onsubmit="return confirm('Yakin ingin menghapus data ini secara permanen?');">
                                            @csrf
                                            @method('DELETE')
                                            <button type="submit" class="btn btn-outline-danger btn-sm">Hapus</button>
                                        </form>
                                    @endif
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
