@extends('layouts.admin')

@section('title', ($row ? 'Ubah ' : 'Tambah ') . $title)

@section('content')
    <div class="hc-page-head">
        <div>
            <a href="{{ route($routeBase . '.index') }}" class="small fw-semibold text-decoration-none d-inline-block mb-1">
                &larr; Kembali ke {{ $title }}
            </a>
            <h1 class="hc-page-title">{{ $row ? 'Ubah' : 'Tambah' }} {{ $title }}</h1>
        </div>
    </div>

    <div class="card" style="max-width: 680px;">
        <div class="card-body p-4">
            <form method="POST"
                action="{{ $row ? route($routeBase . '.update', ['id' => $row->id]) : route($routeBase . '.store') }}"
                @if (!empty($hasUpload)) enctype="multipart/form-data" @endif>
                @csrf
                @if ($row)
                    @method('PUT')
                @endif

                @foreach ($fields as $f)
                    @php
                        $nama = $f['name'];
                        $nilai = old($nama, $row ? ($row->{$nama} ?? null) : null);
                        $merah = $errors->has($nama) ? ' is-invalid' : '';
                    @endphp

                    <div class="mb-3">
                        <label for="{{ $nama }}" class="form-label">
                            {{ $f['label'] }}@if (!empty($f['required'])) <span class="text-danger">*</span>@endif
                        </label>

                        @if ($f['type'] === 'textarea')
                            <textarea id="{{ $nama }}" name="{{ $nama }}" rows="3"
                                class="form-control{{ $merah }}">{{ $nilai }}</textarea>
                        @elseif ($f['type'] === 'select')
                            <select id="{{ $nama }}" name="{{ $nama }}" class="form-select{{ $merah }}">
                                <option value="">-- Pilih --</option>
                                @foreach ($f['options'] as $nilaiOpsi => $labelOpsi)
                                    <option value="{{ $nilaiOpsi }}" @selected((string) $nilai === (string) $nilaiOpsi)>{{ $labelOpsi }}</option>
                                @endforeach
                            </select>
                        @elseif ($f['type'] === 'image')
                            @php
                                $currentUrl = $f['current_url'] ?? null;
                                $hasPhoto = !empty($f['has_photo']);
                            @endphp
                            <div class="hc-upload-preview-wrap mb-2">
                                <img id="preview-{{ $nama }}"
                                    src="{{ $currentUrl ?? '' }}"
                                    alt="Preview {{ $f['label'] }}"
                                    class="hc-upload-preview {{ $currentUrl ? '' : 'd-none' }}">
                                <div id="placeholder-{{ $nama }}"
                                    class="hc-upload-placeholder {{ $currentUrl ? 'd-none' : '' }}">
                                    <svg width="24" height="24" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round">
                                        <rect x="3" y="5" width="18" height="14" rx="2" />
                                        <circle cx="9" cy="11" r="2" />
                                        <path d="m21 15-4.5-4.5a2 2 0 0 0-2.8 0L7 17" />
                                    </svg>
                                    <span class="small">Belum ada foto dipilih</span>
                                </div>
                            </div>

                            <input type="file" id="{{ $nama }}" name="{{ $nama }}"
                                accept="image/jpeg,image/png,image/webp,image/*"
                                class="form-control{{ $merah }}"
                                data-preview-target="preview-{{ $nama }}"
                                data-placeholder-target="placeholder-{{ $nama }}">

                            @if ($row && $hasPhoto)
                                <div class="form-check mt-2">
                                    <input class="form-check-input" type="checkbox" value="1"
                                        id="remove_{{ $nama }}" name="remove_photo"
                                        @checked(old('remove_photo'))>
                                    <label class="form-check-label small" for="remove_{{ $nama }}">
                                        Hapus foto saat ini (jika tidak mengunggah foto baru)
                                    </label>
                                </div>
                            @endif
                        @else
                            <input type="{{ $f['type'] }}" id="{{ $nama }}" name="{{ $nama }}" value="{{ $nilai }}"
                                @if ($f['type'] === 'number') step="{{ $f['step'] ?? '1' }}" @endif
                                class="form-control{{ $f['type'] === 'number' ? ' hc-mono' : '' }}{{ $merah }}">
                        @endif

                        @if (!empty($f['help']))
                            <div class="form-text">{{ $f['help'] }}</div>
                        @endif
                    </div>
                @endforeach

                <div class="d-flex gap-2 pt-2">
                    <button type="submit" class="btn btn-primary px-4">Simpan</button>
                    <a href="{{ route($routeBase . '.index') }}" class="btn btn-outline-secondary">Batal</a>
                </div>
            </form>
        </div>
    </div>
@endsection

@if (!empty($hasUpload))
    @push('scripts')
        <script>
            document.addEventListener('DOMContentLoaded', function () {
                document.querySelectorAll('input[type="file"][data-preview-target]').forEach(function (input) {
                    var img = document.getElementById(input.dataset.previewTarget);
                    var placeholder = document.getElementById(input.dataset.placeholderTarget);
                    if (!img) return;

                    var originalSrc = img.getAttribute('src') || '';
                    input.addEventListener('change', function () {
                        var file = input.files && input.files[0];
                        if (file) {
                            var reader = new FileReader();
                            reader.onload = function (ev) {
                                img.src = ev.target.result;
                                img.classList.remove('d-none');
                                if (placeholder) placeholder.classList.add('d-none');
                            };
                            reader.readAsDataURL(file);
                        } else if (originalSrc) {
                            img.src = originalSrc;
                            img.classList.remove('d-none');
                            if (placeholder) placeholder.classList.add('d-none');
                        } else {
                            img.src = '';
                            img.classList.add('d-none');
                            if (placeholder) placeholder.classList.remove('d-none');
                        }
                    });
                });
            });
        </script>
    @endpush
@endif
