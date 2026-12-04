# API Contract: Marketplace Jasa Rumahan

> **Status: DRAFT v0.1 (7 Nov 2026).** Dibekukan jadi v1.0 di akhir Fase P0, setelah direview AI kedua dan disetujui kelompok.
> Kontrak ini mengalahkan ingatan/asumsi AI. Mau mengubah? Ajukan CHANGE REQUEST (`AI_RULES.md` §9).
> Contoh JSON lengkap per endpoint diisi bertahap di P0-P2 oleh AI backend, bukan ditebak di sini. Yang tertulis di sini adalah **bentuk dan aturan** yang harus sama di Laravel dan Flutter.

## Status pengerjaan dan hasil verifikasi terbaru (14 Nov 2026)

Kontrak endpoint dan aturan bisnis di bawah tetap menjadi acuan. Hasil `php artisan test` yang dijalankan pemilik proyek pada 14 Nov 2026 **belum hijau**: 135 tests, 100 passed, 35 failed, 768 assertions (durasi 73.74 s). Hasil ini adalah status implementasi yang diamati, bukan perubahan kontrak.

Kelompok kegagalan yang perlu ditangani di Backend:

- Admin Blade: error `Target class [admin] does not exist` pada banyak feature tests (middleware alias/registrasi Admin); login user yang sudah authenticated diarahkan ke `/home`, padahal test/kontrak mengharapkan `/admin/dashboard`.
- Katalog: service di kategori nonaktif masih terakses (response 200 padahal test mengharapkan 404/422); endpoint mitra services merespons 500.
- Mitra setup: memilih/mengubah daftar jasa merespons 500.
- Order expiry: guest tracking tidak memproses pembayaran/order yang melewati batas waktu (status masih `waiting_payment`); auto-complete pada riwayat customer/status history belum terpantul (masih `mitra_completed`).

Jangan mengubah ekspektasi kontrak atau menurunkan kualitas test hanya untuk membuat suite hijau. Telusuri akar masalah di implementasi, lakukan perubahan minimal, lalu jalankan test terfokus dan `php artisan test` penuh. Output ini diberikan langsung oleh pemilik; belum ada hasil perbaikan terverifikasi.

## 1. Konvensi umum

| Hal            | Aturan                                                                                                                                                                                                                                           |
| -------------- | ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------ |
| Base URL       | `{host}/api` (emulator Android: `http://10.0.2.2:8000/api`)                                                                                                                                                                                      |
| Auth           | `Authorization: Bearer <token>` (Laravel Sanctum). Endpoint publik dan guest tanpa token                                                                                                                                                         |
| Header         | Selalu kirim `Accept: application/json`                                                                                                                                                                                                          |
| Sukses         | `{ "success": true, "message": "...", "data": ... }`                                                                                                                                                                                             |
| Gagal          | `{ "success": false, "message": "...", "errors": { "field": ["pesan"] } }` (`errors` hanya untuk 422)                                                                                                                                            |
| Status code    | 200 OK · 201 dibuat · 401 belum login/token salah · 403 role/akses salah · 404 tidak ada (juga untuk guest tidak cocok) · 409 konflik state (jadwal bentrok, order sudah diambil mitra lain, transisi tidak valid) · 422 validasi · 429 throttle |
| Pagination     | `?page=1&per_page=15` → `data: [...]`, `meta: { current_page, last_page, per_page, total }`                                                                                                                                                      |
| Waktu          | ISO 8601 + offset WIB, mis. `2026-11-20T10:00:00+07:00`                                                                                                                                                                                          |
| Uang           | **integer rupiah** (`150000`), bukan string/float                                                                                                                                                                                                |
| ID             | integer. `mitra_id` = `mitra_profiles.id`; `user_id` = `users.id` (jangan tertukar)                                                                                                                                                              |
| Telepon        | string format lokal `08…` (normalisasi `+62`/`62` → `0`)                                                                                                                                                                                         |
| Penamaan field | `snake_case`, sama dengan nama kolom DB bila ada padanannya                                                                                                                                                                                      |

## 2. Auth

| Method | Path                      | Akses  | Isi utama                                                                                                                  |
| ------ | ------------------------- | ------ | -------------------------------------------------------------------------------------------------------------------------- |
| POST   | `/auth/register/customer` | publik | `full_name`, `phone`, `password`, `password_confirmation`, `address` (`label` [`Rumah`\|`Apartemen`], `province`, `city`, `full_address`, `postal_code?`, `address_notes?`) |
| POST   | `/auth/register/mitra`    | publik | `multipart/form-data`: `full_name`, `phone`, `password`, `password_confirmation`, `service_area`, `profile_photo` (**wajib**, foto wajah `jpg/jpeg/png/webp` maks 5 MB, CR-33), `bio?` |
| POST   | `/auth/login`             | publik | `phone`, `password` → `token`, `user`, `mitra_id?`                                                                                                                          |
| POST   | `/auth/logout`            | login  |                                                                                                                                                                             |
| GET    | `/auth/me`                | login  | profil + `primary_address` (customer) + `mitra_id` (mitra)                                                                                                                  |

Catatan: register mitra membuat `users` + `mitra_profiles` + jadwal ketersediaan default 7 hari (`08:00–20:00` WIB, CR-20) dalam satu transaksi. `verification_status` awal mengikuti `MITRA_AUTO_APPROVE` (DECISIONS D-15).

## 3. Katalog (publik)

| Method | Path                                 | Isi utama                                                                                                          |
| ------ | ------------------------------------ | ------------------------------------------------------------------------------------------------------------------ |
| GET    | `/service-categories`                | kategori aktif (termasuk `image_url` opsional, CR-29)                                                              |
| GET    | `/service-categories/{id}/photo`     | berkas gambar foto kategori publik (header CORS + `Cache-Control`, CR-29)                                          |
| GET    | `/services?category_id=`             | jasa aktif                                                                                                         |
| GET    | `/services/{id}`                     | detail jasa + `addons[]` aktif + `prices[]` (per `property_size`, dikelompokkan per `property_type`)               |
| GET    | `/property-types`                    | jenis properti aktif + `sizes[]`                                                                                   |
| GET    | `/slots?service_id=&date=YYYY-MM-DD` | daftar slot hari itu: `start`, `end`, `available` (ada ≥ 1 mitra eligible yang bebas)                              |
| POST   | `/orders/quote`                      | `service_id` (atau `service_ids[]` berisi 1–3 ID jasa unik, CR-34), `property_size_id`, `addons[{service_addon_id, quantity}]` → rincian harga + `services[]` (tidak menyimpan apa pun) |

## 4. Pesanan, pembayaran, guest

Akses pesanan: **login** (pemilik) atau **guest** dengan `order_code` + `phone` pada body/query.

| Method | Path                                      | Akses              | Isi utama                                                                                                                                                                                             |
| ------ | ----------------------------------------- | ------------------ | ----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| GET    | `/customer/addresses`                     | login customer     | daftar buku alamat customer (`Utama` lebih dulu, CR-22)                                                                                                                                               |
| POST   | `/customer/addresses`                     | login customer     | tambah alamat baru (`label`, `province`, `city`, `full_address`, `address_notes?`, `is_primary?`)                                                                                                     |
| PUT    | `/customer/addresses/{id}`                | login customer     | ubah alamat milik customer / jadikan alamat utama (`is_primary`)                                                                                                                                      |
| POST   | `/orders`                                 | guest/login        | `service_id` (atau `service_ids[]` 1–3 ID jasa unik, CR-34), `property_size_id`, `addons[]`, `scheduled_at` (jam fleksibel dalam operasional 08:00–20:00 WIB, CR-23), `customer_name`, `customer_phone`, `service_address`, `address_notes?`, `customer_note?`, `customer_address_id?` → order + `order_code` |
| POST   | `/orders/track`                           | guest              | `order_code`, `phone` → order                                                                                                                                                                         |
| GET    | `/orders/{order_code}`                    | login (pemilik)    | order                                                                                                                                                                                                 |
| GET    | `/customer/orders`                        | login customer     | riwayat (paginasi)                                                                                                                                                                                    |
| GET    | `/orders/{order_code}/status-history`     | pemilik/guest      | riwayat status                                                                                                                                                                                        |
| POST   | `/orders/{order_code}/cancel`             | pemilik/guest      | `reason?`                                                                                                                                                                                             |
| POST   | `/orders/{order_code}/confirm-completion` | pemilik/guest      | hanya dari `mitra_completed`                                                                                                                                                                          |
| POST   | `/orders/{order_code}/rating`             | pemilik/guest      | beri rating bintang `1..5` + `review?` untuk mitra; hanya saat `completed` & 1x per order (409 jika ganda, CR-32)                                                                                      |
| POST   | `/orders/{order_code}/payments`           | pemilik/guest      | membuat transaksi Snap → `snap_token`, `redirect_url`, `expired_at`. Hanya dari `waiting_payment`                                                                                                     |
| GET    | `/orders/{order_code}/payment`            | pemilik/guest      | status bayar terbaru. Jika `pending`, backend boleh menanyakan Midtrans Status API                                                                                                                    |
| POST   | `/webhooks/midtrans`                      | publik + signature | notifikasi Midtrans (lihat §7)                                                                                                                                                                        |

Guest: `order_code` + `phone` dikirim di setiap request (stateless), dengan throttle (DECISIONS D-13).

### Bentuk objek Order (response)

```json
{
  "order_code": "JR-7K2M9QXD",
  "order_status": "waiting_payment",
  "tracking_stage": "waiting",
  "service": { "id": 1, "service_name": "Bersih Rumah Menyeluruh, Menyapu & Mengepel Lantai" },
  "services": [
    { "service_id": 1, "service_name": "Bersih Rumah Menyeluruh", "price": 150000, "duration_minutes": 120 }
  ],
  "property_size": { "id": 2, "size_name": "Rumah Sedang" },
  "scheduled_at": "2026-11-20T10:00:00+07:00",
  "duration_minutes": 120,
  "customer": { "name": "Budi", "phone": "081234567890" },
  "service_address": "Jl. Contoh No. 1, Bekasi",
  "address_notes": null,
  "customer_note": null,
  "pricing": {
    "service_price": 150000,
    "addons_total": 50000,
    "total_price": 200000
  },
  "addons": [
    {
      "name": "Pembersihan Sofa",
      "unit_price": 50000,
      "quantity": 1,
      "subtotal": 50000
    }
  ],
  "mitra": { "mitra_id": 3, "full_name": "Sari", "phone": "08..." },
  "payment": {
    "payment_status": "pending",
    "amount": 200000,
    "payment_method": null,
    "expired_at": "2026-11-20T09:30:00+07:00"
  },
  "created_at": "2026-11-19T20:00:00+07:00"
}
```

`mitra` dan `payment` bernilai `null` selama belum ada. Telepon mitra tampil ke customer setelah mitra ditetapkan.

## 5. Mitra

| Method    | Path                                | Isi utama                                                                     |
| --------- | ----------------------------------- | ----------------------------------------------------------------------------- |
| GET / PUT | `/mitra/profile`                    | `bio`, `service_area`, `is_available`, plus `photo_url`, `average_rating`, `total_reviews` (CR-32/CR-33)      |
| POST      | `/mitra/profile/photo`              | unggah/perbarui foto profil wajah mitra (`multipart/form-data` field `profile_photo`, CR-33)                  |
| GET       | `/mitra/{mitra_id}/photo`           | (publik) sajian berkas foto profil mitra bebas CORS (`Cache-Control`, CR-33)                                  |
| GET       | `/mitra/services`                   | semua jasa katalog aktif + `category_name` + flag `selected`                  |
| PUT       | `/mitra/services`                   | `service_ids[]` (maks 5 jasa per mitra, CR-20; yang dilepas jadi `inactive`)  |
| GET / PUT | `/mitra/availabilities`             | daftar `day_of_week` (0=Minggu), `start_time`, `end_time`, `is_active`        |
| GET       | `/mitra/offers`                     | penawaran berstatus `offered` (+ `services[]` untuk multi-jasa CR-34; tanpa telepon/alamat lengkap D-12; memicu handoff aman bila order tertahan di akun demo offline CR-35) |
| POST      | `/mitra/offers/{attempt_id}/accept` | 409 jika sudah diambil/kedaluwarsa/bentrok                                    |
| POST      | `/mitra/offers/{attempt_id}/reject` |                                                                               |
| GET       | `/mitra/notifications`              | daftar 30 pengingat jadwal terbaru + `unread_count` (memicu lazy dispatch H-1 & Hari-H ≥ 08:00 WIB, CR-38) |
| POST      | `/mitra/notifications/{id}/read`    | tandai 1 pengingat milik Mitra sudah dibaca (`404` jika bukan miliknya) → `{ id, read_at, is_read, unread_count }` (CR-38) |
| POST      | `/mitra/notifications/read-all`     | tandai semua pengingat unread milik Mitra sudah dibaca → `{ updated_count, unread_count: 0 }` (CR-38) |
| GET       | `/mitra/orders?status=`             | pesanan yang ditugaskan (paginasi)                                            |
| GET       | `/mitra/orders/{order_code}`        | detail (alamat lengkap + telepon customer tampil di sini)                     |
| POST      | `/mitra/orders/{order_code}/depart` | `confirmed → on_the_way`                                                      |
| POST      | `/mitra/orders/{order_code}/arrive` | `on_the_way → arrived`                                                        |
| POST      | `/mitra/orders/{order_code}/start`  | `arrived → in_progress`                                                       |
| POST      | `/mitra/orders/{order_code}/finish` | `in_progress → mitra_completed`                                               |

Khusus development (hanya `APP_ENV=local`): `POST /dev/orders/{order_code}/simulate-paid` untuk menguji alur mitra sebelum Midtrans siap. Tidak boleh aktif di luar local.

## 6. Status pesanan

### 6.1 Transisi yang diizinkan

| Dari                                 | Ke                            | Pelaku            | Syarat                                                             |
| ------------------------------------ | ----------------------------- | ----------------- | ------------------------------------------------------------------ |
| (baru)                               | `pending` → `searching_mitra` | sistem            | dalam request yang sama saat order dibuat                          |
| `searching_mitra`                    | `waiting_payment`             | mitra             | accept lolos B-5                                                   |
| `searching_mitra`                    | `cancelled`                   | sistem / customer | batas percobaan habis / customer batal                             |
| `waiting_payment`                    | `confirmed`                   | sistem            | pembayaran `paid` terverifikasi                                    |
| `waiting_payment`                    | `cancelled`                   | sistem / customer | bayar kedaluwarsa atau gagal final / customer batal (tanpa refund) |
| `confirmed`                          | `on_the_way`                  | mitra             | pembayaran `paid`                                                  |
| `on_the_way`                         | `arrived`                     | mitra             |                                                                    |
| `arrived`                            | `in_progress`                 | mitra             |                                                                    |
| `in_progress`                        | `mitra_completed`             | mitra             |                                                                    |
| `mitra_completed`                    | `completed`                   | customer / sistem | konfirmasi customer, atau otomatis setelah N jam (D-07)            |
| `confirmed`, `on_the_way`, `arrived` | `cancelled`                   | customer / admin  | pembayaran → `refund_pending` (D-08)                               |

Transisi lain **ditolak** dengan 409. Setiap transisi menulis `order_status_histories`.
Jadwal mitra dianggap terpakai sejak `waiting_payment` sampai `completed`/`cancelled`.

### 6.2 `tracking_stage` (turunan untuk UI customer, dokumen desain §11.2)

| `order_status`                         | `tracking_stage`        | Label UI                 |
| -------------------------------------- | ----------------------- | ------------------------ |
| `pending`, `searching_mitra`           | `searching`             | Mencari mitra            |
| `waiting_payment`                      | `waiting`               | Menunggu pembayaran      |
| `confirmed`                            | `confirmed`             | Pesanan Dikonfirmasi     |
| `on_the_way`, `arrived`, `in_progress` | `working`               | Pengerjaan               |
| `mitra_completed`                      | `awaiting_confirmation` | Menunggu konfirmasi Anda |
| `completed`                            | `done`                  | Selesai                  |
| `cancelled`                            | `cancelled`             | Dibatalkan               |

## 7. Pembayaran Midtrans

- Snap dibuat dari backend (library resmi PHP `midtrans/midtrans-php`). `gross_amount` = integer rupiah = `payments.amount`.
- `payments.payment_status` dipetakan dari `transaction_status` Midtrans (verifikasi ulang ke dokumen Midtrans saat implementasi):

| Dari Midtrans                                        | `payment_status` kita |
| ---------------------------------------------------- | --------------------- |
| `settlement`; `capture` dengan `fraud_status=accept` | `paid`                |
| `pending`                                            | `pending`             |
| `deny`, `cancel`, `failure`                          | `failed`              |
| `expire`                                             | `expired`             |
| `refund`, `partial_refund`                           | `refunded`            |

- Urutan penanganan notifikasi: validasi signature → cari payment lewat `gateway_order_id` → abaikan jika status baru "lebih mundur" dari yang tersimpan → cocokkan amount → update (dalam transaksi) → jika `paid` dan order `waiting_payment`, panggil `OrderStatusService` ke `confirmed` → balas 200.
- Webhook butuh URL publik. Untuk dev lokal pakai tunnel (ngrok / Cloudflare Tunnel), atau gunakan fallback Status API.

## 8. Admin (Laravel Blade, bukan API)

Rute web di bawah `/admin` (guard `web`): `login`, `dashboard` (+ `GET /admin/dashboard/export` untuk unduh Excel `.xlsx`), dan pengelolaan `users`, `mitra`, `service-categories` (termasuk upload foto kategori), `services` (termasuk penentuan harga per ukuran properti inline), `property-types`, `property-sizes`, `orders` (+ `GET /admin/orders/{id}/report-photo` untuk foto bukti kerja mitra, serta `POST /admin/orders/{id}/send-reminder` untuk tombol `Simulasi Kirim Pengingat ke Mitra` & kartu riwayat `Pengingat Jadwal Mitra` di `/admin/orders/{id}`, CR-38), serta `payments` (CR-30). Menu `Harga Jasa` dan `Add-on` dilepas dari sidebar Admin. Fitur `DELETE` tersedia namun tetap patuh B-12: data master/akun yang sudah terpakai transaksi atau masih punya relasi anak ditolak dengan pesan error dan diarahkan memakai tombol `Nonaktifkan`.

## 9. Command terjadwal

| Command                         | Fungsi                                                                   | Jadwal     |
| ------------------------------- | ------------------------------------------------------------------------ | ---------- |
| `orders:process-expired-offers` | tandai attempt `expired` lalu tawarkan ke mitra berikutnya atau batalkan | tiap menit |
| `payments:expire-pending`       | `pending` yang lewat `expired_at` → `expired`; order → `cancelled`       | tiap menit |
| `orders:auto-complete`          | `mitra_completed` yang lewat N jam → `completed`                         | tiap jam   |
| `mitra:send-schedule-reminders` | buat notifikasi pengingat jadwal H-1 & Hari-H ≥ 08:00 WIB untuk order `confirmed` (idempoten, CR-38) | tiap 15 menit |

Logika yang sama dipanggil secara lazy dari endpoint baca (B-15).

## 10. Contoh respons (dari backend yang sudah berjalan)

### 10.1 Auth

`POST /auth/login` → 200

```json
{
  "success": true,
  "message": "Login berhasil.",
  "data": {
    "token": "3|xxxxxxxx",
    "user": {
      "user_id": 4,
      "full_name": "Andi Pratama",
      "phone": "081200000021",
      "email": null,
      "role": "mitra",
      "account_status": "active",
      "mitra_id": 1,
      "verification_status": "approved"
    },
    "mitra_id": 1
  }
}
```

- Untuk customer, `mitra_id` dan `verification_status` tidak ada.
- `mitra_id` di level `data` dan di dalam `user` isinya sama. Flutter cukup pakai salah satu.
- `POST /auth/register/customer` dan `/register/mitra` mengembalikan bentuk yang sama dengan status **201**, jadi aplikasi tidak perlu login ulang.
- `GET /auth/me` mengembalikan objek `user` saja (tanpa `token`).
- Admin ditolak login lewat API (403).

### 10.2 Error validasi (422)

```json
{
  "success": false,
  "message": "Data yang dikirim tidak valid.",
  "errors": {
    "full_name": ["Nama lengkap wajib diisi."],
    "address.label": ["Label alamat wajib diisi."]
  }
}
```

Key field bersarang berbentuk **datar bertitik** (`"address.label"`), bukan objek bersarang. `ApiClient` Flutter harus membaca `errors` sebagai `Map<String, List<String>>`.

Error bisnis (401, 403, 404, 409, 422 dari service) hanya punya `success` dan `message`, tanpa `errors`.

### 10.3 Katalog

`GET /service-categories` → `data: [ { "id": 1, "category_name": "Bersih-Bersih Rumah", "description": "...", "image_url": "http://127.0.0.1:8000/api/service-categories/1/photo?v=..." } ]` (`image_url` bernilai `null` jika kategori belum memiliki foto, CR-29).

`GET /services/{id}` → 200

```json
{
  "id": 1,
  "category_id": 1,
  "service_name": "Home Cleaning",
  "description": "Pembersihan menyeluruh lantai, kamar, dapur, dan kamar mandi.",
  "duration_minutes": 120,
  "addons": [
    {
      "id": 1,
      "addon_name": "Pembersihan Sofa",
      "description": null,
      "price": 50000
    }
  ],
  "prices": [
    {
      "property_type_id": 1,
      "type_name": "Rumah",
      "sizes": [
        {
          "property_size_id": 2,
          "size_name": "Rumah Sedang",
          "min_area": 46,
          "max_area": 90,
          "price": 150000
        }
      ]
    }
  ]
}
```

- `GET /services` (daftar) isinya sama tanpa `addons` dan `prices`.
- `GET /property-types` → `[ { "id", "type_name", "sizes": [ { "id", "size_name", "min_area", "max_area" } ] } ]`
- Jasa yang tidak ada atau nonaktif → 404.

### 10.4 Quote

`POST /orders/quote`

```json
{
  "service_id": 1,
  "property_size_id": 2,
  "addons": [
    { "service_addon_id": 1, "quantity": 1 },
    { "service_addon_id": 2, "quantity": 2 }
  ]
}
```

→ 200

```json
{
  "service_id": 1,
  "service_name": "Home Cleaning",
  "property_size_id": 2,
  "size_name": "Rumah Sedang",
  "duration_minutes": 120,
  "addons": [
    {
      "service_addon_id": 1,
      "name": "Pembersihan Sofa",
      "unit_price": 50000,
      "quantity": 1,
      "subtotal": 50000
    }
  ],
  "pricing": {
    "service_price": 150000,
    "addons_total": 120000,
    "total_price": 270000
  }
}
```

- `quantity` default 1, maksimal 20. `addons` boleh kosong atau dihilangkan.
- 422 jika: jasa atau ukuran tidak aktif, kombinasi jasa + ukuran tidak punya harga aktif, atau ada add-on yang bukan milik jasa itu.
- `/orders/quote` tidak menyimpan apa pun.

### 10.5 Chat di Aplikasi per Pesanan (CR-17)

- `GET /orders/{order_code}/messages` (Customer login dengan token, atau Guest dengan query `?phone=08...`)
- `POST /orders/{order_code}/messages` (`{ "body": "...", "phone": "08..." }`) → 201
- `GET /mitra/orders/{order_code}/messages` (Mitra pemilik pesanan)
- `POST /mitra/orders/{order_code}/messages` (`{ "body": "..." }`) → 201
- Pengiriman pesan (`can_send = true`) hanya diizinkan pada status `confirmed`, `on_the_way`, `arrived`, `in_progress`, dan `mitra_completed`. Di luar itu pengiriman dibalas **409**, namun riwayat tetap bisa dibaca pada `completed`/`cancelled`.

### 10.6 Laporan Foto Penyelesaian Mitra (CR-18)

- `POST /mitra/orders/{order_code}/finish` (`multipart/form-data`):
  - `photo`: wajib berkas gambar (`jpg`, `jpeg`, `png`, `webp`, maks 5 MB)
  - `completion_note`: opsional, teks maks 500 karakter
- Objek `Order` menyertakan `completion_report: { "photo_url": ".../api/orders/{code}/report-photo?sig=...", "note": "..." }` (bernilai `null` sebelum mitra menyelesaikan pekerjaan).

### 10.7 Buku Alamat Customer, Batas 5 Jasa Mitra, dan Jam Kedatangan Fleksibel (CR-20..CR-23)

- `GET /customer/addresses` → `data: [ { "id": 1, "label": "Rumah", "province": "Jawa Barat", "city": "Bekasi", "full_address": "Jl. Ahmad Yani No. 12", "address_notes": "Pagar hijau", "is_primary": true } ]`
- `POST /customer/addresses` dan `PUT /customer/addresses/{id}` menerima `label` (`Rumah` | `Apartemen`), `province`, `city`, `full_address`, `address_notes?`, `is_primary?`.
- `PUT /mitra/services` membatasi maksimal **5** layanan aktif per mitra (`422` jika `service_ids` melebihi 5 item).
- `POST /orders` menerima `scheduled_at` fleksibel pada rentang operasional `08:00–20:00 WIB` (jam kedatangan `08:00–18:00 WIB` untuk durasi pengerjaan ± 120 menit).

### 10.8 Notifikasi Pengingat Jadwal Mitra (CR-38)

- `GET /mitra/notifications` → 200 (`auth:sanctum` + `role:mitra`, memicu lazy dispatch H-1 & Hari-H ≥ 08:00 WIB untuk Mitra tersebut):
  ```json
  {
    "success": true,
    "message": "OK",
    "data": {
      "unread_count": 1,
      "items": [
        {
          "id": 12,
          "order_code": "JR-7K2M9QXD",
          "type": "schedule_reminder_manual",
          "title": "Pengingat Jadwal · #JR-7K2M9QXD",
          "body": "Jadwal 05 Des 2026, 10:00 WIB: layanan Bersih Rumah Menyeluruh untuk Budi. Simulasi pengingat dari Admin.",
          "triggered_by": "admin",
          "scheduled_at": "2026-12-05T10:00:00+07:00",
          "read_at": null,
          "is_read": false,
          "created_at": "2026-12-04T16:20:00+07:00"
        }
      ]
    }
  }
  ```
- Nilai `type`: `schedule_reminder_h1` (otomatis H-1, idempoten per `order_id`), `schedule_reminder_today` (otomatis Hari-H ≥ 08:00 WIB, idempoten per `order_id`), dan `schedule_reminder_manual` (simulasi Admin melalui `POST /admin/orders/{id}/send-reminder`, boleh dipicu berulang untuk demo pada status `confirmed`, `on_the_way`, `arrived`, `in_progress`).
- `POST /mitra/notifications/{id}/read` → `data: { "id": 12, "read_at": "2026-12-04T16:21:00+07:00", "is_read": true, "unread_count": 0 }` (`404` jika tidak ditemukan / milik Mitra lain).
- `POST /mitra/notifications/read-all` → `data: { "updated_count": 2, "unread_count": 0 }`.
