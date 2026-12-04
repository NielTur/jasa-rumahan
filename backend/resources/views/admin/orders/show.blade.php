@extends('layouts.admin')

@section('title', 'Pesanan ' . $order->order_code)

@section('content')
    <div class="hc-page-head">
        <div>
            <a href="{{ route('admin.orders.index') }}" class="small fw-semibold text-decoration-none d-inline-block mb-1">
                &larr; Daftar pesanan
            </a>
            <div class="d-flex flex-wrap align-items-center gap-2">
                <h1 class="hc-page-title hc-mono">{{ $order->order_code }}</h1>
                @include('admin.partials.order-badge', ['status' => $order->order_status])
            </div>
        </div>

        @if ($order->order_status === \App\Support\OrderStatus::MITRA_COMPLETED)
            <form method="POST" action="{{ route('admin.orders.force-complete', ['id' => $order->id]) }}"
                onsubmit="return confirm('Tandai pesanan ini selesai tanpa menunggu konfirmasi customer?');">
                @csrf
                <button type="submit" class="btn btn-success fw-bold">Paksa selesai</button>
            </form>
        @endif
    </div>

    <div class="row g-3 mb-3">
        <div class="col-lg-6">
            <div class="card h-100">
                <div class="card-header">Pesanan</div>
                <div class="card-body">
                    <dl class="row hc-dl mb-0">
                        <dt class="col-sm-4">Jasa</dt>
                        <dd class="col-sm-8 fw-semibold">{{ $order->displayServiceName() }}</dd>
                        <dt class="col-sm-4">Ukuran</dt>
                        <dd class="col-sm-8">{{ $order->propertySize->size_name }}</dd>
                        <dt class="col-sm-4">Jadwal</dt>
                        <dd class="col-sm-8 hc-mono">
                            {{ $order->scheduled_at->format('d/m/Y H:i') }}
                            @if ($order->duration_minutes)
                                <span style="color: var(--hc-muted);">({{ $order->duration_minutes }} menit)</span>
                            @endif
                        </dd>
                        <dt class="col-sm-4">Dibuat</dt>
                        <dd class="col-sm-8 hc-mono">{{ $order->created_at->format('d/m/Y H:i') }}</dd>
                        @if ($order->completed_at)
                            <dt class="col-sm-4">Selesai</dt>
                            <dd class="col-sm-8 hc-mono">{{ $order->completed_at->format('d/m/Y H:i') }}</dd>
                        @endif
                        @if ($order->cancelled_at)
                            <dt class="col-sm-4">Dibatalkan</dt>
                            <dd class="col-sm-8">
                                <span class="hc-mono">{{ $order->cancelled_at->format('d/m/Y H:i') }}</span>
                                oleh {{ $order->cancelled_by ?? '-' }}
                                @if ($order->cancel_reason)
                                    <br><span class="small" style="color: var(--hc-muted);">{{ $order->cancel_reason }}</span>
                                @endif
                            </dd>
                        @endif
                    </dl>
                </div>
            </div>
        </div>

        <div class="col-lg-6">
            <div class="card h-100">
                <div class="card-header">Customer</div>
                <div class="card-body">
                    <dl class="row hc-dl mb-0">
                        <dt class="col-sm-4">Nama</dt>
                        <dd class="col-sm-8 fw-semibold">{{ $order->customer_name }}</dd>
                        <dt class="col-sm-4">Telepon</dt>
                        <dd class="col-sm-8 hc-mono">{{ $order->customer_phone }}</dd>
                        <dt class="col-sm-4">Akun</dt>
                        <dd class="col-sm-8">
                            @if ($order->customer_id)
                                <span class="hc-badge hc-badge-success">Terdaftar (ID {{ $order->customer_id }})</span>
                            @else
                                <span class="hc-badge hc-badge-neutral">Guest</span>
                            @endif
                        </dd>
                        <dt class="col-sm-4">Alamat</dt>
                        <dd class="col-sm-8">{{ $order->service_address }}</dd>
                        @if ($order->address_notes)
                            <dt class="col-sm-4">Catatan alamat</dt>
                            <dd class="col-sm-8">{{ $order->address_notes }}</dd>
                        @endif
                        @if ($order->customer_note)
                            <dt class="col-sm-4">Catatan</dt>
                            <dd class="col-sm-8">{{ $order->customer_note }}</dd>
                        @endif
                    </dl>
                </div>
            </div>
        </div>
    </div>

    <div class="row g-3 mb-3">
        <div class="col-lg-6">
            <div class="card h-100">
                <div class="card-header">Rincian harga</div>
                <table class="table align-middle mb-0">
                    <tbody>
                        @if ($order->orderServices->isNotEmpty())
                            @foreach ($order->orderServices as $svcLine)
                                <tr>
                                    <td>{{ $svcLine->service_name }} ({{ $order->propertySize->size_name }})</td>
                                    <td class="text-end hc-mono">Rp {{ number_format($svcLine->service_price, 0, ',', '.') }}</td>
                                </tr>
                            @endforeach
                        @else
                            <tr>
                                <td>{{ $order->service->service_name }} ({{ $order->propertySize->size_name }})</td>
                                <td class="text-end hc-mono">Rp {{ number_format($order->service_price, 0, ',', '.') }}</td>
                            </tr>
                        @endif
                        @foreach ($order->addons as $a)
                            <tr>
                                <td>{{ $a->addon_name }} &times; {{ $a->quantity }}</td>
                                <td class="text-end hc-mono">Rp {{ number_format($a->subtotal, 0, ',', '.') }}</td>
                            </tr>
                        @endforeach
                        <tr style="background: var(--hc-mint-soft);">
                            <td class="fw-bold" style="color: var(--hc-forest);">Total</td>
                            <td class="text-end hc-mono fw-bold" style="color: var(--hc-forest);">
                                Rp {{ number_format($order->total_price, 0, ',', '.') }}
                            </td>
                        </tr>
                    </tbody>
                </table>
            </div>
        </div>

        <div class="col-lg-6">
            <div class="card h-100">
                <div class="card-header">Mitra</div>
                <div class="card-body">
                    @if ($order->mitra)
                        <dl class="row hc-dl mb-0">
                            <dt class="col-sm-4">Nama</dt>
                            <dd class="col-sm-8 fw-semibold">{{ $order->mitra->user->full_name }}</dd>
                            <dt class="col-sm-4">Telepon</dt>
                            <dd class="col-sm-8 hc-mono">{{ $order->mitra->user->phone }}</dd>
                        </dl>
                    @else
                        <span class="small" style="color: var(--hc-muted);">Belum ada mitra yang menerima.</span>
                    @endif
                </div>
            </div>
        </div>
    </div>

    <div class="card mb-3">
        <div class="card-header">Pembayaran</div>
        <div class="table-responsive">
            <table class="table align-middle mb-0">
                <thead>
                    <tr>
                        <th>ID gateway</th>
                        <th>Metode</th>
                        <th class="text-end">Nominal</th>
                        <th>Status</th>
                        <th>Dibayar</th>
                        <th>Kedaluwarsa</th>
                        <th class="text-end">Refund</th>
                        <th class="text-end">Aksi</th>
                    </tr>
                </thead>
                <tbody>
                    @forelse ($order->payments->sortBy('id') as $p)
                        <tr>
                            <td class="hc-mono small fw-semibold">{{ $p->gateway_order_id }}</td>
                            <td>{{ $p->payment_method ?? '-' }}</td>
                            <td class="text-end hc-mono fw-semibold">Rp {{ number_format($p->amount, 0, ',', '.') }}</td>
                            <td>@include('admin.partials.payment-badge', ['status' => $p->payment_status])</td>
                            <td class="hc-mono small">{{ $p->paid_at?->format('d/m/Y H:i') ?? '-' }}</td>
                            <td class="hc-mono small" style="color: var(--hc-muted);">{{ $p->expired_at?->format('d/m/Y H:i') ?? '-' }}</td>
                            <td class="text-end hc-mono">{{ $p->refund_amount !== null ? 'Rp ' . number_format($p->refund_amount, 0, ',', '.') : '-' }}</td>
                            <td class="text-end">@include('admin.partials.refund-buttons', ['payment' => $p])</td>
                        </tr>
                    @empty
                        <tr>
                            <td colspan="8" class="text-center py-4" style="color: var(--hc-muted);">
                                Belum ada transaksi pembayaran.
                            </td>
                        </tr>
                    @endforelse
                </tbody>
            </table>
        </div>
    </div>

    @if ($order->mitra_id)
        @php
            $bisaKirimPengingat = in_array(
                $order->order_status,
                \App\Services\MitraReminderService::MANUAL_ALLOWED_STATUSES,
                true
            );
            $labelTipePengingat = [
                \App\Models\MitraNotification::TYPE_H1 => ['label' => 'H-1', 'badge' => 'info'],
                \App\Models\MitraNotification::TYPE_TODAY => ['label' => 'Hari-H 08:00', 'badge' => 'warning'],
                \App\Models\MitraNotification::TYPE_MANUAL => ['label' => 'Simulasi Admin', 'badge' => 'primary'],
            ];
        @endphp
        <div class="card mb-3">
            <div class="card-header d-flex justify-content-between align-items-center flex-wrap gap-2">
                <span>Pengingat Jadwal Mitra</span>
                @if ($bisaKirimPengingat)
                    <form method="POST" action="{{ route('admin.orders.send-reminder', ['id' => $order->id]) }}" class="m-0">
                        @csrf
                        <button type="submit" class="btn btn-primary btn-sm fw-semibold d-inline-flex align-items-center gap-1">
                            <svg width="14" height="14" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.2" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true">
                                <path d="M18 8A6 6 0 0 0 6 8c0 7-3 9-3 9h18s-3-2-3-9" />
                                <path d="M13.73 21a2 2 0 0 1-3.46 0" />
                            </svg>
                            Simulasi Kirim Pengingat ke Mitra
                        </button>
                    </form>
                @endif
            </div>
            <div class="card-body pb-2">
                <p class="small mb-3" style="color: var(--hc-muted);">
                    Sistem otomatis mengirim pengingat jadwal <strong>H-1</strong> dan <strong>Hari-H pukul 08:00 WIB</strong>
                    untuk pesanan terkonfirmasi. Admin juga dapat menekan tombol simulasi untuk menguji notifikasi langsung di MitraAPP.
                </p>
            </div>
            <div class="table-responsive">
                <table class="table align-middle mb-0">
                    <thead>
                        <tr>
                            <th>Tipe</th>
                            <th>Pesan Pengingat</th>
                            <th>Waktu Kirim</th>
                            <th>Status</th>
                        </tr>
                    </thead>
                    <tbody>
                        @forelse ($order->mitraNotifications as $notif)
                            @php
                                $metaTipe = $labelTipePengingat[$notif->type] ?? ['label' => $notif->type, 'badge' => 'neutral'];
                            @endphp
                            <tr>
                                <td>
                                    <span class="hc-badge hc-badge-{{ $metaTipe['badge'] }}">
                                        {{ $metaTipe['label'] }}
                                    </span>
                                </td>
                                <td>
                                    <div class="fw-semibold small">{{ $notif->title }}</div>
                                    <div class="small" style="color: var(--hc-muted);">{{ $notif->body }}</div>
                                </td>
                                <td class="hc-mono small text-nowrap">
                                    {{ $notif->created_at->timezone('Asia/Jakarta')->format('d/m/Y H:i') }} WIB
                                </td>
                                <td class="text-nowrap">
                                    @if ($notif->read_at)
                                        <span class="hc-badge hc-badge-success">Sudah dibaca</span>
                                        <div class="hc-mono mt-1" style="font-size: 0.72rem; color: var(--hc-muted);">
                                            {{ $notif->read_at->timezone('Asia/Jakarta')->format('d/m/Y H:i') }} WIB
                                        </div>
                                    @else
                                        <span class="hc-badge hc-badge-warning">Belum dibaca</span>
                                    @endif
                                </td>
                            </tr>
                        @empty
                            <tr>
                                <td colspan="4" class="text-center py-4 small" style="color: var(--hc-muted);">
                                    Belum ada pengingat jadwal yang dikirim untuk pesanan ini.
                                </td>
                            </tr>
                        @endforelse
                    </tbody>
                </table>
            </div>
        </div>
    @endif

    <div class="card">
        <div class="card-header d-flex justify-content-between align-items-center flex-wrap gap-2">
            <span>Bukti Foto Pekerjaan Mitra</span>
            @if ($order->completion_photo_path)
                <span class="hc-badge hc-badge-success">Sudah diunggah</span>
            @else
                <span class="hc-badge hc-badge-neutral">Belum diunggah</span>
            @endif
        </div>
        <div class="card-body">
            @if ($order->completion_photo_path)
                @php
                    $photoUrl = route('admin.orders.report-photo', ['id' => $order->id])
                        . '?v=' . substr(md5($order->completion_photo_path), 0, 12);
                @endphp
                <div class="row g-4 align-items-start">
                    <div class="col-md-5 col-lg-4">
                        <button type="button" class="hc-report-photo-btn p-0 border-0 bg-transparent w-100 text-start"
                            data-bs-toggle="modal" data-bs-target="#modalBuktiFoto" title="Klik untuk perbesar foto">
                            <img src="{{ $photoUrl }}"
                                alt="Bukti foto pekerjaan pesanan {{ $order->order_code }}"
                                class="img-fluid rounded-3 border w-100"
                                style="max-height: 280px; object-fit: cover; cursor: zoom-in;">
                        </button>
                        <div class="d-flex flex-wrap gap-2 mt-2">
                            <button type="button" class="btn btn-outline-primary btn-sm"
                                data-bs-toggle="modal" data-bs-target="#modalBuktiFoto">
                                Perbesar Foto
                            </button>
                            <a href="{{ $photoUrl }}" target="_blank" rel="noopener"
                                class="btn btn-outline-secondary btn-sm">
                                Buka Ukuran Penuh
                            </a>
                        </div>
                    </div>
                    <div class="col-md-7 col-lg-8">
                        <dl class="row hc-dl mb-0">
                            <dt class="col-sm-4">Catatan Mitra</dt>
                            <dd class="col-sm-8">
                                @if ($order->completion_note)
                                    {{ $order->completion_note }}
                                @else
                                    <span style="color: var(--hc-muted);">Tidak ada catatan tambahan.</span>
                                @endif
                            </dd>
                            <dt class="col-sm-4">Waktu Selesai</dt>
                            <dd class="col-sm-8 hc-mono">
                                @if ($order->completed_at)
                                    {{ $order->completed_at->timezone('Asia/Jakarta')->format('d/m/Y H:i') }} WIB
                                @else
                                    <span class="font-sans" style="color: var(--hc-muted);">Menunggu konfirmasi selesai</span>
                                @endif
                            </dd>
                            @if ($order->mitra)
                                <dt class="col-sm-4">Dikerjakan Oleh</dt>
                                <dd class="col-sm-8 fw-semibold">{{ $order->mitra->user->full_name }}</dd>
                            @endif
                        </dl>
                    </div>
                </div>

                <div class="modal fade" id="modalBuktiFoto" tabindex="-1" aria-labelledby="modalBuktiFotoLabel" aria-hidden="true">
                    <div class="modal-dialog modal-lg modal-dialog-centered">
                        <div class="modal-content" style="border-radius: 18px; overflow: hidden;">
                            <div class="modal-header">
                                <h2 class="modal-title fs-6 fw-bold" id="modalBuktiFotoLabel">
                                    Bukti Foto Pekerjaan &middot; <span class="hc-mono">{{ $order->order_code }}</span>
                                </h2>
                                <button type="button" class="btn-close" data-bs-dismiss="modal" aria-label="Tutup"></button>
                            </div>
                            <div class="modal-body text-center p-3" style="background: var(--hc-cream);">
                                <img src="{{ $photoUrl }}"
                                    alt="Bukti foto pekerjaan pesanan {{ $order->order_code }}"
                                    class="img-fluid rounded-3"
                                    style="max-height: 75vh; object-fit: contain;">
                                @if ($order->completion_note)
                                    <p class="mt-3 mb-0 small text-start px-2" style="color: var(--hc-ink);">
                                        <strong>Catatan Mitra:</strong> {{ $order->completion_note }}
                                    </p>
                                @endif
                            </div>
                            <div class="modal-footer">
                                <a href="{{ $photoUrl }}" target="_blank" rel="noopener" class="btn btn-outline-primary btn-sm">
                                    Buka di Tab Baru
                                </a>
                                <button type="button" class="btn btn-secondary btn-sm" data-bs-dismiss="modal">Tutup</button>
                            </div>
                        </div>
                    </div>
                </div>
            @else
                <div class="text-center py-4 px-3" style="color: var(--hc-muted);">
                    <div class="d-inline-flex align-items-center justify-content-center rounded-circle mb-2"
                        style="width: 48px; height: 48px; background: var(--hc-sand); color: var(--hc-muted);">
                        <svg width="22" height="22" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round">
                            <rect x="3" y="5" width="18" height="14" rx="2" />
                            <circle cx="9" cy="11" r="2" />
                            <path d="m21 15-4.5-4.5a2 2 0 0 0-2.8 0L7 17" />
                        </svg>
                    </div>
                    <div class="fw-semibold" style="color: var(--hc-ink);">Mitra belum mengunggah foto bukti pekerjaan.</div>
                    <div class="small mt-1">Foto laporan hasil kerja dan catatan mitra akan tampil di sini setelah pekerjaan diselesaikan.</div>
                </div>
            @endif
        </div>
    </div>
@endsection
