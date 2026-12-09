# PROGRESS: Catatan Serah-Terima Antar Sesi

> Ini satu-satunya "ingatan" proyek untuk AI. Ringkas, faktual, terbaru di atas.
> Tempel bagian **Sekarang** ke prompt tugas (`PROMPTS.md` §C). Tambahkan entri baru di **Log** setiap akhir sesi (`PROMPTS.md` §E.4).

## Sekarang

| Item | Isi |
|---|---|
| Fase aktif | Alur Penuh Customer–Mitra (D-25) + Revisi Dosen (CR-17..CR-19) + Revisi Kelompok & UI/UX Terpadu 3 Role (CR-20..CR-41) |
| Terakhir diperbarui | 9 Des 2026 |
| Branch kerja | `main` |
| Selesai di sesi ini | **Sinkronisasi Riwayat Pesanan Guest ↔ Login Customer (CR-41) & Rebuild APK Release Android:** (1) **Backend Opsi 1** (`backend/app/Services/AuthService.php`, `backend/tests/Feature/Auth/GuestOrderClaimTest.php`): tambah helper privat `claimGuestOrders(User $user)` dalam transaksi `registerCustomer()` dan di `login()` khusus `$user->role === 'customer'` (tidak pernah untuk mitra/admin) untuk mengklaim otomatis pesanan tamu (`orders.customer_id IS NULL`) dan rating tamu (`ratings.customer_id IS NULL`) yang `customer_phone`-nya cocok (normalisasi `PhoneNormalizer` `08`/`62`/`+62`) tanpa pernah menimpa `customer_id` yang sudah ada; audit endpoint `OrderAccessService::find()` mengonfirmasi fallback `phone` bekerja untuk pesanan tamu beda nomor saat login. (2) **CustAPP Opsi 2** (`apps/customer_app/lib/service/{order_history_service,customer_order_action_service,customer_chat_service,payment_service}.dart`, `apps/customer_app/lib/ui/{order_detail_page,order_tracking_page,orders_page,account_page}.dart`, `apps/customer_app/test/order_history_merge_test.dart`): saat login, `getOrders()` menggabungkan `GET /customer/orders` + `UserInfo.getGuestOrders()` via `POST /orders/track` (skip error/404 aman, deduplikasi uppercase `order_code` prioritas server, urut terbaru dulu); `getOrderDetail()` & `getStatusHistory()` fallback saat 404 (dengan cache kode pencegah throttle 5/menit); layanan aksi/rating/chat/pembayaran menyertakan `phone` lokal agar pesanan tamu beda nomor tetap bisa diakses penuh. (3) **Verifikasi penuh hijau**: `php artisan config:clear` -> OK, PHPUnit **178 passed (1696 assertions, 307.28s)**, `dart analyze` (`core`, `customer_app`, `mitra_app`) **No issues found!**, `flutter test --no-pub` (`packages/core` **22/22**, `apps/customer_app` **29/29**, `apps/mitra_app` **16/16**), scan rahasia G-9 **0 temuan**. (4) **APK Release Android** (`API_BASE_URL=https://bunkbed-grub-flame.ngrok-free.dev/api`): `apps/customer_app/build/app/outputs/flutter-apk/app-release.apk` & `build/apk-release/KlikBeres.apk` dibangun ulang (**59,129,052 bytes / 56.39 MB**, `2026-12-09 22:27:59 WIB`, SHA256 `3FFF56407945F278…`); `mitra_app` APK sudah mutakhir (`54,664,468 bytes / 52.13 MB`, `2026-12-09 17:58:25 WIB`, SHA256 `051D25A6DC06BA1F…`). |
| Cara menjalankan | Jalankan `powershell -ExecutionPolicy Bypass -File scripts/start-demo.ps1` dari root repo `jasa-rumahan-flutter` (langsung jalan di terminal IDE tanpa jendela eksternal; tambah `-Restart` bila ingin mengambil alih layanan lama) |

## Versi terpasang (isi dari output perintah, jangan menebak)

| Alat                                                            | Versi |
| --------------------------------------------------------------- | ----- |
| PHP (`php -v`)                                                  | 8.3.32 |
| Laravel (`composer show laravel/framework`)                     | 10.50.4 |
| MySQL                                                           | 8.0 |
| Flutter / Dart (`flutter --version`)                            | 3.41.6 |
| Dio, shared_preferences, intl, webview_flutter (`pubspec.lock`) | terpasang di `packages/core` & masing-masing app |

## Log sesi (terbaru di atas)

### 2026-12-09 (Sesi 2) · Sinkronisasi Riwayat Pesanan Guest ↔ Login Customer (CR-41) & Rebuild APK Release Android

- AI: Antigravity (Swarm 4 worker + APK builder) · Fase: Stabilisasi Uji Perangkat Android & Sinkronisasi Riwayat
- Selesai:
  - **Backend Opsi 1 (`backend/app/Services/AuthService.php`, `backend/tests/Feature/Auth/GuestOrderClaimTest.php`)**:
    - Menambahkan helper privat `claimGuestOrders(User $user)` yang dipanggil di dalam `DB::transaction` `registerCustomer()` dan pada `login()` khusus `$user->role === 'customer'` (tidak pernah untuk mitra/admin): menormalisasi `$user->phone` via `PhoneNormalizer`, lalu menautkan `orders.customer_id = $user->id` (`WHERE customer_id IS NULL AND customer_phone = $phone`) dan `ratings.customer_id = $user->id` (`WHERE order_id IN (...) AND customer_id IS NULL`) secara atomik tanpa pernah menimpa `customer_id` yang sudah dimiliki akun lain.
    - Mengaudit seluruh endpoint pesanan (`OrderController`, `OrderActionController`, `OrderRatingController`, `OrderMessageController`, `PaymentController`, `OrderReportPhotoController`): seluruh endpoint berbasis `OrderAccessService::find()` mendukung fallback `phone` saat login untuk pesanan tamu beda nomor, `GET /orders/{code}` tetap khusus pemilik (`404` -> fallback `POST /orders/track`), dan `report-photo` memakai tanda tangan HMAC `?sig=`.
    - Menambahkan 6 feature test baru di `GuestOrderClaimTest.php` (klaim register `08`/`62`/`+62` + rating, klaim login `+62`/`62` + rating, isolasi beda nomor, proteksi pemilik existing, non-klaim mitra/login gagal, dan kontrak fallback endpoint Skenario B).
  - **CustAPP Opsi 2 (`apps/customer_app/lib/service/{order_history_service,customer_order_action_service,customer_chat_service,payment_service}.dart`, `apps/customer_app/lib/ui/{order_detail_page,order_tracking_page,orders_page,account_page}.dart`, `apps/customer_app/test/order_history_merge_test.dart`)**:
    - `OrderHistoryService.getOrders()` saat login kini menggabungkan pesanan server (`GET /customer/orders?per_page=50`) dengan riwayat lokal `UserInfo.getGuestOrders()` (melacak entri yang belum ada di server lewat `POST /orders/track`, melewati error/404 dengan aman, deduplikasi ketat uppercase `order_code` dengan prioritas data server, dan pengurutan terbaru dulu `created_at` → `id` → `scheduled_at`).
    - `getOrderDetail()` fallback `404` → `POST /orders/track` dengan nomor tamu lokal; `getStatusHistory()` fallback `404` → `?phone=` dan menyimpan cache kode agar polling berkala tidak memicu throttle tamu 5/menit (`429`).
    - `CustomerOrderActionService` (cancel, confirm-completion, rating + dukungan `order['customer']['phone']` di `OrderDetailPage`/`OrderTrackingPage`), `CustomerChatService`, dan `PaymentService` meneruskan nomor tamu lokal saat login agar pesanan tamu beda nomor tetap dapat diakses penuh tanpa 404.
    - Menambahkan 11 unit & widget test baru di `order_history_merge_test.dart`.
  - **Rebuild APK Release Android (`API_BASE_URL=https://bunkbed-grub-flame.ngrok-free.dev/api`)**:
    - `apps/customer_app` dibangun ulang (`flutter build apk --release --no-pub --dart-define=API_BASE_URL=https://bunkbed-grub-flame.ngrok-free.dev/api`, exit 0):
      - `apps/customer_app/build/app/outputs/flutter-apk/app-release.apk` (`59,129,052` bytes / `56.39 MB`, `2026-12-09 22:27:59 WIB`, SHA256 prefix `3FFF56407945F278`)
      - `apps/customer_app/build/app/outputs/apk/release/app-release.apk` (`59,129,052` bytes / `56.39 MB`, `2026-12-09 22:27:56 WIB`)
      - `build/apk-release/KlikBeres.apk` (`59,129,052` bytes / `56.39 MB`, `2026-12-09 22:27:59 WIB`, `.gitignore`d)
    - `apps/mitra_app` sudah mutakhir (tidak perlu rebuild; `54,664,468` bytes / `52.13 MB`, `2026-12-09 17:58:25 WIB`, SHA256 prefix `051D25A6DC06BA1F` di `apps/mitra_app/build/app/outputs/flutter-apk/app-release.apk` dan `build/apk-release/KlikBeres-for-Mitra.apk`).
  - **Verifikasi aktual**: `php artisan config:clear` -> OK; `php artisan test` -> **178 passed (1696 assertions), 307.28s**; `C:\flutter\bin\dart.bat analyze packages/core apps/customer_app apps/mitra_app` -> **No issues found!**; `flutter test --no-pub` -> `packages/core` **22/22 passed**, `apps/customer_app` **29/29 passed**, `apps/mitra_app` **16/16 passed**; scan rahasia G-9 -> **0 temuan**.
- Keputusan baru: CR-41 dicatat di `docs/DECISIONS.md` (tidak ada perubahan skema DB maupun dependency baru).
- Bug diketahui: (kosong pada automated tests; perlu install ulang `KlikBeres.apk` terbaru di HP Android dan uji langsung skenario Mode Tamu → Login/Daftar dengan nomor sama dan nomor berbeda).
- Berikutnya: 1) Install `build/apk-release/KlikBeres.apk` (atau `apps/customer_app/build/app/outputs/flutter-apk/app-release.apk`) di HP Android. 2) Uji langsung alur Mode Tamu → Login/Register (nomor sama & beda nomor) serta pembayaran Midtrans WebView melalui `scripts/start-backend-ngrok.ps1`.

### 2026-12-09 · Revisi Uji Android CustAPP (Logout Bawah, Midtrans In-App WebView) & Fix Bug Simpan Jasa Lintas Kategori Mitra (CR-40)

- AI: Antigravity (Swarm 4 worker) · Fase: Polish & Stabilisasi Uji Perangkat Android
- Selesai:
  - **CustAPP (`apps/customer_app/lib/ui/account_page.dart`, `midtrans_payment_webview_page.dart`, `order_detail_page.dart`, `pubspec.yaml`, `pubspec.lock`, `android/app/src/debug/AndroidManifest.xml`, `apps/customer_app/test/widget_test.dart`)**:
    - Memindahkan tombol Logout keluar dari kartu profil atas `AccountPage` ke bagian paling bawah di bawah `RIWAYAT PESANAN` (`OutlinedButton.icon` coral tegas `Keluar dari Akun (Mode Tamu)`), mempertahankan dialog konfirmasi `Beralih ke Mode Tamu` dengan `FilledButton` kompak `Keluar`.
    - Memasang paket resmi `webview_flutter: ^4.14.1` dan membuat halaman `MidtransPaymentWebViewPage` untuk Android/iOS (`!kIsWeb`): `AppBar` (`Pembayaran Midtrans` + `#orderCode`, tombol tutup & `Cek Status`), `LinearProgressIndicator`, `classifyMidtransNavigation(url)` (deep-link non-HTTP seperti `gojek://`/`shopeeid://`/`dana://`/`ovo://`/`intent://` dibuka via `launchUrl` tanpa `ERR_UNKNOWN_URL_SCHEME`, callback finish/settlement/capture non-Midtrans otomatis pop kembali ke `OrderDetailPage`, lalu wajib sinkronisasi status dari backend sesuai F-8), serta error state ramah (`Muat Ulang` & `Buka di Browser`). Web (`kIsWeb`) tetap memakai `openMidtransPopup`.
    - Menambahkan `android:usesCleartextTraffic="true"` khusus `src/debug/AndroidManifest.xml` (F-11); `src/main/AndroidManifest.xml` CustAPP & MitraAPP sudah memiliki `INTERNET`.
  - **Backend & MitraAPP (`backend/app/Services/MitraSetupService.php`, `backend/tests/Feature/Mitra/MitraSetupTest.php`, `apps/mitra_app/lib/ui/services_page.dart`, `apps/mitra_app/lib/ui/main_navigation_page.dart`, `apps/mitra_app/test/services_page_test.dart`)**:
    - **Akar penyebab pasti bug jasa lintas kategori (DB dev `mitra_id = 7`, Ahmad Shabil)**: `MitraSetupService::catalogWithSelection()` memakai `->each(fn($s) => $s->selected = in_array($s->id, $aktif))`. Di Laravel, `Collection::each()` berhenti (`break`) ketika callback mengembalikan `false`, sehingga begitu bertemu jasa pertama yang tidak terpilih di Kategori 1, seluruh jasa berikutnya (Kategori 2 `Pemotongan Rumput` & Kategori 3 `Pemangkasan Pohon`) tidak pernah diset (`null` → `false`) pada respons `PUT`/`GET /api/mitra/services`.
    - Memperbaiki `catalogWithSelection()` menjadi loop `foreach` eksplisit dengan strict int check `in_array((int) $service->id, $aktif, true)` (verifikasi langsung pada data dev Mitra #7: 5 layanan aktif lintas kategori kini `selected=true`, 0 `NULL`), menambah callback `onServicesChanged: _refreshDashboard` & pengurutan `service_ids` di `ServicesPage`/`MainNavigationPage`, serta menambah tes regresi lintas 3 kategori (`2/5 → 3/5 → 4/5`) di PHPUnit & Flutter widget test.
  - **Verifikasi aktual**: `php artisan config:clear` -> OK; `php artisan test` -> **172 passed (1610 assertions), 48.92s**; `C:\flutter\bin\dart.bat analyze packages/core apps/customer_app apps/mitra_app` -> **No issues found!**; `flutter test --no-pub` -> `packages/core` **22/22 passed (00:06)**, `apps/customer_app` **18/18 passed (00:12)**, `apps/mitra_app` **16/16 passed (00:25)**; scan rahasia G-9 (`git diff` & untracked files) -> **0 temuan**.
- Keputusan baru: CR-40 dicatat di `docs/DECISIONS.md` (menambah dependency resmi `webview_flutter: ^4.14.1` di `apps/customer_app/pubspec.yaml`, sesuai AI_RULES F-8).
- Bug diketahui: (kosong pada automated tests; perlu build ulang APK Android CustAPP & MitraAPP serta uji langsung pembayaran Midtrans WebView & simpan jasa lintas kategori di perangkat HP Android).
- Berikutnya: 1) Build ulang APK Android CustAPP & MitraAPP (karena ada perubahan `webview_flutter` + manifest + `services_page.dart`) serta restart backend bila perlu. 2) Uji langsung di HP Android: posisi Logout CustAPP, Midtrans WebView in-app, dan pilih jasa lintas 3 kategori di MitraAPP. 3) Commit & push ke `origin/main`.

### 2026-12-07 · Rebranding Menyeluruh `HomeCare` → `KlikBeres` (CR-39)

- AI: Antigravity · Fase: Finalisasi Brand & Push ke `main`
- Selesai:
  - **CustAPP & MitraAPP**: mengubah seluruh teks brand, `<title>`, preloader HTML, `manifest.json` (nama + warna Eco Green `#1B4332`/`#FAF8F5`), serta label Android/iOS/Windows menjadi **`KlikBeres`** / **`KlikBeres Jasa Rumahan`** & **`KlikBeres Mitra`** (`apps/customer_app/lib/main.dart`, `home_page.dart`, `order_detail_page.dart`, `order_tracking_page.dart`, `web/index.html`, `web/manifest.json`, `AndroidManifest.xml`, `Info.plist`, `windows/runner/main.cpp`, dan padanannya di `apps/mitra_app/`).
  - **Backend & Admin Panel Web**: mengubah `APP_NAME="KlikBeres"` di `.env` & `.env.example`, judul/brand di `layouts/admin.blade.php`, `admin/auth/login.blade.php`, `admin/dashboard.blade.php`, `admin-theme.css`, `admin-charts.js` (`window.KlikBeresCharts`), nama berkas unduhan `laporan-dashboard-klikberes-*.xlsx` di `DashboardController.php`, judul sheet di `DashboardExportService.php`, serta assertion di `AdminDashboardTest.php`.
  - **Skrip & Dokumen**: memperbarui banner `scripts/start-demo.ps1`, judul `README.md`, tabel perbandingan `docs/REFERENSI_SISTEM_DAN_LITERATUR.md`, serta mencatat `CR-39` di `docs/DECISIONS.md`.
  - **Verifikasi aktual**: scan sisa `homecare`/`home care` di kode/view/manifest/skrip -> **0 temuan**; `php artisan config:clear` + `php artisan test tests/Feature/Admin` -> **31 passed (489 assertions)**; `dart-mcp-server analyze_files` (`apps/customer_app`, `apps/mitra_app`) -> **No errors**; `run_tests` -> `customer_app` **17/17 passed**, `mitra_app` **15/15 passed**; PowerShell AST `scripts/start-demo.ps1` -> **0 errors**.
- Keputusan baru: CR-39 dicatat di `docs/DECISIONS.md` (nama paket teknis `customer_app`/`mitra_app` & prefix CSS internal `hc-` dipertahankan demi stabilitas).
- Bug diketahui: (kosong pada automated tests; perlu restart/Hot Restart browser setelah push agar judul tab & preloader baru terlihat).
- Berikutnya: uji visual singkat di Chrome (`:5001`, `:5002`, `:8000/admin`) setelah `start-demo.ps1 -Restart`.

### 2026-12-04 (Wave 4) · Revisi Launcher `scripts/start-demo.ps1` Jalan Langsung di Terminal IDE (Tanpa Jendela PowerShell Eksternal)

- AI: Antigravity · Fase: Polish & Stabilisasi Pra-Presentasi
- Selesai:
  - **`scripts/start-demo.ps1`**: mengubah mode default agar Backend Laravel (Apache multi-thread `8000` / fallback `php artisan serve`), Customer App (`5001`), dan Mitra App (`5002`) berjalan sebagai child process langsung di dalam terminal IDE (Antigravity / VS Code) tanpa membuka jendela PowerShell eksternal (`mysqld.exe` auto-start memakai `-WindowStyle Hidden`). Menambahkan streaming log berwarna non-blocking (`StreamReader.ReadLineAsync`), dukungan protokol `flutter run --machine` untuk Hot Restart interaktif (`R` semua / `1` Customer / `2` Mitra), buka ulang Chrome (`O`), cek status port (`S`), bantuan (`H`), dan stop bersih pohon proses (`Q`/`Ctrl+C` -> `app.stop` + `taskkill /T /F` dengan timeout aman + cleanup parent Apache `httpd.exe`). Menambahkan opsi `-Restart`, `-NoBrowser`, `-External`, dan `-Service backend|customer|mitra|browser`.
  - **`.vscode/tasks.json`** (lokal, di-ignore `.gitignore`): memperbarui task default `Start Demo Lengkap (1 Terminal IDE)` (`Ctrl+Shift+B`), `Restart Demo Lengkap (1 Terminal IDE)`, serta compound task paralel `Start Demo Lengkap (Tab Terpisah di Terminal IDE)`.
  - **Verifikasi aktual**: PowerShell AST `scripts/start-demo.ps1` -> **0 errors**; cek pure ASCII -> **0 non-ASCII**; validasi `.vscode/tasks.json` -> **7 tasks valid**; harness proses mock `flutter --machine` (`Start-ManagedProcess`, `Drain-ManagedProcesses`, `Handle-FlutterMachineLine`, `Invoke-FlutterHotRestart` + debounce, `Stop-AllManagedProcesses`) -> **ALL_HARNESS_TESTS_PASSED**; scan rahasia G-9 -> **0 temuan**.
- Keputusan baru: Tidak mengubah kontrak API maupun skema DB.
- Bug diketahui: Uji live langsung dengan Laragon + Flutter SDK 3.41.6 + Chrome di terminal IDE belum dijalankan dari sandbox (perlu dijalankan oleh pemilik proyek dengan `powershell -ExecutionPolicy Bypass -File scripts/start-demo.ps1` atau `-Restart` bila server lama masih menyala).
- Berikutnya: 1) Uji live di terminal Antigravity/VS Code: jalankan `powershell -ExecutionPolicy Bypass -File scripts/start-demo.ps1` (atau `-Restart` jika port lama masih aktif), coba pintasan `R`, `1`, `2`, `S`, dan `Q`/`Ctrl+C`.

### 2026-12-04 (Wave 3) · Privasi Kontak Mitra CustAPP (`Telepon` & `Chat`) dan Notifikasi Pengingat Jadwal Mitra H-1 / Hari-H 08:00 WIB + Simulasi Admin (CR-38)

- AI: Antigravity (Swarm 4 worker) · Fase: Polish & Stabilisasi Pra-Presentasi
- Selesai:
  - **CustAPP (`apps/customer_app/lib/ui/order_detail_page.dart`, `order_tracking_page.dart`, `apps/customer_app/test/widget_test.dart`)**:
    - Menghapus tombol `Salin No. HP`, `Clipboard`, import `flutter/services.dart`, label lama `Chat Mitra`/`Riwayat Chat`, serta teks nomor HP mentah Mitra di `OrderDetailPage` & `OrderTrackingPage` (audit grep 0 sisa).
    - Mengganti aksi kartu Mitra menjadi 1 baris sejajar (`maxLines: 1, softWrap: false`): **`Telepon`** (`url_launcher` `tel:` dengan sanitasi regex `[^0-9+]` + SnackBar ramah saat kosong/tidak didukung tanpa membocorkan nomor) dan **`Chat`** (membuka `OrderChatPage` in-app untuk customer login & guest); menambah widget test privasi & layar 360×900 (`17/17`).
  - **Backend & Panel Admin (`backend/database/migrations/2026_12_04_100001_create_mitra_notifications_table.php`, `MitraNotification`, `MitraReminderService`, `SendMitraScheduleReminders`, `MitraNotificationResource`, `Api\Mitra\NotificationController`, `AdminOrderService`, `Admin\OrderController`, `admin/orders/show.blade.php`, `MitraScheduleReminderTest`)**:
    - Migration baru non-destruktif `mitra_notifications` (B-2; `php artisan migrate --force` DONE 4,557ms di DB dev `jasa_rumahan`, 12 order dev utuh).
    - `MitraReminderService` membuat pengingat otomatis **H-1** (`schedule_reminder_h1`) & **Hari-H ≥ 08:00 WIB** (`schedule_reminder_today`) secara idempoten per `(order_id, type)` khusus pesanan `confirmed` — berjalan ganda lewat Artisan command `mitra:send-schedule-reminders` (terdaftar di `Kernel.php` tiap 15 menit) dan lazy dispatch (B-15) saat Mitra memanggil `GET /api/mitra/notifications`.
    - Endpoint Mitra: `GET /api/mitra/notifications`, `POST /api/mitra/notifications/{id}/read` (isolasi 404 antar Mitra), dan `POST /api/mitra/notifications/read-all`.
    - Panel Admin (`/admin/orders/{id}`): kartu **`Pengingat Jadwal Mitra`** dengan tombol **`Simulasi Kirim Pengingat ke Mitra`** (`POST /admin/orders/{id}/send-reminder`, aktif pada status `confirmed`/`on_the_way`/`arrived`/`in_progress`, boleh diulang saat demo) serta tabel riwayat pengingat (badge `H-1`, `Hari-H 08:00`, `Simulasi Admin`, waktu WIB, status `Belum dibaca`/`Sudah dibaca`).
  - **MitraAPP & Core (`packages/core/lib/model/mitra_notification.dart`, `core.dart`, `mitra_notification_test.dart`, `apps/mitra_app/lib/service/mitra_notification_service.dart`, `main_navigation_page.dart`, `incoming_offers_sheet.dart`, `dashboard_page.dart`, `mitra_wave2_test.dart`)**:
    - Model `MitraNotification` + `typeLabel` Bahasa Indonesia + `MitraNotificationService` selaras 100% dengan kontrak JSON backend.
    - Badge merah lonceng AppBar (dan titik merah tab `Beranda`) menggabungkan `tawaran + pengingat unread`; modal lonceng di-upgrade menjadi pusat notifikasi terpadu **`Tawaran & Pengingat`** (2 seksi, tombol `Tandai Semua Dibaca`, `Tandai Dibaca`, `Buka Tugas`); banner live **`PENGINGAT JADWAL`** muncul di Beranda Mitra (polling 8 detik) begitu ada pengingat unread termasuk hasil simulasi Admin.
  - **Verifikasi aktual**: `php artisan config:clear` -> OK; `php artisan test` -> **170 passed (1592 assertions), 80.35s**; `C:\flutter\bin\dart.bat analyze packages/core apps/customer_app apps/mitra_app` -> **No issues found!**; `flutter test --no-pub` -> `packages/core` **21/21 passed (00:14)**, `apps/customer_app` **17/17 passed (00:26)**, `apps/mitra_app` **15/15 passed (00:32)**; scan rahasia G-9 (`git diff` & untracked files) -> **0 temuan**.
- Keputusan baru: CR-38 dicatat di `docs/DECISIONS.md` dan kontrak endpoint/command di `docs/API_CONTRACT.md`.
- Bug diketahui: (kosong pada automated tests; perlu uji visual manual end-to-end: klik `Simulasi Kirim Pengingat ke Mitra` di Admin `/admin/orders/{id}` lalu pantau banner `PENGINGAT JADWAL` & badge merah muncul ≤ 8 detik di MitraAPP, serta cek tombol `Telepon` & `Chat` di CustAPP setelah Hot Restart `R`).
- Berikutnya: 1) Hot Restart `R` di Customer App & Mitra App lalu uji demo langsung tombol `Simulasi Kirim Pengingat ke Mitra` dari Admin Panel → MitraAPP dan tombol `Telepon`/`Chat` di CustAPP. 2) Commit & push ke `origin/feat/flutter-unified`.

### 2026-12-02 (Wave 3) · Standarisasi Ukuran Apartemen (Kecil/Sedang/Besar), Polish Mobile CustAPP & UX Notifikasi/Tawaran MitraAPP (CR-37)

- AI: Antigravity (Swarm 4 worker) · Fase: Polish & Stabilisasi Pra-Presentasi
- Selesai:
  - **Backend & DB Dev (`backend/database/migrations/2026_12_02_200001_standardize_apartment_property_sizes.php`, `MasterDataSeeder.php`, `IndonesianCatalogSeeder.php`, `CatalogQuoteTest.php`, `AdminCatalogTest.php`)**:
    - Migration baru non-destruktif & idempoten (B-2): rename `Apartemen Studio` → `Apartemen Kecil` (`id=4`, 15–35 m²), `Apartemen 2 Kamar` → `Apartemen Sedang` (`id=5`, 36–65 m²), tambah `Apartemen Besar` (`id=6`, 66–150 m², `is_active=1`), serta otomatis mengisi `service_prices` untuk seluruh layanan indoor yang melayani Apartemen (`php artisan migrate --force` DONE 675ms, 6 order dev utuh, 15 baris harga aktif Apartemen).
    - Menambah 2 tes baru di `CatalogQuoteTest` (`test_quote_mendukung_tiga_ukuran_apartemen_kecil_sedang_besar` & `test_migrasi_standarisasi_apartemen_idempoten_dan_mengisi_harga_apartemen_besar`) serta menyelaraskan ekspektasi `AdminCatalogTest`.
  - **CustAPP (`apps/customer_app/lib/ui/booking_page.dart`, `apps/customer_app/test/widget_test.dart`)**:
    - Menambahkan tombol info `(i)` (`Icons.info_outline_rounded`, tooltip `'Panduan ukuran properti'`) di kartu `Pilih Ukuran Properti` yang membuka dialog `Panduan Ukuran Properti` (kisaran m² **Rumah** & **Apartemen** Kecil/Sedang/Besar dengan tombol `FilledButton` kompak `Mengerti`).
    - Merapikan sticky bottom bar (`booking-sticky-bottom-bar`): memindahkan `SafeArea` ke dalam `DecoratedBox`, menyetel proporsi tombol `Lanjut ke Pembayaran` (`minimumSize: Size(0, 44)`, `padding: 14×10`, `fontSize: 13 w700`, `softWrap: false`) agar utuh tanpa ellipsis dan 100% di dalam batas bottom bar pada layar 360×800.
    - Menghapus suffix teks `· Pilih layanan`/`· Pilih ukuran` di baris `Total Pembayaran` bottom bar dan menggantinya dengan warning SnackBar amber (`#B45309`, `Icons.warning_amber_rounded`) saat klik tombol sebelum pilihan lengkap; menambah 2 widget test baru (`15/15`).
  - **MitraAPP (`apps/mitra_app/lib/ui/main_navigation_page.dart`, `dashboard_page.dart`, `order_detail_page.dart`, `apps/mitra_app/test/mitra_wave2_test.dart`)**:
    - Mengganti pill panjang `[🔔 Tawaran [1]]` di kanan atas AppBar menjadi `IconButton` lonceng kompak (`mitra_offers_notif_button`) dengan badge angka merah kecil (`mitra_offers_notif_badge`, `AppColors.coralDanger`, format `1..9` & `9+`, hilang saat 0) yang muat rapi di dalam tinggi AppBar `56px`, serta menyelaraskan warna titik badge tab `Beranda`.
    - Mengubah tampilan `Tugas Aktif Saat Ini` saat `_activeOrders` kosong namun ada tawaran menunggu (`_effectivePendingOffersCount > 0`) menjadi kartu ajakan interaktif (`_PendingOffersPromptCard`) dengan tombol `Lihat Tawaran Masuk` + sinkronisasi refresh otomatis setelah Mitra mengetuk `Terima Order`; menambah 3 widget test baru di `mitra_wave2_test.dart` (`12/12`).
  - **Verifikasi aktual**: `php artisan config:clear` -> OK; `php artisan test` -> **166 passed (1496 assertions), 443.61s**; `C:\flutter\bin\dart.bat analyze packages/core apps/customer_app apps/mitra_app` -> **No issues found!**; `flutter test --no-pub` -> `packages/core` **19/19 passed (00:47)**, `apps/customer_app` **15/15 passed (03:23)**, `apps/mitra_app` **12/12 passed (02:45)**; scan rahasia G-9 (`git diff` & untracked files) -> **0 temuan**.
- Keputusan baru: CR-37 dicatat di `docs/DECISIONS.md`.
- Bug diketahui: (kosong pada automated tests; perlu uji visual manual di HP/Chrome responsive 360px setelah Hot Restart `R` di Customer App & Mitra App).
- Berikutnya: 1) Hot Restart `R` pada Customer App & Mitra App lalu uji visual di viewport HP (~360–390px): popup info `(i)` ukuran properti, 3 ukuran Apartemen, tombol `Lanjut ke Pembayaran` & warning SnackBar, ikon lonceng + badge merah AppBar Mitra, serta kartu `Lihat Tawaran Masuk` → `Terima Order`. 2) Commit & push ke `origin/feat/flutter-unified`.

### 2026-12-02 (Wave 2) · Revisi UX Checkout CustAPP (Default Kosong, Jadwal 2 Kolom) & Hardening Midtrans RTO Saat OBS (CR-36)

- AI: Antigravity (Swarm 3 worker) · Fase: Polish & Stabilisasi Pra-Presentasi
- Selesai:
  - **CustAPP Checkout (`apps/customer_app/lib/ui/booking_page.dart`, `apps/customer_app/test/widget_test.dart`)**:
    - Default **0 layanan terpilih** (`_selectedServiceIds = []`, badge `0 / 3 dipilih`, header `Belum ada layanan dipilih`) sambil tetap memuat detail layanan awal di balik layar sebagai referensi kategori/properti; seluruh prefiks `"Mulai "` dihapus dari tampilan harga layanan sehingga tampil format Rupiah bersih (`Rp 65.000`, dst.).
    - Default **jenis & ukuran properti kosong** (`_selectedGroupId = null`, `_selectedSize = null`), petunjuk `Pilih jenis properti untuk melihat pilihan ukuran.`, urutan isi bebas (properti dulu atau layanan dulu tanpa auto-pick; reset ramah bila layanan baru tidak mendukung ukuran sebelumnya), harga kanan ukuran hanya tampil saat ≥ 1 layanan dipilih (total gabungan dari `_detailCache`), sticky bar menampilkan `Rp 0` sampai pilihan lengkap, serta validasi submit SnackBar (`'Pilih minimal 1 layanan jasa terlebih dahulu.'` / `'Pilih ukuran properti terlebih dahulu.'`).
    - Redesign **`Jadwal Kedatangan`** super ringkas sesuai referensi: menghapus tombol `Kalender`, 5 kotak tanggal, kotak hijau besar `Jam Kedatangan Mitra`/`Pilih Jam`, chip jam cepat (`08:00`..`17:00`), dan kotak krem bawah; diganti `LayoutBuilder` **2 kolom** (`Row` jarak 12px pada lebar ≥ 420px, `Column` pada < 420px) untuk dropdown `Tanggal` (`Rab, 2 Des 2026` + badge `Hari ini` hanya saat tanggal == hari ini WIB) dan `Jam Kedatangan` (`16:00 WIB`), plus baris info bersih `Est. selesai 18:00 WIB (±2 jam) · Jam operasional 08:00 – 20:00 WIB` dinamis sesuai durasi.
  - **Investigasi Nyata & Hardening OBS Studio + Midtrans RTO (tetap patuh CR-31)**:
    - Bukti log `backend/storage/logs/laravel.log`, `apache-8000-error.log` (0 crash Apache), & query READ-ONLY DB dev (`2026-12-02`): transaksi `JR-C4YZCX35`, `JR-3ZZWK8XR`, `JR-J895MNTV` sempat rollback & gagal Snap di `5054–6457 ms` (`CURL Error: Resolving/Connection/Operation timed out`) serta polling `syncFromStatusApi` `JR-HBK9LFTV`/`JR-J895MNTV` timeout paralel di `3003–10508 ms` akibat kombinasi batas cURL terlalu mepet (`5s/10s`, `3s/5s`), jeda DNS IPv6/IPv4 Windows di bawah beban CPU encoding OBS + 2 tab CanvasKit, `connectTimeout` `dio_web_adapter` 12s, serta polling paralel bertumpuk.
    - Hardening di `backend/app/Services/MidtransGateway.php` (`CURLOPT_IPRESOLVE => CURL_IPRESOLVE_V4`, `CURLOPT_DNS_CACHE_TIMEOUT => 300`, `CURLOPT_TCP_KEEPALIVE => 1`, `CURLOPT_NOSIGNAL => 1`, Snap `10s/20s`, Status API `6s/12s`), `backend/app/Services/MidtransPaymentService.php` (bedakan pesan cURL timeout vs offline + `Cache::lock('midtrans:sync:...', 15)` non-blocking), `packages/core/lib/service/api_client.dart` (Web `connectTimeout: 25s`, `receiveTimeout: 30s`), `apps/customer_app/web/index.html` (fail-fast `navigator.onLine === false` + `loadTimer: 20000 ms`), dan `scripts/start-demo.ps1` (Apache `Timeout 45`, `ThreadsPerChild 64`, `max_execution_time = 45`, `default_socket_timeout = 25`, health check `12s`).
  - **Verifikasi aktual**: `php artisan config:clear` -> OK; `php artisan test` -> **164 passed (1476 assertions), 67.41s**; `C:\flutter\bin\dart.bat analyze packages/core apps/customer_app apps/mitra_app` -> **No issues found!**; `flutter test --no-pub` -> `packages/core` **19/19 passed (00:15)**, `apps/customer_app` **13/13 passed (00:11)**, `apps/mitra_app` **9/9 passed (00:28)**; PowerShell AST `scripts/start-demo.ps1` -> **0 errors**; scan rahasia `git diff` & untracked files -> **0 temuan**. (Catatan jujur: `dart-mcp-server` tidak terpasang pada sesi worker sehingga verifikasi Flutter/Dart dijalankan langsung lewat Flutter SDK 3.41.6 CLI).
- Keputusan baru: CR-36 dicatat di `docs/DECISIONS.md`.
- Bug diketahui: (kosong pada automated tests; uji visual Chrome Checkout baru & uji rekam langsung dengan OBS Studio + Midtrans Sandbox belum dijalankan — perlu dicoba langsung oleh pemilik proyek setelah restart via `scripts/start-demo.ps1` + Hot Restart `R`).
- Berikutnya: 1) Restart stack lokal lewat `scripts/start-demo.ps1` agar Apache 64-worker & tuning `php.ini` baru aktif. 2) Uji visual `Checkout Pesanan` baru (0 layanan, 0 properti, tanpa `"Mulai "`, `Jadwal Kedatangan` 2 kolom) serta uji rekam OBS (pakai encoder hardware NVENC/QuickSync, 720p 30fps, Process Priority Normal) + bayar Midtrans Sandbox. 3) Commit & push ke `origin/feat/flutter-unified`.

### 2026-12-02 · Revisi CustAPP (Tombol Keluar, Multi-Jasa Maks 3) & Perbaikan Prioritas Matching Mitra (CR-34..CR-35)

- AI: Antigravity · Fase: Polish & Stabilisasi Pra-Presentasi
- Selesai:
  - **Fix Tombol Keluar CustAPP (CR-34)**: `apps/customer_app/lib/ui/account_page.dart` mengganti `ElevatedButton` melebar penuh pada `AlertDialog` `Beralih ke Mode Tamu` menjadi `FilledButton` kompak (`minimumSize: Size(0, 40)`).
  - **Multi-Layanan Pesanan Maks 3 Jasa (CR-34)**: migration baru `2026_12_02_100001_create_order_services_table` + model `OrderServiceLine`; `QuoteRequest`/`CreateOrderRequest` menerima `service_ids[]` (1..3) sambil tetap backward-compatible dengan `service_id`; `PricingService` menjumlahkan harga di server (B-3) + durasi dinamis `min(240, base + (n-1)*30)`; `SchedulingService`, `MatchingService`, `OrderService`, `MidtransPaymentService`, & `MitraOfferService` memfilter mitra yang memiliki **semua** layanan terpilih di `mitra_services`; Admin (`ServiceController::destroy`, `AdminOrderService`, `DashboardExportService`, `orders/index`, `orders/show`) mendukung multi-jasa + proteksi hapus B-12; Flutter (`order_quote.dart`, `mitra_offer.dart`, `mitra_order.dart`, `booking_service.dart`, `booking_page.dart`, `order_detail_page.dart`, `incoming_offers_sheet.dart`, `mitra_app/order_detail_page.dart`) menampilkan pemilihan checkbox maks 3 jasa (`X / 3 dipilih`) dan rincian itemized di semua sisi.
  - **Diagnosa `#JR-HBK9LFTV` & Fix Prioritas Matching (CR-35)**: hasil query DB dev menunjukkan cache `mitra:online:5` (`Budii susanto`) kedaluwarsa setelah 15 menit saat tab Mitra background ter-throttle Chrome, sehingga order `#JR-HBK9LFTV` ditawarkan acak ke akun demo offline `Dewi Lestari` (0 token Sanctum) selama 5 menit (`MITRA_RESPONSE_SECONDS=300`) hingga dibatalkan customer. Perbaikan: `CurrentMitra` & `AuthService` memperpanjang heartbeat `mitra:online:{id}` menjadi 60 menit pada setiap request `/mitra/*`; `MatchingService` menerapkan prioritas 3 tingkat (Tier 0 online ≤ 15 mnt/cache → Tier 1 punya token Sanctum aktif → Tier 2 akun demo tanpa token); `MitraOfferService::activeOffers()` melakukan handoff aman dari akun demo offline jika mitra aktif memeriksa tawaran (tanpa menghabiskan `max_mitra_attempts`); serta `.env` lokal disetel `MITRA_RESPONSE_SECONDS=60` (D-04).
  - **Database & Verifikasi**: `php artisan config:clear` + `php artisan migrate --force` (DONE tanpa menghapus data dev); `php artisan test` -> **164 passed (1476 assertions), 0 failed** (termasuk `MultiServiceAndMatchingPriorityTest`); `dart-mcp-server analyze_files` -> **No errors**; `run_tests` -> `packages/core` **19/19**, `apps/customer_app` **12/12**, `apps/mitra_app` **9/9**; scan rahasia `git diff` -> **0 temuan**.
- Keputusan baru: CR-34 & CR-35 dicatat di `docs/DECISIONS.md` dan `docs/API_CONTRACT.md`.
- Bug diketahui: (kosong pada automated tests; perlu uji visual manual di Chrome oleh pemilik proyek setelah Hot Restart `R` / restart `start-demo.ps1`).
- Berikutnya: 1) Uji manual di Chrome: dialog Keluar CustAPP, pilih 2–3 jasa sekaligus di `Checkout Pesanan`, bayar, lalu cek `Tawaran` di akun Mitra aktif. 2) Putuskan rencana backlog (`mitra_payout_plan.md`) untuk pencairan saldo Mitra & pencocokan lokasi GPS. 3) Commit & push ke `origin/feat/flutter-unified`.

### 2026-11-29 (Wave 2) · Rating Bintang Real SQL, Foto Profil Wajib Mitra, Rombak Beranda Mitra & Reset `migrate:fresh --seed` (CR-32..CR-33)

- AI: Antigravity (Swarm) · Fase: Polish Pra-Presentasi Pertemuan 13
- Selesai:
  - **Backend & Admin (CR-32..CR-33)**: migration baru `2026_11_29_200001_add_profile_photo_path_to_mitra_profiles_table` & `2026_11_29_200002_create_ratings_table` (`order_id` UNIQUE); model `Rating`, `RatingService` dengan agregasi SQL nyata `SELECT mitra_id, ROUND(AVG(rating), 1) AS average_rating, COUNT(*) AS total_reviews FROM ratings GROUP BY mitra_id` (0 rating dummy); endpoint `POST /api/orders/{order_code}/rating` (login & guest saat `completed`), `GET /api/mitra/{mitra_id}/photo` (CORS-safe), `POST /api/mitra/profile/photo`; `RegisterMitraRequest` mewajibkan `profile_photo`; `DemoAccountSeeder` membuat 3 avatar PNG lokal tanpa rating dummy; Admin `/admin/mitra` (`AdminAccountService::mitra` + `admin/mitra/index.blade.php`) menampilkan avatar foto & kolom Rating (`★ X.X (N)` atau `-`).
  - **CustAPP (CR-32..CR-33)**: `home_page.dart` menghapus baris filter chip di bawah `Pilih layanan`; `order_detail_page.dart`, `order_tracking_page.dart`, `mitra_rating_widgets.dart`, & `customer_order_action_service.dart` menampilkan foto profil & rating real mitra (`★ -` bila kosong) serta kartu interaktif `Beri Rating Mitra` (1–5 bintang + ulasan) saat pesanan `completed` (login & guest).
  - **MitraAPP (CR-32..CR-33)**: `register_page.dart` & `auth_service.dart` mewajibkan unggah foto profil wajah via multipart (`image_picker`); `main_navigation_page.dart` menghapus tombol Refresh & Logout di AppBar serta menempatkan tombol pill notifikasi `Tawaran` + badge di kanan atas (membuka `incoming_offers_sheet.dart`); `dashboard_page.dart` menampilkan foto profil, rating real, & 2 kartu KPI (`Orderan Selesai`, `Pendapatan Hari Ini`); `profile_page.dart` menampilkan foto profil (bisa diganti), rating real, dan memindahkan tombol `Keluar dari Akun` ke bagian paling bawah dengan konfirmasi.
  - **Database & Verifikasi**: `php artisan migrate:fresh --seed --force` selesai bersih; `php artisan test` -> **162 passed (1449 assertions), 0 failed**; `dart-mcp-server analyze_files` -> **No errors**; `run_tests` -> `packages/core` **19/19**, `apps/customer_app` **10/10**, `apps/mitra_app` **9/9**; scan rahasia `git diff` -> **0 temuan**.
- Keputusan baru: CR-32 & CR-33 dicatat di `docs/DECISIONS.md` dan `docs/API_CONTRACT.md`. Diskusi saran dosen (pencairan saldo Mitra & pencarian Mitra terdekat) serta analisis screenshot referensi Gojek & Urban Company disampaikan ke pemilik proyek.
- Bug diketahui: (kosong di automated tests; setelah `migrate:fresh --seed`, sesi login lama di browser perlu login ulang).
- Berikutnya: 1) Uji visual & alur penuh (register mitra wajib foto → pesan → selesai → beri rating → cek Admin `/admin/mitra`). 2) Putuskan pola desain Gojek/Urban Company mana yang ingin diimplementasikan di sesi berikutnya (jika ada). 3) Commit & push ke `origin/feat/flutter-unified`.

### 2026-11-29 · Revisi CustAPP, MitraAPP, Admin Panel, Stabilitas Offline & Riset Referensi Desain (CR-29..CR-31)

- AI: Antigravity (Swarm 5 worker) · Fase: Polish Pra-Presentasi Pertemuan 13
- Selesai:
  - **CustAPP (CR-29)**: `HomePage`, `CategoryCatalogTile`, `ServiceTile`, `PromoSection` langsung navigasi ke `BookingPage` (tanpa melalui `ServiceDetailPage`); `BookingPage` mendukung `initialService` + `categoryImageUrl` dengan loading/error+retry; `PromoSection` memakai `AppScrollBehavior` (mouse/trackpad/touch drag) + `BouncingScrollPhysics` + transisi scale/opacity + auto-slide 5 detik + indikator dot klik di bawah carousel; `CategoryCatalogTile` disederhanakan tanpa chip daftar jasa dan menampilkan foto kategori dari API (`ServiceCategory.imageUrl`) dengan fallback asset lokal.
  - **MitraAPP (CR-29)**: `apps/mitra_app/lib/ui/services_page.dart` menghapus tombol simpan luar; tombol `Simpan Pilihan Layanan` di dalam `MitraCategoryServicesPage` langsung menyimpan ke `PUT /api/mitra/services` lalu memperbarui halaman luar; mode onboarding memakai tombol `Lanjut ke Beranda Mitra`; perbaikan subtitle kategori dinamis + `AppScrollBehavior`.
  - **Admin Panel & Backend (CR-29..CR-30)**: detail pesanan (`orders/show.blade.php` + `GET /admin/orders/{id}/report-photo`) mengganti `Riwayat status` dengan kartu Bukti Foto Pekerjaan Mitra + zoom modal; migration baru `2026_11_29_100001_add_image_path_to_service_categories_table` + endpoint publik `GET /api/service-categories/{id}/photo` + upload/preview/thumbnail foto kategori di Admin (3 kategori bawaan diisi foto default tanpa menghapus data dev); penentuan harga per ukuran properti disatukan ke form `Jasa` (`admin/services/form.blade.php`) & menu `Harga Jasa` + `Add-on` dihapus dari sidebar; fitur `DELETE` aman (B-12) ditambahkan di master & akun; Dashboard dirombak ke 4 KPI (`Total Pesanan`, `Pesanan Hari Ini`, `Penghasilan Aplikasi`, `Total Mitra`), 3 grafik Canvas 100% offline (`public/js/admin-charts.js`: Bar 14 hari, Line 12 bulan, Doughnut kategori), dan export Excel multi-sheet `.xlsx` (`DashboardExportService`, `GET /admin/dashboard/export`).
  - **Stabilitas Offline (CR-31)**: hapus fetch Google/Bunny Fonts di Flutter & Admin Blade; `scripts/start-demo.ps1` ditambah auto-start MySQL Laragon, `php artisan config:clear`, optimasi Apache Windows (`HostnameLookups Off`, `AcceptFilter http none`, `max_execution_time=30`), health check API, dan flag Flutter 3.41.6 `--no-web-resources-cdn`; `backend/bootstrap/app.php` mengaktifkan `Env::disablePutenv()`; `MidtransGateway` memasang cURL connect/timeout + `MidtransPaymentService` error 502 ramah; `openMidtransSnapPopup` di `apps/customer_app/web/index.html` ditambah timeout & cleanup; `ApiClient` & `ApiException` membedakan error server lokal vs jaringan, mendeteksi SQLSTATE 2002/1045, dan melewatkan header `Authorization` pada katalog publik.
  - **Verifikasi aktual**: `php artisan migrate --force` (DONE, data dev utuh); `php artisan test` -> **160 passed (1396 assertions)**; validasi `.xlsx` 4 sheet via .NET `ZipFile` + `[xml]`; `dart-mcp-server analyze_files` (`core`, `customer_app`, `mitra_app`) -> **No errors**; `run_tests` -> `packages/core` **19/19 passed**, `apps/customer_app` **7/7 passed**, `apps/mitra_app` **6/6 passed**; PowerShell AST & Apache `httpd -t` **OK**; scan rahasia `git diff` **0 temuan**.
- Keputusan baru: CR-29, CR-30, CR-31 dicatat di `docs/DECISIONS.md` dan `docs/API_CONTRACT.md`.
- Bug diketahui: (kosong pada automated tests; perlu uji visual manual di Chrome & uji mode offline laptop oleh pemilik proyek).
- Berikutnya: 1) Uji manual semua revisi di browser (`start-demo.ps1` + `/admin`), termasuk tes mematikan Wi-Fi. 2) Kirim screenshot Figma Gojek (bila ingin lanjut diskusi desain referensi). 3) Commit & push ke `origin/feat/flutter-unified` setelah puas dengan hasil visual.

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
