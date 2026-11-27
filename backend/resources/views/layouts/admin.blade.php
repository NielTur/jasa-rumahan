<!DOCTYPE html>
<html lang="id">

<head>
    <meta charset="utf-8">
    <meta name="viewport" content="width=device-width, initial-scale=1">
    <title>@yield('title', 'Admin') | HomeCare Admin</title>
    <link rel="preconnect" href="https://fonts.googleapis.com">
    <link rel="preconnect" href="https://fonts.gstatic.com" crossorigin>
    <link href="https://fonts.googleapis.com/css2?family=JetBrains+Mono:wght@500;600;700&family=Plus+Jakarta+Sans:wght@400;500;600;700;800&display=swap" rel="stylesheet">
    <link href="{{ asset('vendor/bootstrap/bootstrap.min.css') }}" rel="stylesheet">
    <link href="{{ asset('css/admin-theme.css') }}" rel="stylesheet">
</head>

<body>
    @php
        $user = auth()->user();
        $words = preg_split('/\s+/', trim($user->full_name ?? 'Admin'));
        $initials = strtoupper(substr($words[0] ?? 'A', 0, 1) . (isset($words[1]) ? substr($words[1], 0, 1) : ''));

        $menuGroups = [
            'Ringkasan' => [
                'admin.dashboard' => ['label' => 'Dashboard', 'icon' => 'grid'],
            ],
            'Operasional' => [
                'admin.orders.index' => ['label' => 'Pesanan', 'icon' => 'receipt'],
                'admin.payments.index' => ['label' => 'Pembayaran', 'icon' => 'wallet'],
                'admin.mitra.index' => ['label' => 'Mitra', 'icon' => 'badge'],
                'admin.users.index' => ['label' => 'Akun', 'icon' => 'users'],
            ],
            'Katalog & Harga' => [
                'admin.service-categories.index' => ['label' => 'Kategori Jasa', 'icon' => 'layers'],
                'admin.services.index' => ['label' => 'Jasa', 'icon' => 'sparkles'],
                'admin.property-types.index' => ['label' => 'Jenis Properti', 'icon' => 'home'],
                'admin.property-sizes.index' => ['label' => 'Ukuran Properti', 'icon' => 'ruler'],
                'admin.service-prices.index' => ['label' => 'Harga Jasa', 'icon' => 'tag'],
                'admin.service-addons.index' => ['label' => 'Add-on', 'icon' => 'plus'],
            ],
        ];
    @endphp

    <header class="hc-topbar">
        <div class="container-fluid px-3 px-lg-4">
            <div class="d-flex justify-content-between align-items-center gap-3">
                <a class="hc-brand" href="{{ route('admin.dashboard') }}">
                    <span class="hc-brand-mark" aria-hidden="true">
                        <svg width="20" height="20" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.2" stroke-linecap="round" stroke-linejoin="round">
                            <path d="M3 10.5 12 3l9 7.5" />
                            <path d="M5 9.5V20a1 1 0 0 0 1 1h12a1 1 0 0 0 1-1V9.5" />
                            <path d="M9.5 21v-6a2.5 2.5 0 0 1 5 0v6" />
                        </svg>
                    </span>
                    <span>
                        <span class="hc-brand-title d-block">HomeCare Admin</span>
                        <span class="hc-brand-sub d-block">Jasa Rumahan &middot; Panel Operasional</span>
                    </span>
                </a>

                <div class="d-flex align-items-center gap-2 gap-sm-3">
                    <div class="hc-admin-chip d-none d-sm-inline-flex">
                        <span class="hc-admin-avatar">{{ $initials }}</span>
                        <span class="small fw-semibold">{{ $user->full_name }}</span>
                    </div>
                    <form method="POST" action="{{ route('admin.logout') }}" class="m-0">
                        @csrf
                        <button type="submit" class="btn btn-outline-secondary btn-sm d-inline-flex align-items-center gap-1">
                            <svg width="14" height="14" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round">
                                <path d="M9 21H5a2 2 0 0 1-2-2V5a2 2 0 0 1 2-2h4" />
                                <polyline points="16 17 21 12 16 7" />
                                <line x1="21" y1="12" x2="9" y2="12" />
                            </svg>
                            Keluar
                        </button>
                    </form>
                </div>
            </div>
        </div>
    </header>

    <div class="container-fluid px-3 px-lg-4 py-4">
        <div class="row g-4">
            <aside class="col-md-3 col-lg-2">
                <nav class="hc-sidebar-card" aria-label="Menu admin">
                    @foreach ($menuGroups as $groupLabel => $items)
                        <div class="hc-nav-section">{{ $groupLabel }}</div>
                        @foreach ($items as $namaRute => $meta)
                            @if (Route::has($namaRute))
                                @php
                                    $pola = $namaRute === 'admin.dashboard'
                                        ? $namaRute
                                        : \Illuminate\Support\Str::beforeLast($namaRute, '.') . '.*';
                                    $isActive = request()->routeIs($pola);
                                @endphp
                                <a href="{{ route($namaRute) }}" class="hc-nav-link {{ $isActive ? 'active' : '' }}">
                                    @switch($meta['icon'])
                                        @case('grid')
                                            <svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><rect x="3" y="3" width="7" height="7" rx="1.5"/><rect x="14" y="3" width="7" height="7" rx="1.5"/><rect x="14" y="14" width="7" height="7" rx="1.5"/><rect x="3" y="14" width="7" height="7" rx="1.5"/></svg>
                                            @break
                                        @case('receipt')
                                            <svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M4 2v20l2-1 2 1 2-1 2 1 2-1 2 1 2-1 2 1V2l-2 1-2-1-2 1-2-1-2 1-2-1-2 1Z"/><path d="M8 7h8"/><path d="M8 11h8"/><path d="M8 15h5"/></svg>
                                            @break
                                        @case('wallet')
                                            <svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M19 7V4a1 1 0 0 0-1-1H5a2 2 0 0 0 0 4h15a1 1 0 0 1 1 1v4h-3a2 2 0 0 0 0 4h3a1 1 0 0 0 1-1v-2a1 1 0 0 0-1-1"/><path d="M3 5v14a2 2 0 0 0 2 2h15a1 1 0 0 0 1-1v-4"/></svg>
                                            @break
                                        @case('badge')
                                            <svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M12 2l3 2.5 3.8-.5.7 3.8L22 10.5l-1.8 3.3.7 3.8-3.8.5L15 21l-3-1.5L9 21l-2.1-2.9-3.8-.5.7-3.8L2 10.5l2.5-2.7.7-3.8L9 4.5 12 2z"/><path d="m9 12 2 2 4-4"/></svg>
                                            @break
                                        @case('users')
                                            <svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M16 21v-2a4 4 0 0 0-4-4H6a4 4 0 0 0-4 4v2"/><circle cx="9" cy="7" r="4"/><path d="M22 21v-2a4 4 0 0 0-3-3.87"/><path d="M16 3.13a4 4 0 0 1 0 7.75"/></svg>
                                            @break
                                        @case('layers')
                                            <svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><polygon points="12 2 2 7 12 12 22 7 12 2"/><polyline points="2 17 12 22 22 17"/><polyline points="2 12 12 17 22 12"/></svg>
                                            @break
                                        @case('sparkles')
                                            <svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M12 3l1.8 5.2L19 10l-5.2 1.8L12 17l-1.8-5.2L5 10l5.2-1.8L12 3z"/><path d="M5 19l1 2 1-2 2-1-2-1-1-2-1 2-2 1 2 1z"/></svg>
                                            @break
                                        @case('home')
                                            <svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M3 10.5 12 3l9 7.5"/><path d="M5 9.5V20h14V9.5"/></svg>
                                            @break
                                        @case('ruler')
                                            <svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M21.3 8.7 8.7 21.3c-1 1-2.5 1-3.4 0l-2.6-2.6c-1-1-1-2.5 0-3.4L15.3 2.7c1-1 2.5-1 3.4 0l2.6 2.6c1 1 1 2.5 0 3.4Z"/><path d="m7.5 10.5 2 2"/><path d="m10.5 7.5 2 2"/><path d="m13.5 4.5 2 2"/></svg>
                                            @break
                                        @case('tag')
                                            <svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M12 2H2v10l9.29 9.29c.94.94 2.48.94 3.42 0l6.58-6.58c.94-.94.94-2.48 0-3.42L12 2Z"/><path d="M7 7h.01"/></svg>
                                            @break
                                        @default
                                            <svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><circle cx="12" cy="12" r="9"/><path d="M12 8v8"/><path d="M8 12h8"/></svg>
                                    @endswitch
                                    <span>{{ $meta['label'] }}</span>
                                </a>
                            @endif
                        @endforeach
                    @endforeach
                </nav>
            </aside>

            <main class="col-md-9 col-lg-10">
                @if (session('success'))
                    <div class="alert alert-success alert-dismissible fade show mb-3" role="alert">
                        {{ session('success') }}
                        <button type="button" class="btn-close" data-bs-dismiss="alert" aria-label="Tutup"></button>
                    </div>
                @endif
                @if (session('error'))
                    <div class="alert alert-danger alert-dismissible fade show mb-3" role="alert">
                        {{ session('error') }}
                        <button type="button" class="btn-close" data-bs-dismiss="alert" aria-label="Tutup"></button>
                    </div>
                @endif
                @if ($errors->any())
                    <div class="alert alert-danger mb-3">
                        <ul class="mb-0 ps-3">
                            @foreach ($errors->all() as $pesan)
                                <li>{{ $pesan }}</li>
                            @endforeach
                        </ul>
                    </div>
                @endif

                @yield('content')
            </main>
        </div>
    </div>

    <script src="{{ asset('vendor/bootstrap/bootstrap.bundle.min.js') }}"></script>
    @stack('scripts')
</body>

</html>
