# PROGRESS: Catatan Serah-Terima Antar Sesi

> Ini satu-satunya "ingatan" proyek untuk AI. Ringkas, faktual, terbaru di atas.
> Tempel bagian **Sekarang** ke prompt tugas (`PROMPTS.md` §C). Tambahkan entri baru di **Log** setiap akhir sesi (`PROMPTS.md` §E.4).

## Sekarang

| Item | Isi |
|---|---|
| Fase aktif | Alur Penuh Customer–Mitra (D-25) + Revisi Dosen (CR-17..CR-19) + Revisi Kelompok & UI/UX Terpadu 3 Role (CR-20..CR-28) |
| Terakhir diperbarui | 27 Nov 2026 |
| Branch kerja | `feat/flutter-unified` |
| Selesai di sesi ini | Penyelarasan UI/UX CustAPP & MitraAPP sesuai mockup AI Studio (CR-27), verifikasi koneksi Midtrans Sandbox Snap & Core API (`config:cache`), serta redesign Admin Panel Web (`admin-theme.css` + seluruh template Blade Admin) dengan palet 60-30-10 Eco Green & Warm Neutral + `Plus Jakarta Sans` & `JetBrains Mono` (CR-28). PHPUnit Admin: **31 passed (417 assertions)** |
| Cara menjalankan | Jalankan `powershell -ExecutionPolicy Bypass -File scripts/start-demo.ps1` dari root repo `jasa-rumahan-flutter` |

## Versi terpasang (isi dari output perintah, jangan menebak)

| Alat                                                            | Versi |
| --------------------------------------------------------------- | ----- |
| PHP (`php -v`)                                                  | 8.3.32 |
| Laravel (`composer show laravel/framework`)                     | 10.50.4 |
| MySQL                                                           | 8.0 |
| Flutter / Dart (`flutter --version`)                            | 3.41.6 |
| Dio, shared_preferences, intl, webview_flutter (`pubspec.lock`) | terpasang di `packages/core` & masing-masing app |

## Log sesi (terbaru di atas)

### 2026-11-27 · Redesign Admin Panel Web (CR-28) & Verifikasi Midtrans Sandbox

- AI: Antigravity · Fase: Penyelarasan UI/UX Terpadu (3 Role)
- Selesai:
  - Midtrans Sandbox: memverifikasi izin `Snap Checkout (Write)` + `Core API (Write)` pada Server Key Sandbox baru di `backend/.env` lokal serta mengaktifkan `php artisan config:cache` (mengatasi race condition `.env` di Apache multi-thread Windows). Pemilik proyek mengonfirmasi pembayaran Midtrans Sandbox berhasil end-to-end.
  - Admin Panel Web (`CR-28`): membuat `backend/public/css/admin-theme.css` serta memperbarui `layouts/admin.blade.php`, `admin/auth/login.blade.php`, `admin/dashboard.blade.php`, `admin/orders/*`, `admin/payments/index.blade.php`, `admin/mitra/index.blade.php`, `admin/users/index.blade.php`, `admin/master/*`, dan `admin/partials/*` memakai palet 60-30-10 Eco Green & Warm Neutral (`#1B4332`, `#2D6A4F`, `#52B788`, `#D8F3DC`, `#FAF8F5`, `#F2EDE4`) + `Plus Jakarta Sans` & `JetBrains Mono` tabular figures.
  - Verifikasi: `php artisan test tests/Feature/Admin` -> **31 passed (417 assertions)**.
- Keputusan baru: CR-28 disetujui dan dicatat di `docs/DECISIONS.md`.
- Bug diketahui: (kosong).
- Berikutnya: 1) Cek visual Admin Panel Web di `http://127.0.0.1:8000/admin` (refresh `Ctrl+F5`). 2) Ambil tangkapan layar ketiga aplikasi (Customer, Mitra, Admin) untuk presentasi & Manual Book.

### 2026-11-27 · Redesign UI/UX CustAPP & MitraAPP sesuai Mockup AI Studio (CR-27)

- AI: Antigravity · Fase: Penyelarasan UI/UX & Polish Presentasi
- Selesai:
  - Customer App: pembaruan `apps/customer_app/lib/ui/order_detail_page.dart` (Hero Card terpadu, status pencarian mitra animatif, tracker 3 langkah `Mitra OTW → Mitra Tiba → Selesai`, kartu Mitra Terverifikasi dengan `Salin No. HP` + `Chat Mitra` tanpa WhatsApp, foto laporan hasil kerja zoomable, dan Midtrans Snap popup) serta `apps/customer_app/lib/ui/account_page.dart` (`Akun & Riwayat Saya` dengan alamat tersimpan & riwayat pesanan langsung).
  - Mitra App: pembaruan `apps/mitra_app/lib/ui/dashboard_page.dart` (header `Online`/`Offline`, 3 KPI nyata dari API `Order Selesai / Jasa Aktif / Tawaran Baru`, kartu Hero Hijau Tua `#1B4332` `Penawaran Pesanan Masuk` dengan hitung mundur + `Tolak`/`Terima Order` langsung di Beranda, kartu Tugas Aktif dengan `Salin No. HP` + `Chat Customer` + 4 tahap pengerjaan), `apps/mitra_app/lib/ui/profile_page.dart` (identitas `APPROVED`, ringkasan nyata `INFORMASI PENDAPATAN MITRA` dari pesanan `completed`, form inline `Wilayah Layanan Aktif`, dan `RIWAYAT PEKERJAAN SELESAI`), `apps/mitra_app/lib/ui/orders_page.dart` (`initialShowHistory`), dan `apps/mitra_app/lib/ui/main_navigation_page.dart` (navigasi ringkas 3 tab `Beranda | Layanan | Profil` dengan dot notifikasi tawaran baru).
  - Verifikasi: `dart analyze packages/core apps/customer_app apps/mitra_app` -> **No issues found!**; `flutter test` Customer App -> **3/3 passed**; `flutter test` Mitra App -> **1/1 passed**.
- Keputusan baru: CR-27 disetujui dan dicatat di `docs/DECISIONS.md`. Fitur mockup yang bertentangan dengan aturan proyek (tombol WhatsApp, rating fiktif, data kendaraan, tombol dummy status) sengaja tidak dimasukkan demi menjaga kepatuhan CR-17/CR-18 & `AI_RULES.md`.
- Bug diketahui: (kosong di analisis & widget test; perlu Hot Restart `R` di terminal Flutter + refresh Chrome untuk melihat UI baru secara langsung).
- Berikutnya: 1) Uji manual visual & alur penuh di Chrome (`5001` & `5002`) setelah Hot Restart `R`. 2) Ambil tangkapan layar tampilan baru untuk dokumen presentasi/manual book.

### 2026-11-25 · Revisi Kelompok (CR-20..CR-23) dan perbaikan bug live Chrome

- AI: Antigravity · Fase: Revisi Kelompok & Stabilisasi Demo
- Selesai:
  - Backend: `IndonesianCatalogSeeder` (10 jasa dalam 3 kategori Bahasa Indonesia, menonaktifkan add-on lama), `SyncMitraServicesRequest` (`max:5`), jadwal ketersediaan default 7 hari `08:00–20:00` saat `registerMitra`, validasi `province`/`city` Customer & `service_area` Mitra, endpoint `GET/POST/PUT /api/customer/addresses` + `primary_address` di `/auth/me`, jadwal kedatangan fleksibel `08:00–20:00 WIB` (`SchedulingService` & `OrderService`), serta `migrate:fresh --seed` sukses di DB dev. Hasil PHPUnit: **160 passed, 1328 assertions**.
  - Flutter (`packages/core`, `customer_app`, `mitra_app`): perbaikan bug `MitraProfile.fromJson` unwrapping `data` (`"Gagal mengambil profil Mitra."`), konversi eksplisit WIB `UTC+7` di `BookingSlot`, onboarding pilih layanan setelah register Mitra + akordeon kategori maks 5 jasa, kartu & halaman `Pilih Alamat` gaya Shopee saat checkout, pemilih jam kedatangan fleksibel `08:00–18:00 WIB` (durasi ± 2 jam), serta skrip `scripts/start-demo.ps1` dan preloader HTML. Hasil `flutter analyze`: **No issues found**.
- Keputusan baru: CR-20, CR-21, CR-22, CR-23 disetujui pemilik proyek dan dicatat di `docs/DECISIONS.md` serta `docs/API_CONTRACT.md`.
- Bug diketahui: setelah `migrate:fresh --seed`, token Sanctum lama di `localStorage` browser menjadi tidak berlaku (401 otomatis mengarahkan ke login ulang).
- Berikutnya: 1) Uji coba end-to-end di Chrome (`5001` & `5002`) dengan akun hasil seed baru atau registrasi baru. 2) Siapkan tangkapan layar Manual Book per role untuk presentasi.

### 2026-11-14 · Alih pengerjaan ChatGPT dan baseline test recovery

- AI: ChatGPT · Fase: Backend recovery/stabilisasi. Claude tidak tersedia karena credit bulanan habis; pemilik meminta pengerjaan full dengan ChatGPT.
- Sumber versi yang ditegaskan pemilik: ZIP = baru, GitHub = lama. Jangan restore dari GitHub lama. Flutter dilarang disentuh.
- Verifikasi yang dijalankan pemilik: `php artisan test` dari `backend`. Output: 35 failed, 100 passed (135 tests, 768 assertions, 73.74 s). Warning XML schema deprecated juga muncul; warning ini terpisah dari test failures.
- Kegagalan Admin: `Target class [admin] does not exist` pada banyak test; redirect login authenticated Admin aktual `/home`, expected `/admin/dashboard`.
- Kegagalan katalog/mitra: jasa pada kategori nonaktif tidak ditolak (200 dibanding 404/422); endpoint `/api/mitra/services` dan update pilihan jasa menghasilkan 500.
- Kegagalan expiry: guest tracking mengembalikan `waiting_payment` alih-alih `cancelled`; riwayat customer/status history masih `mitra_completed` alih-alih `completed`.
- Belum dilakukan: perubahan kode backend, perbaikan test, atau push GitHub. Angka test di atas baseline dari output pemilik, bukan hasil ChatGPT menjalankan suite.
- Berikutnya: 1) inspeksi route/middleware Admin dan redirect. 2) telusuri exception endpoint mitra services + filter category active. 3) telusuri expiry lazy processing. Jalankan test targeted dan full sesudah perubahan.

### 2026-11-07 · Setup dokumen

- AI: Claude · Fase: pra-P0
- Selesai: menyusun AI_RULES, PROMPTS, API_CONTRACT (draft v0.1), DECISIONS, README.
- Catatan: semua D-xx masih USULAN; kontrak belum dibekukan.

### 2026-11-08 · Backend P0 (migration + model)

- AI: Claude · Fase: P0
- Selesai: 16 migration (migrate:fresh hijau), 14 model + relasi, config/marketplace.php.
- Setengah jadi: seeder demo (MasterDataSeeder, DemoAccountSeeder) kode ada, belum dijalankan.
- Keputusan baru: Laravel 10 dipasang pakai --no-security-blocking (EOL, demo lokal saja).
- Bug diketahui: (kosong)
- Berikutnya: 1) Seeder + tes tinker. 2) Contoh JSON API_CONTRACT (Auth, Katalog, Quote). 3) Skeleton Flutter.

### 2026-11-09 · P1 Auth + Katalog + Quote (backend selesai)

- AI: Claude · Fase: P1
- Selesai: auth (register customer/mitra, login, logout, me; error 401/403/422 dites), katalog publik, PricingService + /orders/quote (dites: 270000, 422 kombinasi tanpa harga, 422 add-on jasa lain). 10 route api.
- Setengah jadi: tes 429 + logout (opsional), contoh JSON kontrak (ditempel di §10), skeleton Flutter.
- Keputusan baru: register mengembalikan token; admin ditolak login API; kombinasi jasa+ukuran tanpa harga = 422; error field bersarang berformat bertitik.
- CHANGE REQUEST tertunda: G-01, G-02; penyeragaman nama field (name vs service_name/size_name).
- Berikutnya: 1) Skeleton Flutter (packages/core, ApiClient, UserInfo). 2) P2: slots + POST /orders. 3) Tanya dosen Q-1.

### 2026-11-09 · CR-01/02 + log perubahan

- AI: Claude · Fase: P1 selesai, masuk P2
- Selesai: DECISIONS §5 (CR-01..CR-08), migration kolom pembatalan orders + payload/refund payments, model Order/Payment diperbarui, kontrak v0.2 (nama field, contoh JSON §10).
- Setengah jadi: tes 429 + logout (opsional); tes "ubah harga di DB" belum dijalankan.
- Keputusan baru: CR-01..CR-08 disetujui.
- Berikutnya: 1) P2a: OrderStatusService + slots + POST /orders. 2) Daftar Midtrans Sandbox. 3) Tanya dosen Q-1.

### 2026-11-09 · P2b matching

- AI: Claude · Fase: P2
- Selesai: P2a hijau semua (slot, order guest/login, anti-dobel, track + 429, riwayat). P2b: MatchingService (attempt sekuensial, D-16), command orders:process-expired-offers + scheduler tiap menit, lazy expiry di endpoint baca. Hasil tes: <isi>.
- Setengah jadi: accept/reject mitra (P3) belum ada, jadi order baru berhenti di offer. Reject nanti memanggil MatchingService::advance().
- Keputusan baru: tidak ada CR baru. D-04, D-05, D-16 sudah terpakai di kode. Attempt `offered` pada order yang sudah tidak mencari mitra ditutup `expired`.
- Bug diketahui: (kosong)
- Berikutnya: 1) P3: profil mitra, pilih jasa, jadwal, offers accept/reject (B-5 lockForUpdate + tes bersamaan), progres status, simulate-paid. 2) Daftar Midtrans Sandbox. 3) Tanya dosen Q-1.

<!-- Salin blok ini untuk sesi berikutnya:
### YYYY-MM-DD · judul singkat
- AI: <nama> · Fase: <P?>
- Selesai: <file + status>
- Setengah jadi: <file + kondisinya>
- Keputusan baru: <ID + isi>
- Bug diketahui: <gejala + file>
- Berikutnya: <maks 3>
-->
