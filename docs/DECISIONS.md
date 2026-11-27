# DECISIONS: Keputusan, Celah, dan Pertanyaan Terbuka

> Dibuat 7 Nov 2026 dari pembacaan `Dokumentasi_Sistem_Marketplace_Jasa_Rumahan.md`.
> Semua baris berstatus **USULAN** sampai kelompok mengubahnya jadi **DISEPAKATI**. Ubah kolom Status langsung di file ini.
> Dokumen desain (§18 dan kesimpulan) menyebut: interval slot, batas percobaan mitra, waktu respons mitra, dan aturan refund *harus ditetapkan sebelum implementasi*. Bagian 1 mengisi itu dengan default yang bisa diubah lewat `.env`.

## 0. Pengambilalihan pengerjaan dan kondisi saat ini (14 Nov 2026)

- **ZIP adalah versi terbaru; GitHub adalah versi lama.** Jangan mengembalikan file dari GitHub lama tanpa permintaan eksplisit.
- Claude kehabisan credit bulanan; ChatGPT menjadi AI utama untuk menyelesaikan Backend Laravel.
- Batas kerja: Backend dan dokumen proyek yang terkait. **Flutter tidak boleh disentuh** tanpa instruksi eksplisit baru dari pemilik.
- Tenggat yang disebut pemilik: sekitar 3 minggu. Target utama: backend stabil, feature tests hijau, alur demo bisa dijalankan, dan dokumentasi faktual.
- Hasil test yang diberikan pemilik: `php artisan test` pada 14 Nov 2026 — 35 failed, 100 passed (135 tests; 768 assertions; 73.74 s). Ringkasan error dan kelompok perbaikan dicatat di `PROGRESS.md` dan `API_CONTRACT.md`. Ini status observasi, bukan keputusan untuk mengubah API atau aturan bisnis.
- Python file yang ada di ZIP merupakan artefak eksperimen/test Qwenn menurut pemilik; fungsi tepatnya tidak diketahui. Jangan perlakukan sebagai bagian produk atau hapus/jalankan sebelum inspeksi.

### Prioritas perbaikan terdekat (berdasarkan output test)

1. Perbaiki registrasi alias/middleware `admin` dan redirect login Admin ke `/admin/dashboard`.
2. Perbaiki filter kategori nonaktif pada katalog publik, quote, slots/order, serta katalog jasa mitra.
3. Cari akar HTTP 500 pada endpoint pemilihan jasa mitra.
4. Perbaiki lazy expiry pada guest tracking dan auto-complete yang dipicu saat riwayat/status history dibaca.
5. Jalankan test Admin terfokus, lalu test terkait katalog/mitra/order expiry, terakhir suite lengkap. Jangan klaim hijau sebelum ada output aktual.

## 1. Keputusan parameter (default usulan)

| ID | Topik | Default usulan | Status |
|---|---|---|---|
| D-01 | Zona waktu | `Asia/Jakarta`; API pakai offset `+07:00` | USULAN |
| D-02 | Slot waktu | Blok 2 jam sesuai jam operasional 08.00-20.00: 08-10, 10-12, 12-14, 14-16, 16-18, 18-20. Customer memilih slot, bukan jam bebas | USULAN |
| D-03 | Lead time minimum | Slot harus mulai ≥ 60 menit dari sekarang (`MIN_LEAD_MINUTES`, bisa dinaikkan) | USULAN |
| D-04 | Timeout respons mitra | 3 menit (`MITRA_RESPONSE_SECONDS=180`; saat demo boleh 60) | USULAN |
| D-05 | Batas percobaan mitra | 3 mitra (`MAX_MITRA_ATTEMPTS=3`), lalu pesanan `cancelled` | USULAN |
| D-06 | Batas bayar setelah mitra accept | 30 menit (`PAYMENT_EXPIRY_MINUTES=30`); lewat → `expired`, order `cancelled`, tanpa refund | USULAN |
| D-07 | Customer tidak konfirmasi selesai | Otomatis `completed` setelah 24 jam (`AUTO_COMPLETE_HOURS=24`). Admin juga bisa memaksa selesai | USULAN |
| D-08 | Refund MVP | Sistem hanya mencatat `refund_pending`. Admin memproses manual (via dashboard Midtrans) lalu menekan "tandai refunded"/"refund gagal" | USULAN |
| D-09 | `day_of_week` | Mengikuti Carbon: 0 = Minggu … 6 = Sabtu | USULAN |
| D-10 | Format `order_code` | `JR-` + 8 karakter acak huruf besar/angka tanpa karakter ambigu (tanpa 0, O, 1, I). Contoh `JR-7K2M9QXD`. Retry jika bentrok UNIQUE | USULAN |
| D-11 | `gateway_order_id` | `{order_code}-{n}`, `n` = urutan percobaan bayar. Midtrans membatasi karakter/panjang `order_id`; cek dokumen saat implementasi | USULAN |
| D-12 | Privasi di penawaran | Offer ke mitra menampilkan jasa, ukuran, add-on, jadwal, kota/wilayah. Alamat lengkap dan telepon customer baru muncul **setelah accept** | USULAN |
| D-13 | Otorisasi guest | Aksi guest (bayar, batal, konfirmasi, lacak) menyertakan `order_code` + `phone` tiap request, throttle 5 percobaan/menit per IP + kode | USULAN |
| D-14 | Format telepon | Simpan lokal `08…`; normalisasi `+62`/`62` → `0` | USULAN |
| D-15 | Persetujuan mitra | `MITRA_AUTO_APPROVE=true` saat dev/demo. `false` = admin harus approve (mitra `pending` tidak ditawari order) | USULAN |
| D-16 | Urutan kandidat mitra | Mitra eligible dengan order aktif paling sedikit di hari itu lebih dulu, sisanya acak. `service_area` (teks bebas) **tidak dipakai** matching di MVP | USULAN |
| D-17 | Uang di API | Integer rupiah | USULAN |
| D-18 | Pembaruan status ke Flutter | Polling 5-10 detik; tanpa push notification | USULAN |
| D-19 | Mitra batal setelah accept | Di luar MVP; admin menangani manual | USULAN |
| D-20 | Login admin | Nomor telepon + password (konsisten dengan role lain), akun dibuat lewat seeder | USULAN |
| D-21 | Arsitektur Flutter | Dua app terpisah + `packages/core` (model, helpers) bersama. Struktur folder mengikuti modul kuliah. Tanpa state management package | USULAN |

## 2. Celah di dokumen desain (perlu keputusan kelompok)

Dokumen desain sudah kuat di domain, relasi, dan aturan bisnis. Yang berikut belum tertutup dan akan memunculkan bug atau diskusi saat implementasi.

| ID | Celah | Dampak | Usulan |
|---|---|---|---|
| G-01 | `orders` tidak punya kolom pembatalan/penyelesaian | Tidak tahu siapa/kapan/mengapa batal; auto-complete sulit | Tambah `cancelled_at`, `cancel_reason`, `cancelled_by` (`customer`/`mitra`/`admin`/`system`), `completed_at`. Migration baru, **perlu persetujuan** |
| G-02 | `payments` tidak punya tempat payload, refund, dan notifikasi terakhir | Debug webhook dan refund sulit | Tambah `gateway_payload` (JSON), `refund_amount`, `refunded_at`. **Perlu persetujuan** |
| G-03 | `orders` tidak menyimpan snapshot nama jasa dan ukuran | Admin mengganti nama master → riwayat lama ikut berubah | Opsional: `service_name`, `property_size_name` |
| G-04 | Diagram arsitektur: Admin Dashboard → API, padahal Admin = Blade | Dua jalur logika bisnis | Blade memakai Service/Eloquent yang sama, tidak memanggil API sendiri (B-1) |
| G-05 | Guest tidak punya token, tapi harus bayar/batal/konfirmasi | Aksi guest tidak punya otorisasi | D-13 |
| G-06 | `verification_status` awal `pending` | Semua mitra baru tidak pernah dapat order → demo mati | D-15 |
| G-07 | `mitra_completed` tanpa batas waktu konfirmasi | Pesanan bisa menggantung selamanya | D-07 |
| G-08 | Slot mitra yang sudah accept tapi belum bayar | Dua order bisa mengambil slot sama | Jadwal terpakai sejak `waiting_payment` (kontrak §6.1) |
| G-09 | Pembayaran kedaluwarsa tidak punya jalur status eksplisit | Order `waiting_payment` menggantung | Kedaluwarsa → order `cancelled` (D-06) |
| G-10 | `users.id` dan `mitra_profiles.id` mudah tertukar | Data mitra salah sasaran | B-11 |
| G-11 | Telepon `UNIQUE` dan 1 role per akun | Satu orang tidak bisa jadi customer dan mitra | Diterima untuk MVP; gunakan nomor berbeda |
| G-12 | Mitra batal setelah accept tidak diatur | Customer tertahan tanpa mitra | D-19 |
| G-13 | UI/UX belum disebut (wireframe/Figma) | Hasil AI generik; poster dan video desain tidak ada bahan | Lihat Q-5 |

## 3. Pertanyaan terbuka

Cek ke **dosen** dan **kelompok** secepatnya; jawabannya mengubah rencana.

| ID | Pertanyaan | Kepada | Kenapa penting |
|---|---|---|---|
| Q-1 | Backend Laravel + Midtrans boleh, atau final project harus memakai API mockapi.io seperti di modul? | Dosen pengampu (Ade Hendini, M.Kom, tertulis di RTM) | Silabus dan modul mengajarkan mockapi.io. Kalau Laravel tidak diterima, rencana berubah total (Plan B) |
| Q-2 | Rubrik final project: seberapa besar bobot tampilan, fungsi, dan dokumen? | Dosen | RTM: kesesuaian luaran 30%, kualitas final project 50%, ketepatan waktu 20%. RTM menyebut "tampilan aplikasi" |
| Q-3 | Format luaran: template karya tulis ilmiah, durasi video, ukuran poster, format presentasi | Dosen | Ketiganya dikumpulkan bersama kode |
| Q-4 | Lingkungan demo: laptop + emulator, HP fisik, atau server online? | Kelompok | Menentukan tunnel Midtrans dan `API_BASE_URL` |
| Q-5 | Apakah sudah ada desain UI (Figma/wireframe)? | Kelompok | Tanpa desain, AI menebak tampilan; video proses desain butuh bahan |
| Q-6 | Siapa memegang: backend, customer app, mitra app, admin, dokumen, video/poster/KTI | Kelompok | Hindari semua orang menyentuh semua hal |
| Q-7 | Tanggal pasti pengumpulan dan jadwal presentasi (RTM: pertemuan 14 dan 15) | Dosen/jadwal | Menentukan hari feature freeze |

## 4. Plan B dan aturan kendali

- **Feature freeze:** akhir minggu ke-3. Setelah itu hanya perbaikan bug, tes, dokumen, dan materi luaran.
- **Pemicu Plan B:** jika akhir minggu ke-2 alur *buat order → mitra accept* belum jalan end-to-end di backend, aktifkan mode mock di Flutter (F-10) untuk menyelesaikan seluruh UI, dan demokan backend sebisanya.
- **Pemicu pemangkasan:** jika Midtrans sandbox + webhook belum stabil di hari ke-3 minggu ke-3, pakai fallback Status API. Jika masih belum, demo pembayaran memakai Midtrans Payment Simulator dan/atau `simulate-paid` (dev), dan tulis jujur di dokumen.
- **Urutan prioritas fitur** bila waktu mepet: (1) auth + katalog, (2) buat order + harga server, (3) mitra accept + progres status, (4) bayar Midtrans, (5) admin CRUD katalog/harga, (6) konfirmasi selesai, (7) guest tracking. Jangan mengorbankan (1)-(3) demi (4).


## 5. Log perubahan (CHANGE REQUEST)

Perubahan terhadap dokumen desain, skema, atau kontrak. Status: DISETUJUI = sudah masuk kode, USULAN = menunggu kelompok.

| ID | Tanggal | Area | Perubahan | Alasan | Status |
|---|---|---|---|---|---|
| CR-01 | 2026-11-09 | Skema `orders` (G-01) | Tambah `cancelled_at`, `cancel_reason`, `cancelled_by`, `completed_at` lewat migration baru | Tanpa ini tidak ada catatan siapa/kapan/kenapa batal, dan auto-complete (D-07) tidak punya waktu acuan | DISETUJUI (pemilik proyek) |
| CR-02 | 2026-11-09 | Skema `payments` (G-02) | Tambah `gateway_payload` (JSON), `refund_amount`, `refunded_at` lewat migration baru | AI_RULES B-7 mewajibkan payload mentah webhook disimpan, dan D-08 butuh catatan refund | DISETUJUI (pemilik proyek) |
| CR-03 | 2026-11-09 | Kontrak §4 objek Order | `service.name` jadi `service.service_name`, `property_size.name` jadi `property_size.size_name` | Seragam dengan katalog yang sudah jalan dan nama kolom DB | DISETUJUI |
| CR-04 | 2026-11-09 | Kontrak §2 Auth | Register customer/mitra mengembalikan `token` + `user` (201). Mitra punya `mitra_id` di `user` dan di level `data` | Aplikasi tidak perlu login ulang setelah daftar | DISETUJUI |
| CR-05 | 2026-11-09 | Kontrak §2 Auth | Akun `admin` ditolak login lewat API (403) | Admin memakai Blade (G-04) | DISETUJUI |
| CR-06 | 2026-11-09 | Kontrak §1 | Key `errors` untuk field bersarang berbentuk datar bertitik, contoh `"address.label"` | Perilaku bawaan validator Laravel | DISETUJUI |
| CR-07 | 2026-11-09 | Dokumen desain §13 `users` | Migration `users` bawaan Laravel diganti sesuai desain; `password_reset_tokens` dihapus | Login memakai telepon, tidak ada reset lewat email | DISETUJUI |
| CR-08 | 2026-11-08 | Stack | Laravel 10.50.4 (bukan 12), dipasang dengan `--no-security-blocking`; `policy.advisories.block=false` di `composer.json` | Laravel 10 sudah EOL. Hanya untuk demo lokal dan Sandbox, jangan di-deploy publik | DISETUJUI |
| CR-17 | 2026-11-24 | Skema `order_messages` & Kontrak Chat | Tambah tabel `order_messages` dan endpoint `GET/POST /orders/{code}/messages` serta `/mitra/orders/{code}/messages` | Revisi eksplisit dosen pengampu: dilarang memakai WhatsApp, wajib fitur chat di dalam aplikasi | DISETUJUI (pemilik proyek) |
| CR-18 | 2026-11-24 | Skema `orders` & Kontrak Mitra Finish | Tambah `completion_photo_path` + `completion_note` di `orders`, wajib unggah foto bukti di `POST /mitra/orders/{code}/finish`, serta signed route `/orders/{code}/report-photo` | Revisi eksplisit dosen pengampu: mitra wajib memberikan laporan berupa foto hasil pengerjaan | DISETUJUI (pemilik proyek) |
| CR-19 | 2026-11-24 | UI Customer App & Desain Eco Green | Tambah carousel Promo Spesial bergambar di Beranda, ilustrasi tiap jasa, tipografi `Plus Jakarta Sans` + `JetBrains Mono` tabular figures, dan palet 60-30-10 Eco Green | Revisi eksplisit dosen pengampu (kurangi teks, tambah ilustrasi/foto, promo di beranda) + penyelarasan desain AI Studio | DISETUJUI (pemilik proyek) |
| CR-20 | 2026-11-25 | Katalog Jasa & Onboarding Mitra | `IndonesianCatalogSeeder` (10 layanan Bahasa Indonesia dalam 3 kategori tanpa add-on aktif), maks 5 jasa per mitra (`SyncMitraServicesRequest`), jadwal default 08:00-20:00 saat register mitra, serta halaman pilih layanan langsung setelah registrasi | Revisi kelompok agar katalog berbahasa Indonesia, variasi jasa lebih banyak, dan mitra baru langsung siap menerima order | DISETUJUI (pemilik proyek) |
| CR-21 | 2026-11-25 | Validasi Registrasi Customer & Mitra | Customer: dropdown Label (`Rumah`/`Apartemen`), `province` & `city` wajib, kode pos dihapus dari UI. Mitra: `bio` dihapus dari UI, `service_area` wajib | Revisi kelompok untuk kelengkapan wilayah alamat & area layanan | DISETUJUI (pemilik proyek) |
| CR-22 | 2026-11-25 | Alamat Checkout Gaya Shopee | Endpoint `GET/POST/PUT /api/customer/addresses` + `primary_address` di `/auth/me` + kartu & halaman `Pilih Alamat` ala Shopee di `BookingPage` | Revisi kelompok agar alamat registrasi otomatis tampil saat checkout dan mudah dipilih/diubah | DISETUJUI (pemilik proyek) |
| CR-23 | 2026-11-25 | Jadwal Kedatangan Fleksibel | Waktu kedatangan fleksibel dalam jam operasional 08:00–20:00 WIB (mulai 08:00–18:00 WIB, durasi pengerjaan ± 2 jam) | Revisi kelompok agar customer bebas menentukan jam kedatangan mitra | DISETUJUI (pemilik proyek) |
| CR-24 | 2026-11-25 | Alur 2 Tahap Katalog–Layanan & Urutan Checkout + Anti-Timeout | Customer: Beranda menampilkan 3 Katalog Kategori Jasa, lalu di Detail & Checkout tersedia pemilihan layanan spesifik di dalamnya; kartu Alamat Pengerjaan dipindah setelah Jadwal Kedatangan. Mitra: alur 2 tahap (Pilih Katalog Kategori → Pilih Layanan Jasa maks 5). Sistem: CORS `max_age=86400`, Apache multi-thread di `start-demo.ps1`, lazy-load tab Mitra, & retry GET otomatis di `ApiClient` | Uji manual pemilik proyek menemukan server lama di port 8000 (404 alamat & kategori kosong), permintaan pindah posisi alamat setelah jadwal, alur kategori → layanan yang seragam antara Customer & Mitra, serta timeout cold-start pada `php -S` single-thread | DISETUJUI (pemilik proyek) |
| CR-25 | 2026-11-26 | Prioritas Matching Mitra Online, Midtrans Snap Popup, & Detail Informatif | `MatchingService` memprioritaskan mitra yang sedang aktif/online (token Sanctum dipakai ≤ 10 menit) sebelum mitra offline; `MitraOfferService` menjalankan `processAllExpired()` saat refresh; AppBar MitraApp ditambah tombol Refresh; `ServiceDetailPage` menampilkan daftar layanan informatif (nama kiri, harga kanan via `starting_price`); Midtrans Web membuka popup modal `window.snap.pay` di tab yang sama | Uji manual menemukan order sering tertahan di akun demo offline & mitra baru dari server lama tidak punya jadwal; pemilik meminta tombol refresh Mitra, detail layanan informatif, serta popup Midtrans tanpa pindah tab | DISETUJUI (pemilik proyek) |
| CR-26 | 2026-11-27 | Hapus UI Jadwal Operasional Mitra, Heartbeat Cache Online, OPcache Apache & Fix Dio Web Timeout | Hapus bagian `Jadwal Operasional` di `ProfilePage` MitraApp (diganti fokus tombol Aktif/Nonaktif di Beranda & Profil), tampilkan ringkasan layanan aktif Mitra di `Tawaran Masuk`, tambahkan heartbeat `Cache` `mitra:online:{id}` untuk prioritas matching, aktifkan PHP 8.3 OPcache pada Apache `start-demo.ps1`, dan hapus `sendTimeout` Dio Web | Uji manual pemilik proyek: jadwal harian Mitra tidak dibutuhkan karena sudah ada tombol Aktif/Nonaktif, perlu kejelasan layanan aktif agar tidak salah tes order, serta eliminasi timeout POST Dio Web dan bottleneck Windows Defender tanpa OPcache | DISETUJUI (pemilik proyek) |
| CR-27 | 2026-11-27 | Penyelarasan Desain UI/UX CustAPP & MitraAPP dengan Mockup AI Studio | Customer App: perbarui `OrderDetailPage` (Hero Card terpadu, status pencarian mitra animatif, tracker 3 langkah `Mitra OTW → Mitra Tiba → Selesai`, kartu Mitra Terverifikasi dengan `Salin No. HP` + `Chat Mitra` tanpa WhatsApp, dan foto laporan hasil kerja) serta `AccountPage` (`Akun & Riwayat Saya` dengan alamat tersimpan & riwayat pesanan langsung). Mitra App: perbarui `DashboardPage` (header Online/Offline, 3 kartu KPI nyata dari API, kartu Hero Hijau Tua `#1B4332` Penawaran Masuk langsung di Beranda dengan countdown & tombol `Tolak`/`Terima Order`, kartu Tugas Aktif dengan `Salin No. HP` + `Chat Customer` + 4 tahap pengerjaan), `ProfilePage` (kartu akun `APPROVED`, ringkasan nyata `INFORMASI PENDAPATAN MITRA` dari pesanan `completed`, input inline `Wilayah Layanan Aktif`, dan `RIWAYAT PEKERJAAN SELESAI`), serta navigasi ringkas 3 tab (`Beranda | Layanan | Profil`) tanpa fitur fiktif/backlog | Revisi desain UI/UX pemilik proyek berdasarkan 9 mockup AI Studio (palet 60-30-10 Eco Green & Warm Neutral, `Plus Jakarta Sans` + `JetBrains Mono`) dengan tetap mempertahankan revisi dosen (CR-17 Chat in-app, CR-18 Laporan Foto) dan integrasi API Laravel nyata | DISETUJUI (pemilik proyek) |
| CR-28 | 2026-11-27 | Penyelarasan Desain Admin Panel Web (Eco Green & Warm Neutral) | Tambah stylesheet `backend/public/css/admin-theme.css` dan perbarui seluruh template Blade Admin (`layouts/admin.blade.php`, `admin/auth/login.blade.php`, `admin/dashboard.blade.php`, `orders`, `payments`, `mitra`, `users`, `master`, serta badge status) dengan palet 60-30-10 Eco Green & Warm Neutral (`#1B4332`, `#2D6A4F`, `#52B788`, `#D8F3DC`, `#FAF8F5`, `#F2EDE4`) dan tipografi `Plus Jakarta Sans` + `JetBrains Mono` tabular figures | Permintaan pemilik proyek agar tampilan Admin Panel Web seragam dan semenarik Customer App serta Mitra App | DISETUJUI (pemilik proyek) |

Parameter D-xx yang sudah dipakai di kode: D-01, D-09, D-10 (belum), D-14, D-15, D-17. Statusnya di §1 tetap USULAN sampai kelompok mengubahnya.