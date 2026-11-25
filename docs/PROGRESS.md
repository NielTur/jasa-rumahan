# PROGRESS: Catatan Serah-Terima Antar Sesi

> Ini satu-satunya "ingatan" proyek untuk AI. Ringkas, faktual, terbaru di atas.
> Tempel bagian **Sekarang** ke prompt tugas (`PROMPTS.md` §C). Tambahkan entri baru di **Log** setiap akhir sesi (`PROMPTS.md` §E.4).

## Sekarang

| Item | Isi |
|---|---|
| Fase aktif | Alur Penuh Customer–Mitra (D-25) + Revisi Dosen (CR-17..CR-19) + Revisi Kelompok (CR-20..CR-23) |
| Terakhir diperbarui | 25 Nov 2026 |
| Branch kerja | `feat/full-flow-revisi` (penyatuan `feat/admin-dashboard` + `feat/flutter-unified` + CR-17..CR-23) |
| Selesai di sesi ini | Katalog 10 jasa Bahasa Indonesia tanpa add-on aktif + akordeon kategori & kuota maks 5 layanan per mitra + jadwal otomatis 08:00–20:00 & onboarding mitra (CR-20); validasi alamat registrasi Customer & area layanan Mitra (CR-21); buku alamat checkout ala Shopee `GET/POST/PUT /api/customer/addresses` (CR-22); jam kedatangan fleksibel 08:00–20:00 WIB (CR-23); perbaikan bug live `Profil Mitra` & zona waktu WIB (`phpunit`: **160 passed, 1328 assertions**; `flutter analyze`: **No issues found**; `flutter test`: semua lulus) |
| Cara menjalankan | Jalankan `powershell -ExecutionPolicy Bypass -File scripts/start-demo.ps1` (atau manual: Backend `8000`, Customer App `5001`, Mitra App `5002`) |

## Versi terpasang (isi dari output perintah, jangan menebak)

| Alat                                                            | Versi |
| --------------------------------------------------------------- | ----- |
| PHP (`php -v`)                                                  | 8.3.32 |
| Laravel (`composer show laravel/framework`)                     | 10.50.4 |
| MySQL                                                           | 8.0 |
| Flutter / Dart (`flutter --version`)                            | 3.41.6 |
| Dio, shared_preferences, intl, webview_flutter (`pubspec.lock`) | terpasang di `packages/core` & masing-masing app |

## Log sesi (terbaru di atas)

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
