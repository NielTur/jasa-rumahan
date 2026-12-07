# Referensi Sistem Pembanding & Literatur (Revisi Dosen #5)

Dokumen ini disusun untuk memenuhi masukan dosen pengampu terkait penguatan **referensi aplikasi sejenis (studi pembanding)** dan **rujukan teknis/literatur** untuk Manual Book serta presentasi Pertemuan 13.

---

## 1. Studi Pembanding Aplikasi Sejenis (Benchmark Industri Indonesia)

| Aspek Fitur | KliknClean | Pinhome Service | bTaskee | Sejasa | **KlikBeres (Proyek Kita)** |
|---|---|---|---|---|---|
| **Model Penugasan Mitra** | Penugasan terpusat | Penugasan otomatis / preferensi | Pencocokan otomatis berbasis ketersediaan | Penawaran multi-vendor | **Sequential Matching aman (`lockForUpdate`) pasca-pembayaran** |
| **Transparansi Harga** | Paket durasi / luas | Paket layanan tetap | Berdasarkan luas area & durasi | Estimasi / negosiasi | **Dihitung ulang di server berdasarkan ukuran properti & add-on** |
| **Pembayaran Non-Tunai** | Transfer / E-Wallet | Virtual Account / E-Wallet | Non-tunai & E-Wallet | Escrow / Transfer | **Midtrans Snap (QRIS, VA, E-Wallet) + verifikasi SHA-512** |
| **Komunikasi Pelanggan–Mitra** | Chat internal | Chat internal aplikasi | Chat di dalam aplikasi | Chat internal | **In-App Chat per pesanan (`order_messages`), tanpa keluar ke WA** |
| **Bukti Penyelesaian Kerja** | Checklist petugas | Konfirmasi layanan | Laporan petugas & garansi | Konfirmasi proyek | **Laporan Foto Bukti Kerja Mitra wajib sebelum konfirmasi selesai** |
| **Akses Tanpa Akun (Guest)** | Wajib login | Wajib login | Wajib login | Wajib akun | **Mendukung Guest Checkout & Lacak Kode + Nomor HP** |

### Poin Keunggulan yang Diadopsi dari Referensi:
1. **Dari bTaskee & KliknClean:** Transparansi tarif sejak awal berdasarkan ukuran properti (`property_sizes`) tanpa biaya tersembunyi, serta tampilan visual layanan yang ringkas dan bersih.
2. **Dari Pinhome Service:** Komunikasi dua arah antara Customer dan Mitra dilakukan di dalam aplikasi (*in-app chat*) setelah mitra menerima pesanan demi menjaga privasi data pelanggan.
3. **Dari Standar Operasional Cleaning Service Digital:** Kewajiban mengunggah **foto bukti hasil pengerjaan** (*photo report evidence*) oleh mitra pada tahap penyelesaian agar pelanggan memiliki dasar jelas sebelum menekan *Konfirmasi Selesai*.

---

## 2. Daftar Rujukan Resmi & Literatur Ilmiah (2024–2026)

### A. Dokumentasi Teknis Resmi (Primary Documentation)
1. **Flutter Team (Google).** (2026). *Flutter Documentation: Material 3, Adaptive Layout & Networking*. Diakses dari https://docs.flutter.dev
2. **Laravel Holdings Inc.** (2025). *Laravel 10.x Official Documentation: Database Transactions, Pessimistic Locking (`lockForUpdate`), & Sanctum API Authentication*. Diakses dari https://laravel.com/docs/10.x
3. **Midtrans (GoTo Financial).** (2026). *Midtrans Snap Technical Reference & HTTP Notification Signature Verification (SHA-512)*. Diakses dari https://docs.midtrans.com
4. **W3C Web Accessibility Initiative (WAI).** (2024). *Web Content Accessibility Guidelines (WCAG) 2.1 — Contrast Minimum (Level AA)*. Diakses dari https://www.w3.org/WAI/WCAG21/Understanding/contrast-minimum.html

### B. Rujukan Aplikasi Industri Pembanding
5. **PT KliknClean Indonesia.** (2026). *Layanan Kebersihan Rumah & Apartemen Profesional KliknClean*. Diakses dari https://www.kliknclean.com
6. **PT Properti Solusi Manajemen (Pinhome).** (2026). *Pinhome Home Service — Layanan Bersih Rumah & Perawatan Hunian*. Diakses dari https://www.pinhome.id/pinhome-service
7. **bTaskee Indonesia.** (2026). *Platform Aplikasi Jasa Kebersihan Rumah Tangga On-Demand*. Diakses dari https://www.btaskee.com/id
8. **PT Sejasa Indonesia.** (2026). *Marketplace Penyedia Jasa Rumah Tangga Terverifikasi*. Diakses dari https://www.sejasa.com

### C. Topik Literatur Penelitian Terkait (2024–2026)
9. *Membangun Job Marketplace Menggunakan Laravel dan Terintegrasi dengan Payment Gateway* (Repositori UTDI, 2026) — rujukan mekanisme *escrow* alur pembayaran di muka sebelum penugasan penyedia jasa dan validasi webhook SHA-512 Midtrans.
10. *Rancang Bangun Aplikasi Mobile Commerce Berbasis Flutter dan Laravel dengan Integrasi Payment Gateway Midtrans* (Jurnal SISTEMATIK, Desember 2025) — rujukan pemisahan arsitektur klien *mobile* Flutter (Dio REST Client) dengan *backend* Laravel + MySQL.
11. *Pengembangan Sistem Aplikasi untuk Pelaporan dan Pemantauan Kebersihan Pekerja Cleaning Service Berbasis Android* (2026) — rujukan pelaporan bukti pengerjaan lapangan menggunakan lampiran foto (*visual evidence*) sebelum penutupan tugas.
12. *Integrasi Midtrans Payment Gateway pada Sistem Transaksi Digital Menggunakan Laravel 10* (Jurnal Ilmiah BETRIK, Desember 2025) — rujukan alur pembuatan `snap_token`, halaman pembayaran `redirect_url`, dan sinkronisasi status transaksi otomatis.
