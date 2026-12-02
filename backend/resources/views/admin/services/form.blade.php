@extends('layouts.admin')

@section('title', ($row ? 'Ubah ' : 'Tambah ') . $title)

@section('content')
    <div class="hc-page-head">
        <div>
            <a href="{{ route($routeBase . '.index') }}" class="small fw-semibold text-decoration-none d-inline-block mb-1">
                &larr; Kembali ke {{ $title }}
            </a>
            <h1 class="hc-page-title">{{ $row ? 'Ubah' : 'Tambah' }} {{ $title }}</h1>
            <p class="hc-page-subtitle">Atur detail layanan sekaligus tarif per ukuran properti dalam satu halaman.</p>
        </div>
    </div>

    <form method="POST"
        action="{{ $row ? route($routeBase . '.update', ['id' => $row->id]) : route($routeBase . '.store') }}">
        @csrf
        @if ($row)
            @method('PUT')
        @endif

        <div class="row g-4">
            <div class="col-lg-6">
                <div class="card h-100">
                    <div class="card-header">Informasi Jasa</div>
                    <div class="card-body p-4">
                        <div class="mb-3">
                            <label for="category_id" class="form-label">
                                Kategori <span class="text-danger">*</span>
                            </label>
                            @php
                                $selectedCategory = old('category_id', $row?->category_id);
                            @endphp
                            <select id="category_id" name="category_id"
                                class="form-select @error('category_id') is-invalid @enderror" required>
                                <option value="">-- Pilih Kategori --</option>
                                @foreach ($categories as $catId => $catLabel)
                                    <option value="{{ $catId }}" @selected((string) $selectedCategory === (string) $catId)>
                                        {{ $catLabel }}
                                    </option>
                                @endforeach
                            </select>
                            @error('category_id')
                                <div class="invalid-feedback">{{ $message }}</div>
                            @enderror
                        </div>

                        <div class="mb-3">
                            <label for="service_name" class="form-label">
                                Nama jasa <span class="text-danger">*</span>
                            </label>
                            <input type="text" id="service_name" name="service_name"
                                value="{{ old('service_name', $row?->service_name) }}"
                                class="form-control @error('service_name') is-invalid @enderror"
                                placeholder="Contoh: Bersih Rumah Menyeluruh" required>
                            @error('service_name')
                                <div class="invalid-feedback">{{ $message }}</div>
                            @enderror
                        </div>

                        <div class="mb-3">
                            <label for="description" class="form-label">Deskripsi</label>
                            <textarea id="description" name="description" rows="4"
                                class="form-control @error('description') is-invalid @enderror"
                                placeholder="Jelaskan cakupan pekerjaan jasa ini...">{{ old('description', $row?->description) }}</textarea>
                            @error('description')
                                <div class="invalid-feedback">{{ $message }}</div>
                            @enderror
                        </div>

                        <div class="mb-0">
                            <label for="duration_minutes" class="form-label">Durasi (menit)</label>
                            <input type="number" id="duration_minutes" name="duration_minutes" step="1"
                                value="{{ old('duration_minutes', $row?->duration_minutes) }}"
                                class="form-control hc-mono @error('duration_minutes') is-invalid @enderror"
                                placeholder="120">
                            <div class="form-text">Boleh dikosongkan (dianggap 120 menit). Isi antara 15 sampai 480 menit.</div>
                            @error('duration_minutes')
                                <div class="invalid-feedback">{{ $message }}</div>
                            @enderror
                        </div>
                    </div>
                </div>
            </div>

            <div class="col-lg-6">
                <div class="card h-100">
                    <div class="card-header d-flex justify-content-between align-items-center">
                        <span>Harga per Ukuran Properti</span>
                        <span class="hc-badge hc-badge-success">Rupiah (Rp)</span>
                    </div>
                    <div class="card-body p-4">
                        <p class="small mb-3" style="color: var(--hc-muted);">
                            Isi tarif dalam Rupiah untuk setiap ukuran properti yang dilayani. Kosongkan jika jasa tidak tersedia untuk ukuran tersebut.
                        </p>

                        @forelse ($propertyTypes as $type)
                            <div class="hc-price-group mb-3">
                                <div class="hc-price-group-title">{{ $type->type_name }}</div>
                                <div class="d-flex flex-column gap-2">
                                    @foreach ($type->sizes as $size)
                                        @php
                                            $fieldKey = "prices.{$size->id}";
                                            $val = old($fieldKey, $existingPrices[$size->id] ?? '');
                                            $areaText = ($size->min_area !== null || $size->max_area !== null)
                                                ? rtrim(rtrim(number_format((float) ($size->min_area ?? 0), 2, '.', ''), '0'), '.')
                                                    . '–'
                                                    . rtrim(rtrim(number_format((float) ($size->max_area ?? 0), 2, '.', ''), '0'), '.')
                                                    . ' m²'
                                                : null;
                                        @endphp
                                        <div class="row g-2 align-items-center">
                                            <div class="col-sm-6">
                                                <label for="price-{{ $size->id }}" class="fw-semibold small mb-0 d-block" style="color: var(--hc-ink);">
                                                    {{ $size->size_name }}
                                                </label>
                                                @if ($areaText)
                                                    <span class="small" style="color: var(--hc-muted); font-size: 0.74rem;">
                                                        Luas {{ $areaText }}
                                                    </span>
                                                @endif
                                            </div>
                                            <div class="col-sm-6">
                                                <div class="input-group input-group-sm">
                                                    <span class="input-group-text hc-mono fw-semibold"
                                                        style="background: var(--hc-sand); border-color: var(--hc-border); color: var(--hc-forest);">Rp</span>
                                                    <input type="number"
                                                        id="price-{{ $size->id }}"
                                                        name="prices[{{ $size->id }}]"
                                                        value="{{ $val }}"
                                                        min="1" max="100000000" step="1"
                                                        placeholder="Tidak tersedia"
                                                        class="form-control hc-mono @error($fieldKey) is-invalid @enderror">
                                                </div>
                                                @error($fieldKey)
                                                    <div class="text-danger small mt-1">{{ $message }}</div>
                                                @enderror
                                            </div>
                                        </div>
                                    @endforeach
                                </div>
                            </div>
                        @empty
                            <div class="text-center py-4 small" style="color: var(--hc-muted);">
                                Belum ada ukuran properti aktif. Tambahkan terlebih dahulu di menu <strong>Ukuran Properti</strong>.
                            </div>
                        @endforelse
                    </div>
                </div>
            </div>
        </div>

        <div class="d-flex gap-2 mt-4">
            <button type="submit" class="btn btn-primary px-4">Simpan Jasa &amp; Harga</button>
            <a href="{{ route($routeBase . '.index') }}" class="btn btn-outline-secondary">Batal</a>
        </div>
    </form>
@endsection
