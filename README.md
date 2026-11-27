# HomeCare — Marketplace Jasa Rumahan

Aplikasi marketplace jasa rumah tangga (**Bersih-Bersih Rumah**, **Pemotongan Rumput**, **Pemangkasan Pohon**) yang menghubungkan **Customer**, **Mitra**, dan **Admin** dalam satu ekosistem terpadu. Customer memilih kategori & layanan jasa, ukuran properti, jadwal kedatangan fleksibel (`08:00–20:00 WIB`), lalu membayar via **Midtrans (Sandbox)** sebelum sistem mencarikan mitra aktif yang sesuai.

Proyek akhir mata kuliah **Mobile Programming II (0696)**, Program Studi Sistem Informasi, Universitas Bina Sarana Informatika (UBSI).

> **Status (27 Nov 2026):** Seluruh aplikasi (**Customer App**, **Mitra App**, **Admin Panel Web**, dan **Backend REST API Laravel**) sudah selesai, terintegrasi penuh dengan **Midtrans Sandbox**, **Chat Dalam Aplikasi (In-App Chat)**, **Laporan Foto Hasil Kerja Mitra**, dan desain seragam **Eco Green & Warm Neutral**. Detail riwayat perubahan: [`docs/PROGRESS.md`](docs/PROGRESS.md) dan [`docs/DECISIONS.md`](docs/DECISIONS.md).
>
> Repo: https://github.com/NielTur/jasa-rumahan

---

## Fitur Utama

### Customer App (`apps/customer_app`)
- Bisa mencoba katalog sebagai **Guest** atau daftar/login dengan nomor telepon, lengkap dengan **Buku Alamat Tersimpan** ala Shopee (`/api/customer/addresses`).
- Pemilihan layanan 2 tahap (**Kategori Jasa → Layanan Spesifik**), ukuran properti, dan **jam kedatangan fleksibel (`08:00–18:00 WIB`)** berdurasi ± 2 jam.
- **Pembayaran Midtrans Sandbox (Snap Popup Modal)** langsung di dalam tab aplikasi tanpa pindah halaman, plus sinkronisasi status pembayaran otomatis dan `Simulasi Lunas` pada mode `APP_ENV=local`.
- **Pelacakan Pesanan 3 Tahap** (`Mitra OTW → Mitra Tiba → Selesai`), **Chat Mitra langsung di dalam aplikasi** (tanpa WhatsApp), pratinjau **Laporan Foto Hasil Kerja Mitra** (bisa di-zoom), dan konfirmasi pekerjaan selesai.

### Mitra App (`apps/mitra_app`)
- Registrasi Mitra langsung terverifikasi pada mode demo (`MITRA_AUTO_APPROVE=true`) dan memilih hingga maksimal 5 layanan jasa dari 3 kategori.
- **Beranda Mitra** dengan toggle cepat **Online/Offline**, 3 kartu KPI (*Order Selesai*, *Jasa Aktif*, *Tawaran Baru*), serta kartu **Penawaran Pesanan Masuk** lengkap dengan hitung mundur waktu respons dan tombol **Terima Order / Tolak**.
- Kelola progres pengerjaan (`Siap → OTW → Tiba → Mulai Kerja → Unggah Foto Laporan & Selesai`), **Chat Customer di dalam aplikasi**, serta **Informasi Pendapatan Mitra** & **Riwayat Pekerjaan Selesai** di tab Profil.

### Admin Panel Web (`backend/resources/views/admin`)
- Dashboard operasional Laravel Blade bertema **Eco Green & Warm Neutral** (`/admin`).
- Pengelolaan **Pesanan** (*force complete*, riwayat status), **Pembayaran Midtrans & Refund Manual**, **Verifikasi Mitra**, **Akun User**, dan **Data Master Katalog & Harga**.

---

## Arsitektur

```mermaid
flowchart TD
    C[Customer App - Flutter] --> API[Laravel REST API]
    M[Mitra App - Flutter] --> API
    A[Admin Dashboard - Laravel Blade] --> SVC[Service Layer Laravel]
    API --> SVC
    SVC --> DB[(MySQL 8.0)]
    API <--> PG[Midtrans Sandbox]
    PG -->|Webhook / Status API| API
```

Dua aplikasi Flutter berkomunikasi dengan backend melalui REST API (Dio) via shared package `packages/core`. Admin Dashboard memakai service layer Laravel yang sama dengan API.

---

## Struktur Repo

```text
jasa-rumahan/
├── README.md
├── AI_RULES.md                                         # Aturan proyek & kontrak AI
├── CLAUDE.md / AGENTS.md                               # Pointer ke AI_RULES.md
├── scripts/
│   ├── start-demo.ps1                                  # Jalankan Backend + Customer App + Mitra App + Chrome sekaligus
│   ├── restart-backend.ps1                             # Restart khusus backend Apache port 8000
│   ├── bundle-chatgpt.ps1                              # Bundel dokumen untuk review
│   └── dump-code.ps1                                   # Ekspor kode backend
├── docs/
│   ├── Dokumentasi_Sistem_Marketplace_Jasa_Rumahan.md  # Desain sistem & 16 tabel ERD
│   ├── API_CONTRACT.md                                 # Kontrak API Flutter <-> Laravel
│   ├── DECISIONS.md                                    # Parameter & Change Request (CR-01..CR-28)
│   ├── PROGRESS.md                                     # Catatan kondisi & riwayat sesi
│   └── PLAN_LANJUTAN.md                                # Rencana kerja bertahap
├── backend/                                            # Laravel 10: REST API + Admin Panel Blade
├── packages/core/                                      # Paket Flutter bersama (ApiClient, UserInfo, Models, Formatters)
└── apps/
    ├── customer_app/                                   # Aplikasi Customer (Flutter Web / Android)
    └── mitra_app/                                      # Aplikasi Mitra (Flutter Web / Android)
```

---

## Prasyarat

Lingkungan pengembangan yang direkomendasikan (Windows + Laragon + PowerShell):

| Alat | Versi teruji |
|---|---|
| PHP | 8.3.32 |
| Composer | 2.11.1 |
| Laravel / Sanctum | 10.50.4 / 3.3.3 |
| MySQL | 8.0 (Laragon) |
| Flutter / Dart | 3.41.6 / 3.11.4 |
| Browser | Google Chrome |

> [!NOTE]
> Proyek ini menggunakan Laravel 10 untuk keperluan tugas kuliah / demo lokal dan **Midtrans Sandbox**, bukan untuk deployment produksi publik (lihat `docs/DECISIONS.md` CR-08).

---

## Mulai Cepat (Setelah Download / Clone dari `main`)

### 1. Setup Awal (Cukup 1 Kali di Laptop Baru)

#### A. Siapkan Backend & Database
1. Nyalakan **MySQL** di Laragon, lalu buat database kosong bernama `jasa_rumahan` (dan `jasa_rumahan_test` jika ingin menjalankan PHPUnit test).
2. Buka PowerShell di root repo, lalu siapkan backend:

```powershell
cd backend
composer install
copy .env.example .env
php artisan key:generate
```

3. Buka file `backend/.env`, sesuaikan `DB_DATABASE=jasa_rumahan`, `DB_USERNAME`, `DB_PASSWORD`, serta isi kunci **Midtrans Sandbox** kamu (dari *Midtrans Sandbox Dashboard → Settings → Access Keys → tab Payment*, pastikan Server Key memiliki izin `Snap Checkout: Write` dan `Core API: Write`):

```env
MIDTRANS_SERVER_KEY=SB-Mid-server-xxxxxxxxxxxxxxxx
MIDTRANS_CLIENT_KEY=SB-Mid-client-xxxxxxxxxxxxxxxx
MIDTRANS_IS_PRODUCTION=false
```

4. Jalankan migrasi + data demo awal dan cache konfigurasi:

```powershell
php artisan migrate:fresh --seed
php artisan config:cache
cd ..
```

> `APP_KEY` dan key Midtrans sengaja kosong di `.env.example`. **Jangan pernah commit file `.env`** ke GitHub.

#### B. Siapkan Dependensi Flutter
Jalankan di root repo:

```powershell
cd packages/core; flutter pub get
cd ../../apps/customer_app; flutter pub get
cd ../mitra_app; flutter pub get
cd ../..
```

---

### 2. Menjalankan Semua Aplikasi Sekaligus (One-Click Demo)

Dari root folder repo (`jasa-rumahan/`), jalankan **1 perintah PowerShell** berikut:

```powershell
powershell -ExecutionPolicy Bypass -File scripts/start-demo.ps1
```

Perintah tersebut otomatis:
1. Menyalakan **Backend Laravel** di port `8000` (memprioritaskan **Apache Multi-Thread + PHP 8.3 OPcache** dari Laragon agar bebas *timeout*, atau fallback `php artisan serve`).
2. Menyalakan **Customer App** (`web-server`) di port `5001`.
3. Menyalakan **Mitra App** (`web-server`) di port `5002`.
4. Menunggu kompilasi selesai lalu membuka **1 jendela Google Chrome** dengan 2 tab:
   - **Tab 1 — Customer App:** http://127.0.0.1:5001
   - **Tab 2 — Mitra App:** http://127.0.0.1:5002
   - **Admin Panel Web (buka di tab baru):** http://127.0.0.1:8000/admin

> **Tips:** Jika ingin memuat ulang UI setelah mengubah kode Flutter saat demo berjalan, tekan huruf kapital **`R`** (*Hot Restart*) pada terminal Customer App / Mitra App, lalu tekan **`F5`** di Chrome.

#### Menjalankan di Emulator Android / HP Fisik (Opsional)
```bash
cd apps/customer_app    # atau apps/mitra_app
flutter run --dart-define=API_BASE_URL=http://10.0.2.2:8000/api
```
*(Ganti `10.0.2.2` dengan IP LAN laptop jika memakai HP fisik).*

---

### 3. Akun Demo (`migrate:fresh --seed`)

Password semua akun demo: **`password123`**

| Role | Nomor Telepon | Keterangan |
|---|---|---|
| **Admin** | `081200000001` | Login di http://127.0.0.1:8000/admin/login |
| **Customer 1** | `081200000011` | Budi Santoso (Kab. Bekasi) |
| **Customer 2** | `081200000012` | Siti Aminah (Jakarta Timur) |
| **Mitra 1** | `081200000021` | Andi Pratama (`approved`, 5 jasa aktif) |
| **Mitra 2** | `081200000022` | Dewi Lestari (`approved`, 5 jasa aktif) |
| **Mitra 3** | `081200000023` | Rudi Hartono (`approved`, 5 jasa aktif) |

---

## Konfigurasi Penting (`backend/.env`)

| Variabel | Fungsi | Default |
|---|---|---|
| `APP_TIMEZONE` | Zona waktu operasional | `Asia/Jakarta` |
| `MIDTRANS_SERVER_KEY` | Server Key Midtrans Sandbox (`Snap Checkout` + `Core API` = `Write`) | — |
| `MIDTRANS_CLIENT_KEY` | Client Key Midtrans Sandbox | — |
| `MIDTRANS_IS_PRODUCTION` | Mode Sandbox (`false`) / Production (`true`) | `false` |
| `MITRA_RESPONSE_SECONDS` | Batas waktu respons penawaran mitra (detik) | `300` |
| `MAX_MITRA_ATTEMPTS` | Maksimal mitra yang ditawari berurutan | `3` |
| `PAYMENT_EXPIRY_MINUTES` | Batas waktu bayar pesanan (menit) | `30` |
| `AUTO_COMPLETE_HOURS` | Auto-selesai setelah mitra unggah laporan foto (jam) | `24` |
| `MIN_LEAD_MINUTES` | Jarak minimum jadwal dari waktu pemesanan (menit) | `60` |
| `MITRA_AUTO_APPROVE` | Mitra baru langsung `approved` pada mode demo | `true` |
| `APP_ENV` | `local` mengaktifkan tombol `Simulasi Lunas` dev cadangan | `local` |

> Setiap kali mengubah isi `backend/.env` saat memakai mode `config:cache`, jalankan ulang `php artisan config:cache` di folder `backend`.

---

## Pengujian Otomatis

```powershell
# Backend (Laravel PHPUnit — membutuhkan database jasa_rumahan_test)
cd backend
php artisan test

# Flutter (analisis statis + widget test)
dart analyze packages/core apps/customer_app apps/mitra_app
cd apps/customer_app; flutter test
cd ../mitra_app; flutter test
```

---

## Tim & Pengampu

- **Mata Kuliah:** Mobile Programming II (0696) — Sistem Informasi, Universitas BSI
- **Dosen Pengampu:** Ade Hendini, M.Kom.
- **Repository:** https://github.com/NielTur/jasa-rumahan
