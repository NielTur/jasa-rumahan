<!DOCTYPE html>
<html lang="id">

<head>
    <meta charset="utf-8">
    <meta name="viewport" content="width=device-width, initial-scale=1">
    <title>Masuk Admin | HomeCare</title>
    <link rel="preconnect" href="https://fonts.googleapis.com">
    <link rel="preconnect" href="https://fonts.gstatic.com" crossorigin>
    <link href="https://fonts.googleapis.com/css2?family=JetBrains+Mono:wght@500;600;700&family=Plus+Jakarta+Sans:wght@400;500;600;700;800&display=swap" rel="stylesheet">
    <link href="{{ asset('vendor/bootstrap/bootstrap.min.css') }}" rel="stylesheet">
    <link href="{{ asset('css/admin-theme.css') }}" rel="stylesheet">
</head>

<body class="hc-login-body">
    <div class="hc-login-card">
        <div class="hc-login-badge" aria-hidden="true">
            <svg width="26" height="26" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.2" stroke-linecap="round" stroke-linejoin="round">
                <path d="M3 10.5 12 3l9 7.5" />
                <path d="M5 9.5V20a1 1 0 0 0 1 1h12a1 1 0 0 0 1-1V9.5" />
                <path d="M9.5 21v-6a2.5 2.5 0 0 1 5 0v6" />
            </svg>
        </div>

        <span class="hc-badge hc-badge-success mb-2">Panel Admin</span>
        <h1 class="hc-page-title mb-1">Masuk Admin</h1>
        <p class="hc-page-subtitle mb-4">HomeCare &middot; Dashboard Operasional Jasa Rumahan</p>

        <form method="POST" action="{{ route('admin.login.submit') }}">
            @csrf

            <div class="mb-3">
                <label for="phone" class="form-label">Nomor telepon</label>
                <input type="text" id="phone" name="phone" value="{{ old('phone') }}"
                    placeholder="Contoh: 081200000001"
                    class="form-control hc-mono @error('phone') is-invalid @enderror" autocomplete="username"
                    autofocus required>
                @error('phone')
                    <div class="invalid-feedback">{{ $message }}</div>
                @enderror
            </div>

            <div class="mb-4">
                <label for="password" class="form-label">Password</label>
                <input type="password" id="password" name="password"
                    placeholder="Masukkan password admin"
                    class="form-control @error('password') is-invalid @enderror"
                    autocomplete="current-password" required>
                @error('password')
                    <div class="invalid-feedback">{{ $message }}</div>
                @enderror
            </div>

            <button type="submit" class="btn btn-primary w-100 py-2 fw-bold">Masuk ke Dashboard</button>
        </form>

        <div class="mt-4 pt-3 border-top text-center small" style="color: var(--hc-muted);">
            Khusus akun administrator terverifikasi.
        </div>
    </div>

    <script src="{{ asset('vendor/bootstrap/bootstrap.bundle.min.js') }}"></script>
</body>

</html>
