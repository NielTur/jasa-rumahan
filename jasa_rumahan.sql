-- phpMyAdmin SQL Dump
-- version 5.2.0
-- https://www.phpmyadmin.net/
--
-- Host: localhost
-- Waktu pembuatan: 15 Des 2026 pada 08.16
-- Versi server: 8.0.30
-- Versi PHP: 8.3.32

SET SQL_MODE = "NO_AUTO_VALUE_ON_ZERO";
START TRANSACTION;
SET time_zone = "+00:00";


/*!40101 SET @OLD_CHARACTER_SET_CLIENT=@@CHARACTER_SET_CLIENT */;
/*!40101 SET @OLD_CHARACTER_SET_RESULTS=@@CHARACTER_SET_RESULTS */;
/*!40101 SET @OLD_COLLATION_CONNECTION=@@COLLATION_CONNECTION */;
/*!40101 SET NAMES utf8mb4 */;

--
-- Database: `jasa_rumahan`
--

-- --------------------------------------------------------

--
-- Struktur dari tabel `customer_addresses`
--

CREATE TABLE `customer_addresses` (
  `id` bigint UNSIGNED NOT NULL,
  `customer_id` bigint UNSIGNED NOT NULL,
  `address_label` varchar(50) COLLATE utf8mb4_unicode_ci NOT NULL,
  `recipient_name` varchar(100) COLLATE utf8mb4_unicode_ci NOT NULL,
  `recipient_phone` varchar(20) COLLATE utf8mb4_unicode_ci NOT NULL,
  `full_address` text COLLATE utf8mb4_unicode_ci NOT NULL,
  `city` varchar(100) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `province` varchar(100) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `postal_code` varchar(10) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `is_primary` tinyint(1) NOT NULL DEFAULT '0',
  `created_at` timestamp NULL DEFAULT NULL,
  `updated_at` timestamp NULL DEFAULT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

--
-- Dumping data untuk tabel `customer_addresses`
--

INSERT INTO `customer_addresses` (`id`, `customer_id`, `address_label`, `recipient_name`, `recipient_phone`, `full_address`, `city`, `province`, `postal_code`, `is_primary`, `created_at`, `updated_at`) VALUES
(1, 2, 'Rumah', 'Budi Santoso', '081200000011', 'Jl. Mawar Blok A3 No. 12, Bekasi Timur', 'Kab. Bekasi', 'Jawa Barat', NULL, 1, '2026-11-29 12:08:11', '2026-11-29 12:08:11'),
(2, 3, 'Apartemen', 'Siti Aminah', '081200000012', 'Apartemen Sentra Timur Tower Green Lt. 8 No. 12', 'Jakarta Timur', 'DKI Jakarta', NULL, 1, '2026-11-29 12:08:11', '2026-11-29 12:08:11'),
(3, 7, 'Rumah', 'jay', '088888888888', 'Jl. Ifolia HY 2, Pusaka Rakyat', 'Bekasi', 'Jawa Barat', NULL, 1, '2026-12-01 10:59:10', '2026-12-01 10:59:10'),
(4, 9, 'Rumah', 'Bambang', '081234567890', 'Jalan Kaliabang Tengah', 'Bekasi', 'Jawa barat', NULL, 1, '2026-12-02 04:24:39', '2026-12-02 04:24:39'),
(5, 11, 'Rumah', 'Yehezz', '087754354037', 'Jl Lumbu Barat No128', 'Kota Bekasi', 'Jawa Barat', NULL, 1, '2026-12-08 03:24:39', '2026-12-08 03:24:39'),
(6, 14, 'Rumah', 'Akbar', '085123456789', 'Jalan Tipar Cakung no. 2', 'Jakarta Timur', 'DKI Jakarta', NULL, 1, '2026-12-09 16:23:15', '2026-12-09 16:23:15'),
(7, 15, 'Rumah', 'ciyoo', '08123456789', 'Jl. Jend. Ahmad Yani No. 13, RT 004/RW 005, Kel. Marga Jaya, Kec. Bekasi Selatan, Kota Bekasi, Jawa Barat 17141', 'kota bekasi', 'jawa barat', NULL, 1, '2026-12-13 05:27:29', '2026-12-13 05:27:29'),
(8, 16, 'Rumah', 'ciyo', '0812345678910', 'jl galaxy', 'kota bekasi', 'jawa barat', NULL, 1, '2026-12-14 12:57:23', '2026-12-14 12:57:23'),
(9, 19, 'Rumah', 'coba', '0812355555', 'jalan galaxy', 'kota bekasi', 'jawa barat', NULL, 1, '2026-12-14 18:33:29', '2026-12-14 18:33:29');

-- --------------------------------------------------------

--
-- Struktur dari tabel `failed_jobs`
--

CREATE TABLE `failed_jobs` (
  `id` bigint UNSIGNED NOT NULL,
  `uuid` varchar(255) COLLATE utf8mb4_unicode_ci NOT NULL,
  `connection` text COLLATE utf8mb4_unicode_ci NOT NULL,
  `queue` text COLLATE utf8mb4_unicode_ci NOT NULL,
  `payload` longtext COLLATE utf8mb4_unicode_ci NOT NULL,
  `exception` longtext COLLATE utf8mb4_unicode_ci NOT NULL,
  `failed_at` timestamp NOT NULL DEFAULT CURRENT_TIMESTAMP
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- --------------------------------------------------------

--
-- Struktur dari tabel `migrations`
--

CREATE TABLE `migrations` (
  `id` int UNSIGNED NOT NULL,
  `migration` varchar(255) COLLATE utf8mb4_unicode_ci NOT NULL,
  `batch` int NOT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

--
-- Dumping data untuk tabel `migrations`
--

INSERT INTO `migrations` (`id`, `migration`, `batch`) VALUES
(1, '2014_10_12_000000_create_users_table', 1),
(2, '2019_08_19_000000_create_failed_jobs_table', 1),
(3, '2019_12_14_000001_create_personal_access_tokens_table', 1),
(4, '2026_11_08_100001_create_customer_addresses_table', 1),
(5, '2026_11_08_100002_create_mitra_profiles_table', 1),
(6, '2026_11_08_100003_create_mitra_availabilities_table', 1),
(7, '2026_11_08_100004_create_service_categories_table', 1),
(8, '2026_11_08_100005_create_services_table', 1),
(9, '2026_11_08_100006_create_mitra_services_table', 1),
(10, '2026_11_08_100007_create_property_types_table', 1),
(11, '2026_11_08_100008_create_property_sizes_table', 1),
(12, '2026_11_08_100009_create_service_prices_table', 1),
(13, '2026_11_08_100010_create_service_addons_table', 1),
(14, '2026_11_08_100011_create_orders_table', 1),
(15, '2026_11_08_100012_create_order_addons_table', 1),
(16, '2026_11_08_100013_create_order_mitra_attempts_table', 1),
(17, '2026_11_08_100014_create_payments_table', 1),
(18, '2026_11_08_100015_create_order_status_histories_table', 1),
(19, '2026_11_09_162542_add_cancel_and_completion_columns_to_orders', 1),
(20, '2026_11_09_162543_add_gateway_payload_and_refund_to_payments', 1),
(21, '2026_11_24_200001_create_order_messages_table', 1),
(22, '2026_11_24_200002_add_completion_report_to_orders_table', 1),
(23, '2026_11_29_100001_add_image_path_to_service_categories_table', 1),
(24, '2026_11_29_200001_add_profile_photo_path_to_mitra_profiles_table', 1),
(25, '2026_11_29_200002_create_ratings_table', 1),
(26, '2026_12_02_100001_create_order_services_table', 2),
(27, '2026_12_02_200001_standardize_apartment_property_sizes', 3),
(28, '2026_12_04_100001_create_mitra_notifications_table', 4),
(29, '2026_12_14_100001_add_mitra_no_show_reports_and_sanctions', 5);

-- --------------------------------------------------------

--
-- Struktur dari tabel `mitra_availabilities`
--

CREATE TABLE `mitra_availabilities` (
  `id` bigint UNSIGNED NOT NULL,
  `mitra_id` bigint UNSIGNED NOT NULL,
  `day_of_week` tinyint UNSIGNED NOT NULL,
  `start_time` time NOT NULL,
  `end_time` time NOT NULL,
  `is_active` tinyint(1) NOT NULL DEFAULT '1'
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

--
-- Dumping data untuk tabel `mitra_availabilities`
--

INSERT INTO `mitra_availabilities` (`id`, `mitra_id`, `day_of_week`, `start_time`, `end_time`, `is_active`) VALUES
(1, 1, 0, '08:00:00', '20:00:00', 1),
(2, 1, 1, '08:00:00', '20:00:00', 1),
(3, 1, 2, '08:00:00', '20:00:00', 1),
(4, 1, 3, '08:00:00', '20:00:00', 1),
(5, 1, 4, '08:00:00', '20:00:00', 1),
(6, 1, 5, '08:00:00', '20:00:00', 1),
(7, 1, 6, '08:00:00', '20:00:00', 1),
(8, 2, 0, '08:00:00', '20:00:00', 1),
(9, 2, 1, '08:00:00', '20:00:00', 1),
(10, 2, 2, '08:00:00', '20:00:00', 1),
(11, 2, 3, '08:00:00', '20:00:00', 1),
(12, 2, 4, '08:00:00', '20:00:00', 1),
(13, 2, 5, '08:00:00', '20:00:00', 1),
(14, 2, 6, '08:00:00', '20:00:00', 1),
(15, 3, 0, '08:00:00', '20:00:00', 1),
(16, 3, 1, '08:00:00', '20:00:00', 1),
(17, 3, 2, '08:00:00', '20:00:00', 1),
(18, 3, 3, '08:00:00', '20:00:00', 1),
(19, 3, 4, '08:00:00', '20:00:00', 1),
(20, 3, 5, '08:00:00', '20:00:00', 1),
(21, 3, 6, '08:00:00', '20:00:00', 1),
(22, 4, 0, '08:00:00', '20:00:00', 1),
(23, 4, 1, '08:00:00', '20:00:00', 1),
(24, 4, 2, '08:00:00', '20:00:00', 1),
(25, 4, 3, '08:00:00', '20:00:00', 1),
(26, 4, 4, '08:00:00', '20:00:00', 1),
(27, 4, 5, '08:00:00', '20:00:00', 1),
(28, 4, 6, '08:00:00', '20:00:00', 1),
(29, 5, 0, '08:00:00', '20:00:00', 1),
(30, 5, 1, '08:00:00', '20:00:00', 1),
(31, 5, 2, '08:00:00', '20:00:00', 1),
(32, 5, 3, '08:00:00', '20:00:00', 1),
(33, 5, 4, '08:00:00', '20:00:00', 1),
(34, 5, 5, '08:00:00', '20:00:00', 1),
(35, 5, 6, '08:00:00', '20:00:00', 1),
(36, 6, 0, '08:00:00', '20:00:00', 1),
(37, 6, 1, '08:00:00', '20:00:00', 1),
(38, 6, 2, '08:00:00', '20:00:00', 1),
(39, 6, 3, '08:00:00', '20:00:00', 1),
(40, 6, 4, '08:00:00', '20:00:00', 1),
(41, 6, 5, '08:00:00', '20:00:00', 1),
(42, 6, 6, '08:00:00', '20:00:00', 1),
(43, 7, 0, '08:00:00', '20:00:00', 1),
(44, 7, 1, '08:00:00', '20:00:00', 1),
(45, 7, 2, '08:00:00', '20:00:00', 1),
(46, 7, 3, '08:00:00', '20:00:00', 1),
(47, 7, 4, '08:00:00', '20:00:00', 1),
(48, 7, 5, '08:00:00', '20:00:00', 1),
(49, 7, 6, '08:00:00', '20:00:00', 1),
(50, 8, 0, '08:00:00', '20:00:00', 1),
(51, 8, 1, '08:00:00', '20:00:00', 1),
(52, 8, 2, '08:00:00', '20:00:00', 1),
(53, 8, 3, '08:00:00', '20:00:00', 1),
(54, 8, 4, '08:00:00', '20:00:00', 1),
(55, 8, 5, '08:00:00', '20:00:00', 1),
(56, 8, 6, '08:00:00', '20:00:00', 1),
(57, 9, 0, '08:00:00', '20:00:00', 1),
(58, 9, 1, '08:00:00', '20:00:00', 1),
(59, 9, 2, '08:00:00', '20:00:00', 1),
(60, 9, 3, '08:00:00', '20:00:00', 1),
(61, 9, 4, '08:00:00', '20:00:00', 1),
(62, 9, 5, '08:00:00', '20:00:00', 1),
(63, 9, 6, '08:00:00', '20:00:00', 1);

-- --------------------------------------------------------

--
-- Struktur dari tabel `mitra_notifications`
--

CREATE TABLE `mitra_notifications` (
  `id` bigint UNSIGNED NOT NULL,
  `mitra_id` bigint UNSIGNED NOT NULL,
  `order_id` bigint UNSIGNED DEFAULT NULL,
  `type` varchar(40) COLLATE utf8mb4_unicode_ci NOT NULL,
  `title` varchar(160) COLLATE utf8mb4_unicode_ci NOT NULL,
  `body` text COLLATE utf8mb4_unicode_ci NOT NULL,
  `scheduled_for` timestamp NULL DEFAULT NULL,
  `triggered_by` varchar(20) COLLATE utf8mb4_unicode_ci NOT NULL DEFAULT 'system',
  `read_at` timestamp NULL DEFAULT NULL,
  `created_at` timestamp NULL DEFAULT NULL,
  `updated_at` timestamp NULL DEFAULT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

--
-- Dumping data untuk tabel `mitra_notifications`
--

INSERT INTO `mitra_notifications` (`id`, `mitra_id`, `order_id`, `type`, `title`, `body`, `scheduled_for`, `triggered_by`, `read_at`, `created_at`, `updated_at`) VALUES
(1, 5, 12, 'schedule_reminder_h1', 'Pengingat Jadwal Besok · #JR-G2F9MTFK', 'Besok pukul 17:00 WIB Anda memiliki jadwal Bersih Rumah Menyeluruh untuk Bambang. Pastikan perlengkapan siap.', '2026-12-05 10:00:00', 'system', '2026-12-04 11:43:35', '2026-12-04 11:03:12', '2026-12-04 11:43:35'),
(2, 5, 12, 'schedule_reminder_h1', 'Pengingat Jadwal Besok · #JR-G2F9MTFK', 'Besok pukul 17:00 WIB Anda memiliki jadwal Bersih Rumah Menyeluruh untuk Bambang. Pastikan perlengkapan siap.', '2026-12-05 10:00:00', 'system', '2026-12-04 11:43:32', '2026-12-04 11:03:12', '2026-12-04 11:43:32'),
(3, 5, 12, 'schedule_reminder_manual', 'Pengingat Jadwal · #JR-G2F9MTFK', 'Jadwal 05 Des 2026, 17:00 WIB: layanan Bersih Rumah Menyeluruh untuk Bambang. Simulasi pengingat dari Admin (Admin Jasa Rumahan).', '2026-12-05 10:00:00', 'admin', '2026-12-04 11:43:29', '2026-12-04 11:05:53', '2026-12-04 11:43:29'),
(4, 7, 16, 'schedule_reminder_h1', 'Pengingat Jadwal Besok · #JR-57DMQZEG', 'Besok pukul 10:00 WIB Anda memiliki jadwal Bersih Rumah Menyeluruh untuk jay. Pastikan perlengkapan siap.', '2026-12-10 03:00:00', 'system', '2026-12-09 02:18:02', '2026-12-09 02:12:12', '2026-12-09 02:18:02'),
(5, 7, 21, 'schedule_reminder_h1', 'Pengingat Jadwal Besok · #JR-DLSYPYUD', 'Besok pukul 09:00 WIB Anda memiliki jadwal Bersih Rumah Menyeluruh untuk Akbar. Pastikan perlengkapan siap.', '2026-12-10 02:00:00', 'system', '2026-12-09 16:23:46', '2026-12-09 14:18:07', '2026-12-09 16:23:46'),
(6, 5, 11, 'schedule_reminder_today', 'Pengingat Jadwal Hari Ini · #JR-8QFSJLHL', 'Hari ini pukul 17:00 WIB Anda dijadwalkan mengerjakan Menyapu & Mengepel Lantai, Bersih Rumah Menyeluruh untuk Bambang. Harap bersiap tepat waktu.', '2026-12-13 10:00:00', 'system', NULL, '2026-12-13 02:46:59', '2026-12-13 02:46:59'),
(7, 7, 25, 'schedule_reminder_today', 'Pengingat Jadwal Hari Ini · #JR-NE8H48KA', 'Hari ini pukul 13:00 WIB Anda dijadwalkan mengerjakan Bersih Rumah Menyeluruh untuk Akbar. Harap bersiap tepat waktu.', '2026-12-14 06:00:00', 'system', '2026-12-14 10:39:57', '2026-12-14 02:16:40', '2026-12-14 10:39:57'),
(8, 7, 27, 'schedule_reminder_h1', 'Pengingat Jadwal Besok · #JR-DPKV93XT', 'Besok pukul 10:00 WIB Anda memiliki jadwal Bersih Rumah Menyeluruh, Menyapu & Mengepel Lantai untuk Akbar. Pastikan perlengkapan siap.', '2026-12-15 03:00:00', 'system', NULL, '2026-12-14 10:41:48', '2026-12-14 10:41:48'),
(9, 8, 33, 'schedule_reminder_h1', 'Pengingat Jadwal Besok · #JR-7GKHJSMR', 'Besok pukul 09:00 WIB Anda memiliki jadwal Bersih Rumah Menyeluruh untuk ciyo. Pastikan perlengkapan siap.', '2026-12-15 02:00:00', 'system', '2026-12-14 14:09:26', '2026-12-14 14:08:21', '2026-12-14 14:09:26');

-- --------------------------------------------------------

--
-- Struktur dari tabel `mitra_profiles`
--

CREATE TABLE `mitra_profiles` (
  `id` bigint UNSIGNED NOT NULL,
  `user_id` bigint UNSIGNED NOT NULL,
  `bio` text COLLATE utf8mb4_unicode_ci,
  `service_area` varchar(255) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `profile_photo_path` varchar(255) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `verification_status` varchar(20) COLLATE utf8mb4_unicode_ci NOT NULL,
  `is_available` tinyint(1) NOT NULL DEFAULT '1',
  `violation_count` int UNSIGNED NOT NULL DEFAULT '0',
  `last_violation_at` timestamp NULL DEFAULT NULL,
  `created_at` timestamp NULL DEFAULT NULL,
  `updated_at` timestamp NULL DEFAULT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

--
-- Dumping data untuk tabel `mitra_profiles`
--

INSERT INTO `mitra_profiles` (`id`, `user_id`, `bio`, `service_area`, `profile_photo_path`, `verification_status`, `is_available`, `violation_count`, `last_violation_at`, `created_at`, `updated_at`) VALUES
(1, 4, NULL, 'Bekasi dan sekitarnya', 'mitra-photos/demo-andi-pratama.png', 'approved', 1, 0, NULL, '2026-11-29 12:08:11', '2026-11-29 12:08:11'),
(2, 5, NULL, 'Bekasi dan Jakarta Timur', 'mitra-photos/demo-dewi-lestari.png', 'approved', 1, 0, NULL, '2026-11-29 12:08:12', '2026-11-29 12:08:12'),
(3, 6, NULL, 'Bekasi, Bogor, Depok', 'mitra-photos/demo-rudi-hartono.png', 'approved', 1, 0, NULL, '2026-11-29 12:08:12', '2026-11-29 12:08:12'),
(4, 8, NULL, 'Bekasi', 'mitra-photos/YsKvzRqVFPEIMEZYJDojf6FRR0pq9y3cBF5ozkq3.jpg', 'approved', 1, 0, NULL, '2026-12-01 11:00:51', '2026-12-01 11:00:51'),
(5, 10, NULL, 'Bekasi', 'mitra-photos/2Za5qKs35FxSxLGKIZu8OllAEg6FiMT115CZaYSj.png', 'approved', 1, 0, NULL, '2026-12-02 04:26:19', '2026-12-02 04:26:19'),
(6, 12, NULL, 'Bekasi', 'mitra-photos/5Jf0cDPunWe3bOPVRl3KRqgYEpmf8eYaAkkpIwkQ.jpg', 'approved', 1, 0, NULL, '2026-12-08 03:26:12', '2026-12-08 03:26:12'),
(7, 13, NULL, 'Bekasi', 'mitra-photos/Y0P5VBvNFthHMy5cUgwqi4QR6pvOs9vEVPlvy3MX.jpg', 'approved', 0, 0, NULL, '2026-12-09 02:02:17', '2026-12-14 14:10:51'),
(8, 17, NULL, 'bekasi selatan', 'mitra-photos/qBJJ8bTqu4ePaAnZKxFbzfyd3MspBSGQtHMeehvr.jpg', 'approved', 1, 0, NULL, '2026-12-14 13:59:59', '2026-12-14 14:05:53'),
(9, 18, NULL, 'bekasi', 'mitra-photos/ix0wL38NuibTuY0rH7WuULLvgnIo5Nc9s0ALZkJc.jpg', 'approved', 1, 0, NULL, '2026-12-14 15:14:28', '2026-12-14 15:14:28');

-- --------------------------------------------------------

--
-- Struktur dari tabel `mitra_reports`
--

CREATE TABLE `mitra_reports` (
  `id` bigint UNSIGNED NOT NULL,
  `order_id` bigint UNSIGNED NOT NULL,
  `mitra_id` bigint UNSIGNED NOT NULL,
  `reported_by_user_id` bigint UNSIGNED DEFAULT NULL,
  `reporter_phone` varchar(30) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `reason` text COLLATE utf8mb4_unicode_ci NOT NULL,
  `status` varchar(20) COLLATE utf8mb4_unicode_ci NOT NULL DEFAULT 'open',
  `sanction_applied` varchar(40) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `admin_note` text COLLATE utf8mb4_unicode_ci,
  `resolved_by` bigint UNSIGNED DEFAULT NULL,
  `resolved_at` timestamp NULL DEFAULT NULL,
  `created_at` timestamp NULL DEFAULT NULL,
  `updated_at` timestamp NULL DEFAULT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- --------------------------------------------------------

--
-- Struktur dari tabel `mitra_services`
--

CREATE TABLE `mitra_services` (
  `id` bigint UNSIGNED NOT NULL,
  `mitra_id` bigint UNSIGNED NOT NULL,
  `service_id` bigint UNSIGNED NOT NULL,
  `status` varchar(20) COLLATE utf8mb4_unicode_ci NOT NULL,
  `created_at` timestamp NOT NULL DEFAULT CURRENT_TIMESTAMP
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

--
-- Dumping data untuk tabel `mitra_services`
--

INSERT INTO `mitra_services` (`id`, `mitra_id`, `service_id`, `status`, `created_at`) VALUES
(1, 1, 1, 'active', '2026-11-29 12:08:11'),
(2, 1, 2, 'active', '2026-11-29 12:08:11'),
(3, 1, 3, 'active', '2026-11-29 12:08:11'),
(4, 1, 4, 'active', '2026-11-29 12:08:11'),
(5, 1, 5, 'active', '2026-11-29 12:08:11'),
(6, 2, 3, 'active', '2026-11-29 12:08:12'),
(7, 2, 4, 'active', '2026-11-29 12:08:12'),
(8, 2, 5, 'active', '2026-11-29 12:08:12'),
(9, 2, 6, 'active', '2026-11-29 12:08:12'),
(10, 2, 7, 'active', '2026-11-29 12:08:12'),
(11, 3, 1, 'active', '2026-11-29 12:08:12'),
(12, 3, 2, 'active', '2026-11-29 12:08:12'),
(13, 3, 3, 'active', '2026-11-29 12:08:12'),
(14, 3, 4, 'active', '2026-11-29 12:08:12'),
(15, 3, 5, 'active', '2026-11-29 12:08:12'),
(16, 4, 1, 'active', '2026-12-01 11:01:09'),
(17, 4, 5, 'active', '2026-12-01 11:01:09'),
(18, 4, 4, 'active', '2026-12-01 11:01:09'),
(19, 5, 1, 'active', '2026-12-02 04:26:45'),
(20, 5, 5, 'active', '2026-12-02 04:26:45'),
(21, 5, 7, 'active', '2026-12-02 04:26:45'),
(22, 5, 4, 'active', '2026-12-02 04:26:45'),
(23, 5, 6, 'active', '2026-12-02 04:26:45'),
(24, 6, 1, 'active', '2026-12-08 03:26:24'),
(25, 6, 4, 'active', '2026-12-08 03:26:24'),
(26, 6, 5, 'active', '2026-12-08 03:26:24'),
(27, 6, 6, 'active', '2026-12-08 03:26:24'),
(28, 6, 7, 'active', '2026-12-08 03:26:24'),
(29, 7, 1, 'active', '2026-12-09 02:02:38'),
(30, 7, 4, 'active', '2026-12-09 02:02:38'),
(31, 7, 5, 'active', '2026-12-09 02:02:38'),
(32, 7, 6, 'inactive', '2026-12-09 02:02:38'),
(33, 7, 7, 'inactive', '2026-12-09 02:02:38'),
(34, 7, 9, 'active', '2026-12-09 02:02:52'),
(35, 7, 2, 'inactive', '2026-12-09 02:02:58'),
(36, 7, 3, 'inactive', '2026-12-09 02:06:20'),
(37, 7, 8, 'active', '2026-12-09 02:06:56'),
(38, 8, 1, 'active', '2026-12-14 14:03:02'),
(39, 8, 2, 'active', '2026-12-14 14:39:57'),
(40, 8, 8, 'active', '2026-12-14 14:39:57'),
(41, 8, 9, 'active', '2026-12-14 14:39:57'),
(42, 8, 5, 'active', '2026-12-14 14:45:45'),
(43, 9, 1, 'active', '2026-12-14 15:15:11'),
(44, 9, 4, 'active', '2026-12-14 15:15:11');

-- --------------------------------------------------------

--
-- Struktur dari tabel `orders`
--

CREATE TABLE `orders` (
  `id` bigint UNSIGNED NOT NULL,
  `order_code` varchar(30) COLLATE utf8mb4_unicode_ci NOT NULL,
  `customer_id` bigint UNSIGNED DEFAULT NULL,
  `customer_address_id` bigint UNSIGNED DEFAULT NULL,
  `mitra_id` bigint UNSIGNED DEFAULT NULL,
  `service_id` bigint UNSIGNED NOT NULL,
  `property_size_id` bigint UNSIGNED NOT NULL,
  `scheduled_at` datetime NOT NULL,
  `duration_minutes` int UNSIGNED DEFAULT NULL,
  `customer_name` varchar(100) COLLATE utf8mb4_unicode_ci NOT NULL,
  `customer_phone` varchar(20) COLLATE utf8mb4_unicode_ci NOT NULL,
  `service_address` text COLLATE utf8mb4_unicode_ci NOT NULL,
  `address_notes` text COLLATE utf8mb4_unicode_ci,
  `service_price` decimal(12,2) NOT NULL,
  `addons_total` decimal(12,2) NOT NULL,
  `total_price` decimal(12,2) NOT NULL,
  `order_status` varchar(30) COLLATE utf8mb4_unicode_ci NOT NULL,
  `customer_note` text COLLATE utf8mb4_unicode_ci,
  `cancelled_at` datetime DEFAULT NULL,
  `cancel_reason` text COLLATE utf8mb4_unicode_ci,
  `cancelled_by` varchar(20) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `completed_at` datetime DEFAULT NULL,
  `completion_photo_path` varchar(255) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `completion_note` text COLLATE utf8mb4_unicode_ci,
  `created_at` timestamp NULL DEFAULT NULL,
  `updated_at` timestamp NULL DEFAULT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

--
-- Dumping data untuk tabel `orders`
--

INSERT INTO `orders` (`id`, `order_code`, `customer_id`, `customer_address_id`, `mitra_id`, `service_id`, `property_size_id`, `scheduled_at`, `duration_minutes`, `customer_name`, `customer_phone`, `service_address`, `address_notes`, `service_price`, `addons_total`, `total_price`, `order_status`, `customer_note`, `cancelled_at`, `cancel_reason`, `cancelled_by`, `completed_at`, `completion_photo_path`, `completion_note`, `created_at`, `updated_at`) VALUES
(1, 'JR-9S6YAQQF', 9, 4, NULL, 1, 1, '2026-12-07 10:00:00', 120, 'Bambang', '081234567890', 'Jalan Kaliabang Tengah, Bekasi, Jawa barat', NULL, '100000.00', '0.00', '100000.00', 'cancelled', NULL, '2026-12-02 11:39:05', 'Dibatalkan oleh customer.', 'customer', NULL, NULL, NULL, '2026-12-02 04:31:23', '2026-12-02 04:39:05'),
(2, 'JR-HBK9LFTV', 9, 4, NULL, 4, 1, '2026-12-02 13:00:00', 120, 'Bambang', '081234567890', 'Jalan Kaliabang Tengah, Bekasi, Jawa barat', NULL, '75000.00', '0.00', '75000.00', 'cancelled', NULL, '2026-12-02 11:48:31', 'Dibatalkan oleh customer.', 'customer', NULL, NULL, NULL, '2026-12-02 04:43:28', '2026-12-02 04:48:31'),
(3, 'JR-C4YZCX35', 9, 4, NULL, 1, 1, '2026-12-14 09:00:00', 180, 'Bambang', '081234567890', 'Jalan Kaliabang Tengah, Bekasi, Jawa barat', NULL, '255000.00', '0.00', '255000.00', 'cancelled', NULL, '2026-12-02 13:52:40', 'Dibatalkan oleh customer.', 'customer', NULL, NULL, NULL, '2026-12-02 06:52:00', '2026-12-02 06:52:40'),
(4, 'JR-3ZZWK8XR', 9, 4, NULL, 1, 3, '2026-12-20 09:00:00', 180, 'Bambang', '081234567890', 'Jalan Kaliabang Tengah, Bekasi, Jawa barat', NULL, '510000.00', '0.00', '510000.00', 'cancelled', NULL, '2026-12-02 13:56:22', 'Dibatalkan oleh customer.', 'customer', NULL, NULL, NULL, '2026-12-02 06:55:19', '2026-12-02 06:56:22'),
(5, 'JR-J895MNTV', 9, 4, NULL, 1, 1, '2026-12-13 09:00:00', 180, 'Bambang', '081234567890', 'Jalan Kaliabang Tengah, Bekasi, Jawa barat', NULL, '255000.00', '0.00', '255000.00', 'cancelled', NULL, '2026-12-02 14:02:04', 'Dibatalkan oleh customer.', 'customer', NULL, NULL, NULL, '2026-12-02 07:00:02', '2026-12-02 07:02:04'),
(6, 'JR-BC424V46', 9, 4, NULL, 1, 1, '2026-12-13 09:00:00', 150, 'Bambang', '081234567890', 'Jalan Kaliabang Tengah, Bekasi, Jawa barat', NULL, '175000.00', '0.00', '175000.00', 'cancelled', NULL, '2026-12-02 18:20:49', 'Dibatalkan oleh customer.', 'customer', NULL, NULL, NULL, '2026-12-02 11:19:17', '2026-12-02 11:20:49'),
(7, 'JR-AVP8Q2B5', 9, 4, 5, 1, 1, '2026-12-06 10:00:00', 120, 'Bambang', '081234567890', 'Jalan Kaliabang Tengah, Bekasi, Jawa barat', NULL, '100000.00', '0.00', '100000.00', 'completed', NULL, NULL, NULL, NULL, '2026-12-03 08:21:15', 'order-reports/jr-avp8q2b5-pvnjh2nw.jpg', 'sudah donne yahhh', '2026-12-03 01:17:06', '2026-12-03 01:21:15'),
(8, 'JR-943E3DKW', 9, 4, NULL, 1, 1, '2026-12-03 10:00:00', 120, 'Bambang', '081234567890', 'Jalan Kaliabang Tengah, Bekasi, Jawa barat', NULL, '100000.00', '0.00', '100000.00', 'cancelled', NULL, '2026-12-03 08:59:32', 'Dibatalkan oleh customer.', 'customer', NULL, NULL, NULL, '2026-12-03 01:59:05', '2026-12-03 01:59:32'),
(9, 'JR-HJPWJZW8', 9, 4, NULL, 1, 4, '2026-12-03 11:00:00', 150, 'Bambang', '081234567890', 'Jalan Kaliabang Tengah, Bekasi, Jawa barat', NULL, '160000.00', '0.00', '160000.00', 'cancelled', NULL, '2026-12-03 09:01:41', 'Tidak ada mitra yang menerima pesanan.', 'system', NULL, NULL, NULL, '2026-12-03 02:01:00', '2026-12-03 02:01:41'),
(10, 'JR-9CCYHYT9', 9, 4, 5, 1, 1, '2026-12-27 10:00:00', 180, 'Bambang', '081234567890', 'Jalan Kaliabang Tengah, Bekasi, Jawa barat', NULL, '255000.00', '0.00', '255000.00', 'completed', NULL, NULL, NULL, NULL, '2026-12-04 15:10:26', 'order-reports/jr-9ccyhyt9-hjlpp9lm.jpg', 'selesai', '2026-12-04 08:08:22', '2026-12-04 08:10:26'),
(11, 'JR-8QFSJLHL', 9, 4, 5, 4, 1, '2026-12-13 17:00:00', 150, 'Bambang', '081234567890', 'Jalan Kaliabang Tengah, Bekasi, Jawa barat', NULL, '175000.00', '0.00', '175000.00', 'confirmed', NULL, NULL, NULL, NULL, NULL, NULL, NULL, '2026-12-04 08:11:57', '2026-12-04 08:12:14'),
(12, 'JR-G2F9MTFK', 9, 4, 5, 1, 4, '2026-12-05 17:00:00', 120, 'Bambang', '081234567890', 'Jalan Kaliabang Tengah, Bekasi, Jawa barat', NULL, '80000.00', '0.00', '80000.00', 'confirmed', NULL, NULL, NULL, NULL, NULL, NULL, NULL, '2026-12-04 08:12:58', '2026-12-04 08:13:12'),
(13, 'JR-CJADFQQA', 11, 5, NULL, 7, 3, '2026-12-08 12:00:00', 120, 'Yehezz', '087754354037', 'Jl Lumbu Barat No128, Kota Bekasi, Jawa Barat', NULL, '175000.00', '0.00', '175000.00', 'cancelled', NULL, '2026-12-08 10:26:43', 'Dibatalkan oleh customer.', 'customer', NULL, NULL, NULL, '2026-12-08 03:25:12', '2026-12-08 03:26:43'),
(14, 'JR-QE5UXL4F', 11, 5, NULL, 1, 2, '2026-12-08 12:00:00', 120, 'Yehezz', '087754354037', 'Jl Lumbu Barat No128, Kota Bekasi, Jawa Barat', NULL, '150000.00', '0.00', '150000.00', 'cancelled', NULL, '2026-12-08 11:22:43', 'Batas waktu pembayaran habis.', 'system', NULL, NULL, NULL, '2026-12-08 03:26:59', '2026-12-08 04:22:43'),
(15, 'JR-CN9X4ASL', 11, 5, NULL, 1, 6, '2026-12-08 17:00:00', 180, 'Yehezz', '087754354037', 'Jl Lumbu Barat No128, Kota Bekasi, Jawa Barat', 'hitam', '445000.00', '0.00', '445000.00', 'cancelled', NULL, '2026-12-14 18:42:49', 'Batas waktu pembayaran habis.', 'system', NULL, NULL, NULL, '2026-12-08 04:23:35', '2026-12-14 11:42:49'),
(16, 'JR-57DMQZEG', 7, 3, 7, 1, 1, '2026-12-10 10:00:00', 120, 'jay', '088888888888', 'Jl. Ifolia HY 2, Pusaka Rakyat, Bekasi, Jawa Barat', NULL, '100000.00', '0.00', '100000.00', 'completed', NULL, NULL, NULL, NULL, '2026-12-09 21:05:30', 'order-reports/jr-57dmqzeg-rcsaxsjn.jpg', NULL, '2026-12-09 02:10:00', '2026-12-09 14:05:30'),
(17, 'JR-GDFXHXNK', 9, 4, 7, 1, 1, '2026-12-13 11:00:00', 120, 'Bambang', '081234567890', 'Jalan Kaliabang Tengah, Bekasi, Jawa barat', NULL, '100000.00', '0.00', '100000.00', 'completed', NULL, NULL, NULL, NULL, '2026-12-09 21:06:41', 'order-reports/jr-gdfxhxnk-uwwa7qeu.jpg', 'mitra cape komandan', '2026-12-09 02:15:12', '2026-12-09 14:06:41'),
(18, 'JR-WXWW8Y79', 9, 4, 7, 1, 1, '2026-12-11 09:00:00', 120, 'Bambang', '081234567890', 'Jalan Kaliabang Tengah, Bekasi, Jawa barat', NULL, '100000.00', '0.00', '100000.00', 'completed', NULL, NULL, NULL, NULL, '2026-12-09 21:07:32', 'order-reports/jr-wxww8y79-dvw1d9tn.jpg', NULL, '2026-12-09 14:03:27', '2026-12-09 14:07:32'),
(19, 'JR-RLMX3WDU', 9, 4, 7, 4, 1, '2026-12-11 09:00:00', 150, 'Bambang', '081234567890', 'Jalan Kaliabang Tengah, Bekasi, Jawa barat', NULL, '175000.00', '0.00', '175000.00', 'completed', NULL, NULL, NULL, NULL, '2026-12-09 21:11:03', 'order-reports/jr-rlmx3wdu-iu7hn4vm.jpg', 'Mitra kecapean', '2026-12-09 14:08:56', '2026-12-09 14:11:03'),
(20, 'JR-ZF86UPWE', NULL, NULL, NULL, 4, 4, '2026-12-11 09:00:00', 120, 'akbar', '08512345678', 'Jln Tipar Cakung no. 10, Jakarta Timur, DKI Jakarta', NULL, '65000.00', '0.00', '65000.00', 'cancelled', NULL, '2026-12-09 21:16:23', 'Dibatalkan oleh customer.', 'customer', NULL, NULL, NULL, '2026-12-09 14:15:30', '2026-12-09 14:16:23'),
(21, 'JR-DLSYPYUD', NULL, NULL, 7, 1, 6, '2026-12-10 09:00:00', 120, 'Akbar', '08512345678', 'Jalan mangga besar no. 11, Jakarta Timur, DKI Jakarta', NULL, '160000.00', '0.00', '160000.00', 'confirmed', NULL, NULL, NULL, NULL, NULL, NULL, NULL, '2026-12-09 14:17:17', '2026-12-09 14:18:06'),
(22, 'JR-68MTZ9RB', 15, 7, NULL, 4, 1, '2026-12-13 14:00:00', 120, 'ciyoo', '08123456789', 'Jl. Jend. Ahmad Yani No. 13, RT 004/RW 005, Kel. Marga Jaya, Kec. Bekasi Selatan, Kota Bekasi, Jawa Barat 17141, kota bekasi, jawa barat', NULL, '75000.00', '0.00', '75000.00', 'cancelled', NULL, '2026-12-13 13:30:57', 'Batas waktu pembayaran habis.', 'system', NULL, NULL, NULL, '2026-12-13 05:28:03', '2026-12-13 06:30:57'),
(23, 'JR-K3J7TYSQ', 15, 7, NULL, 4, 3, '2026-12-13 15:00:00', 120, 'ciyoo', '08123456789', 'Jl. Jend. Ahmad Yani No. 13, RT 004/RW 005, Kel. Marga Jaya, Kec. Bekasi Selatan, Kota Bekasi, Jawa Barat 17141, kota bekasi, jawa barat', NULL, '150000.00', '0.00', '150000.00', 'cancelled', NULL, '2026-12-13 13:31:34', 'Dibatalkan oleh customer.', 'customer', NULL, NULL, NULL, '2026-12-13 06:31:13', '2026-12-13 06:31:34'),
(24, 'JR-GCB7DK2B', 15, 7, NULL, 7, 2, '2026-12-13 15:00:00', 120, 'ciyoo', '08123456789', 'Jl. Jend. Ahmad Yani No. 13, RT 004/RW 005, Kel. Marga Jaya, Kec. Bekasi Selatan, Kota Bekasi, Jawa Barat 17141, kota bekasi, jawa barat', NULL, '130000.00', '0.00', '130000.00', 'cancelled', NULL, '2026-12-14 09:14:40', 'Tidak ada mitra yang menerima pesanan.', 'system', NULL, NULL, NULL, '2026-12-13 06:32:34', '2026-12-14 02:14:40'),
(25, 'JR-NE8H48KA', 14, 6, 7, 1, 1, '2026-12-14 13:00:00', 120, 'Akbar', '085123456789', 'Jalan Tipar Cakung no. 2, Jakarta Timur, DKI Jakarta', NULL, '100000.00', '0.00', '100000.00', 'confirmed', NULL, NULL, NULL, NULL, NULL, NULL, NULL, '2026-12-14 02:15:25', '2026-12-14 02:16:39'),
(26, 'JR-6KY7FKMG', 14, 6, NULL, 1, 1, '2026-12-15 09:00:00', 180, 'Akbar', '085123456789', 'Jalan Tipar Cakung no. 2, Jakarta Timur, DKI Jakarta', NULL, '255000.00', '0.00', '255000.00', 'waiting_payment', NULL, NULL, NULL, NULL, NULL, NULL, NULL, '2026-12-14 10:13:49', '2026-12-14 10:13:49'),
(27, 'JR-DPKV93XT', 14, 6, 7, 1, 1, '2026-12-15 10:00:00', 150, 'Akbar', '085123456789', 'Jalan Tipar Cakung no. 2, Jakarta Timur, DKI Jakarta', NULL, '175000.00', '0.00', '175000.00', 'completed', NULL, NULL, NULL, NULL, '2026-12-14 17:42:17', 'order-reports/jr-dpkv93xt-wbabkule.jpg', NULL, '2026-12-14 10:41:08', '2026-12-14 10:42:17'),
(28, 'JR-6YTEWCVQ', NULL, NULL, NULL, 1, 3, '2026-12-15 09:00:00', 120, 'hss', '08545485484', 'jl letnan arsyad, bekasi, jawa barat', NULL, '200000.00', '0.00', '200000.00', 'cancelled', NULL, '2026-12-14 19:51:23', 'Dibatalkan oleh customer.', 'customer', NULL, NULL, NULL, '2026-12-14 12:51:19', '2026-12-14 12:51:23'),
(29, 'JR-FHEFDKBV', NULL, NULL, NULL, 7, 1, '2026-12-15 09:00:00', 120, 'bsbsbs', '0852569646464', 'jl letnan arsyad, bekasi, jawa barat', NULL, '90000.00', '0.00', '90000.00', 'cancelled', NULL, '2026-12-14 20:26:55', 'Batas waktu pembayaran habis.', 'system', NULL, NULL, NULL, '2026-12-14 12:54:28', '2026-12-14 13:26:55'),
(30, 'JR-KYXDPP9N', 16, 8, NULL, 6, 1, '2026-12-15 09:00:00', 120, 'ciyo', '0812345678910', 'jl galaxy, kota bekasi, jawa barat', NULL, '95000.00', '0.00', '95000.00', 'cancelled', NULL, '2026-12-14 20:25:30', 'Tidak ada mitra yang menerima pesanan.', 'system', NULL, NULL, NULL, '2026-12-14 13:21:43', '2026-12-14 13:25:30'),
(31, 'JR-CP6PA2JU', 16, 8, NULL, 1, 1, '2026-12-15 09:00:00', 120, 'ciyo', '0812345678910', 'jl galaxy, kota bekasi, jawa barat', NULL, '100000.00', '0.00', '100000.00', 'cancelled', NULL, '2026-12-14 20:37:16', 'Tidak ada mitra yang menerima pesanan.', 'system', NULL, NULL, NULL, '2026-12-14 13:29:22', '2026-12-14 13:37:16'),
(32, 'JR-ASJRQ5JH', 16, 8, NULL, 1, 1, '2026-12-15 09:00:00', 120, 'ciyo', '0812345678910', 'jl galaxy, kota bekasi, jawa barat', NULL, '100000.00', '0.00', '100000.00', 'cancelled', NULL, '2026-12-14 21:07:37', 'Dibatalkan oleh customer.', 'customer', NULL, NULL, NULL, '2026-12-14 14:06:30', '2026-12-14 14:07:37'),
(33, 'JR-7GKHJSMR', 16, 8, 8, 1, 3, '2026-12-15 09:00:00', 120, 'ciyo', '0812345678910', 'jl galaxy, kota bekasi, jawa barat', NULL, '200000.00', '0.00', '200000.00', 'completed', NULL, NULL, NULL, NULL, '2026-12-14 21:11:18', 'order-reports/jr-7gkhjsmr-irzq1b0i.jpg', 'aman bos', '2026-12-14 14:07:52', '2026-12-14 14:11:18'),
(34, 'JR-W7V3FYJP', 16, 8, NULL, 1, 1, '2026-12-15 09:00:00', 120, 'ciyo', '0812345678910', 'jl galaxy, kota bekasi, jawa barat', NULL, '100000.00', '0.00', '100000.00', 'cancelled', NULL, '2026-12-14 21:55:28', 'Tidak ada mitra yang menerima pesanan.', 'system', NULL, NULL, NULL, '2026-12-14 14:50:17', '2026-12-14 14:55:28'),
(35, 'JR-JEEMHKVA', 16, 8, NULL, 1, 1, '2026-12-15 09:00:00', 120, 'ciyo', '0812345678910', 'jl galaxy, kota bekasi, jawa barat', NULL, '100000.00', '0.00', '100000.00', 'cancelled', NULL, '2026-12-14 22:19:29', 'Tidak ada mitra yang menerima pesanan.', 'system', NULL, NULL, NULL, '2026-12-14 15:15:27', '2026-12-14 15:19:29'),
(36, 'JR-AWRZ886F', 16, 8, NULL, 4, 1, '2026-12-15 09:00:00', 150, 'ciyo', '0812345678910', 'jl galaxy, kota bekasi, jawa barat', NULL, '175000.00', '0.00', '175000.00', 'cancelled', NULL, '2026-12-15 00:19:57', 'Batas waktu pembayaran habis.', 'system', NULL, NULL, NULL, '2026-12-14 15:59:45', '2026-12-14 17:19:57');

-- --------------------------------------------------------

--
-- Struktur dari tabel `order_addons`
--

CREATE TABLE `order_addons` (
  `id` bigint UNSIGNED NOT NULL,
  `order_id` bigint UNSIGNED NOT NULL,
  `service_addon_id` bigint UNSIGNED NOT NULL,
  `addon_name` varchar(100) COLLATE utf8mb4_unicode_ci NOT NULL,
  `unit_price` decimal(12,2) NOT NULL,
  `quantity` int UNSIGNED NOT NULL DEFAULT '1',
  `subtotal` decimal(12,2) NOT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- --------------------------------------------------------

--
-- Struktur dari tabel `order_messages`
--

CREATE TABLE `order_messages` (
  `id` bigint UNSIGNED NOT NULL,
  `order_id` bigint UNSIGNED NOT NULL,
  `sender_role` varchar(20) COLLATE utf8mb4_unicode_ci NOT NULL,
  `sender_user_id` bigint UNSIGNED DEFAULT NULL,
  `sender_name` varchar(100) COLLATE utf8mb4_unicode_ci NOT NULL,
  `body` text COLLATE utf8mb4_unicode_ci NOT NULL,
  `created_at` timestamp NULL DEFAULT NULL,
  `updated_at` timestamp NULL DEFAULT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

--
-- Dumping data untuk tabel `order_messages`
--

INSERT INTO `order_messages` (`id`, `order_id`, `sender_role`, `sender_user_id`, `sender_name`, `body`, `created_at`, `updated_at`) VALUES
(1, 7, 'mitra', 10, 'Budii susanto', 'awoo', '2026-12-03 01:18:28', '2026-12-03 01:18:28'),
(2, 7, 'customer', 9, 'Bambang', 'awooo', '2026-12-03 01:19:07', '2026-12-03 01:19:07');

-- --------------------------------------------------------

--
-- Struktur dari tabel `order_mitra_attempts`
--

CREATE TABLE `order_mitra_attempts` (
  `id` bigint UNSIGNED NOT NULL,
  `order_id` bigint UNSIGNED NOT NULL,
  `mitra_id` bigint UNSIGNED NOT NULL,
  `attempt_number` int UNSIGNED NOT NULL,
  `status` varchar(20) COLLATE utf8mb4_unicode_ci NOT NULL,
  `offered_at` datetime NOT NULL,
  `responded_at` datetime DEFAULT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

--
-- Dumping data untuk tabel `order_mitra_attempts`
--

INSERT INTO `order_mitra_attempts` (`id`, `order_id`, `mitra_id`, `attempt_number`, `status`, `offered_at`, `responded_at`) VALUES
(1, 2, 2, 1, 'expired', '2026-12-02 11:45:44', '2026-12-02 11:48:31'),
(2, 6, 5, 1, 'expired', '2026-12-02 18:19:28', '2026-12-02 18:20:29'),
(3, 6, 3, 2, 'expired', '2026-12-02 18:20:29', '2026-12-02 18:20:49'),
(4, 7, 5, 1, 'accepted', '2026-12-03 08:17:16', '2026-12-03 08:17:47'),
(5, 8, 5, 1, 'expired', '2026-12-03 08:59:15', '2026-12-03 08:59:32'),
(6, 9, 5, 1, 'rejected', '2026-12-03 09:01:05', '2026-12-03 09:01:41'),
(7, 10, 5, 1, 'accepted', '2026-12-04 15:09:05', '2026-12-04 15:09:21'),
(8, 11, 5, 1, 'accepted', '2026-12-04 15:12:01', '2026-12-04 15:12:14'),
(9, 12, 5, 1, 'accepted', '2026-12-04 15:13:02', '2026-12-04 15:13:12'),
(10, 16, 7, 1, 'accepted', '2026-12-09 09:11:41', '2026-12-09 09:12:11'),
(11, 17, 7, 1, 'accepted', '2026-12-09 09:17:47', '2026-12-09 09:18:11'),
(12, 18, 7, 1, 'accepted', '2026-12-09 21:03:59', '2026-12-09 21:04:28'),
(13, 19, 7, 1, 'accepted', '2026-12-09 21:09:22', '2026-12-09 21:09:46'),
(14, 21, 7, 1, 'accepted', '2026-12-09 21:17:42', '2026-12-09 21:18:06'),
(15, 24, 5, 1, 'expired', '2026-12-13 13:33:03', '2026-12-13 13:34:04'),
(16, 24, 6, 2, 'expired', '2026-12-13 13:34:04', '2026-12-13 14:00:21'),
(17, 24, 2, 3, 'expired', '2026-12-13 14:00:21', '2026-12-14 09:14:39'),
(18, 25, 7, 1, 'accepted', '2026-12-14 09:16:16', '2026-12-14 09:16:39'),
(19, 27, 7, 1, 'accepted', '2026-12-14 17:41:33', '2026-12-14 17:41:48'),
(20, 30, 5, 1, 'expired', '2026-12-14 20:22:08', '2026-12-14 20:23:30'),
(21, 30, 6, 2, 'expired', '2026-12-14 20:23:30', '2026-12-14 20:24:30'),
(22, 30, 2, 3, 'expired', '2026-12-14 20:24:30', '2026-12-14 20:25:30'),
(23, 31, 5, 1, 'expired', '2026-12-14 20:29:47', '2026-12-14 20:34:30'),
(24, 31, 7, 2, 'expired', '2026-12-14 20:34:30', '2026-12-14 20:36:11'),
(25, 31, 6, 3, 'expired', '2026-12-14 20:36:11', '2026-12-14 20:37:16'),
(26, 32, 5, 1, 'expired', '2026-12-14 21:06:53', '2026-12-14 21:07:37'),
(27, 33, 8, 1, 'accepted', '2026-12-14 21:08:06', '2026-12-14 21:08:21'),
(28, 34, 5, 1, 'expired', '2026-12-14 21:51:48', '2026-12-14 21:53:28'),
(29, 34, 8, 2, 'expired', '2026-12-14 21:53:28', '2026-12-14 21:54:28'),
(30, 34, 6, 3, 'expired', '2026-12-14 21:54:28', '2026-12-14 21:55:28'),
(31, 35, 5, 1, 'expired', '2026-12-14 22:15:36', '2026-12-14 22:16:43'),
(32, 35, 9, 2, 'expired', '2026-12-14 22:16:43', '2026-12-14 22:18:28'),
(33, 35, 6, 3, 'expired', '2026-12-14 22:18:28', '2026-12-14 22:19:29');

-- --------------------------------------------------------

--
-- Struktur dari tabel `order_services`
--

CREATE TABLE `order_services` (
  `id` bigint UNSIGNED NOT NULL,
  `order_id` bigint UNSIGNED NOT NULL,
  `service_id` bigint UNSIGNED NOT NULL,
  `service_name` varchar(150) COLLATE utf8mb4_unicode_ci NOT NULL,
  `service_price` decimal(12,2) NOT NULL,
  `duration_minutes` smallint UNSIGNED NOT NULL DEFAULT '120'
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

--
-- Dumping data untuk tabel `order_services`
--

INSERT INTO `order_services` (`id`, `order_id`, `service_id`, `service_name`, `service_price`, `duration_minutes`) VALUES
(1, 3, 1, 'Bersih Rumah Menyeluruh', '100000.00', 120),
(2, 3, 4, 'Menyapu & Mengepel Lantai', '75000.00', 120),
(3, 3, 5, 'Membersihkan Barang & Perabot', '80000.00', 120),
(4, 4, 1, 'Bersih Rumah Menyeluruh', '200000.00', 120),
(5, 4, 4, 'Menyapu & Mengepel Lantai', '150000.00', 120),
(6, 4, 5, 'Membersihkan Barang & Perabot', '160000.00', 120),
(7, 5, 1, 'Bersih Rumah Menyeluruh', '100000.00', 120),
(8, 5, 4, 'Menyapu & Mengepel Lantai', '75000.00', 120),
(9, 5, 5, 'Membersihkan Barang & Perabot', '80000.00', 120),
(10, 6, 1, 'Bersih Rumah Menyeluruh', '100000.00', 120),
(11, 6, 4, 'Menyapu & Mengepel Lantai', '75000.00', 120),
(12, 7, 1, 'Bersih Rumah Menyeluruh', '100000.00', 120),
(13, 8, 1, 'Bersih Rumah Menyeluruh', '100000.00', 120),
(14, 9, 1, 'Bersih Rumah Menyeluruh', '80000.00', 120),
(15, 9, 7, 'Pembersihan Dapur & Kulkas', '80000.00', 120),
(16, 10, 1, 'Bersih Rumah Menyeluruh', '100000.00', 120),
(17, 10, 4, 'Menyapu & Mengepel Lantai', '75000.00', 120),
(18, 10, 5, 'Membersihkan Barang & Perabot', '80000.00', 120),
(19, 11, 4, 'Menyapu & Mengepel Lantai', '75000.00', 120),
(20, 11, 1, 'Bersih Rumah Menyeluruh', '100000.00', 120),
(21, 12, 1, 'Bersih Rumah Menyeluruh', '80000.00', 120),
(22, 13, 7, 'Pembersihan Dapur & Kulkas', '175000.00', 120),
(23, 14, 1, 'Bersih Rumah Menyeluruh', '150000.00', 120),
(24, 15, 1, 'Bersih Rumah Menyeluruh', '160000.00', 120),
(25, 15, 4, 'Menyapu & Mengepel Lantai', '130000.00', 120),
(26, 15, 7, 'Pembersihan Dapur & Kulkas', '155000.00', 120),
(27, 16, 1, 'Bersih Rumah Menyeluruh', '100000.00', 120),
(28, 17, 1, 'Bersih Rumah Menyeluruh', '100000.00', 120),
(29, 18, 1, 'Bersih Rumah Menyeluruh', '100000.00', 120),
(30, 19, 4, 'Menyapu & Mengepel Lantai', '75000.00', 120),
(31, 19, 1, 'Bersih Rumah Menyeluruh', '100000.00', 120),
(32, 20, 4, 'Menyapu & Mengepel Lantai', '65000.00', 120),
(33, 21, 1, 'Bersih Rumah Menyeluruh', '160000.00', 120),
(34, 22, 4, 'Menyapu & Mengepel Lantai', '75000.00', 120),
(35, 23, 4, 'Menyapu & Mengepel Lantai', '150000.00', 120),
(36, 24, 7, 'Pembersihan Dapur & Kulkas', '130000.00', 120),
(37, 25, 1, 'Bersih Rumah Menyeluruh', '100000.00', 120),
(38, 26, 1, 'Bersih Rumah Menyeluruh', '100000.00', 120),
(39, 26, 4, 'Menyapu & Mengepel Lantai', '75000.00', 120),
(40, 26, 5, 'Membersihkan Barang & Perabot', '80000.00', 120),
(41, 27, 1, 'Bersih Rumah Menyeluruh', '100000.00', 120),
(42, 27, 4, 'Menyapu & Mengepel Lantai', '75000.00', 120),
(43, 28, 1, 'Bersih Rumah Menyeluruh', '200000.00', 120),
(44, 29, 7, 'Pembersihan Dapur & Kulkas', '90000.00', 120),
(45, 30, 6, 'Pembersihan Sofa & Kasur', '95000.00', 120),
(46, 31, 1, 'Bersih Rumah Menyeluruh', '100000.00', 120),
(47, 32, 1, 'Bersih Rumah Menyeluruh', '100000.00', 120),
(48, 33, 1, 'Bersih Rumah Menyeluruh', '200000.00', 120),
(49, 34, 1, 'Bersih Rumah Menyeluruh', '100000.00', 120),
(50, 35, 1, 'Bersih Rumah Menyeluruh', '100000.00', 120),
(51, 36, 4, 'Menyapu & Mengepel Lantai', '75000.00', 120),
(52, 36, 1, 'Bersih Rumah Menyeluruh', '100000.00', 120);

-- --------------------------------------------------------

--
-- Struktur dari tabel `order_status_histories`
--

CREATE TABLE `order_status_histories` (
  `id` bigint UNSIGNED NOT NULL,
  `order_id` bigint UNSIGNED NOT NULL,
  `changed_by_user_id` bigint UNSIGNED DEFAULT NULL,
  `old_status` varchar(30) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `new_status` varchar(30) COLLATE utf8mb4_unicode_ci NOT NULL,
  `note` text COLLATE utf8mb4_unicode_ci,
  `created_at` timestamp NOT NULL DEFAULT CURRENT_TIMESTAMP
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

--
-- Dumping data untuk tabel `order_status_histories`
--

INSERT INTO `order_status_histories` (`id`, `order_id`, `changed_by_user_id`, `old_status`, `new_status`, `note`, `created_at`) VALUES
(1, 1, 9, NULL, 'pending', 'Pesanan dibuat.', '2026-12-02 04:31:23'),
(2, 1, NULL, 'pending', 'waiting_payment', 'Menunggu pembayaran.', '2026-12-02 04:31:23'),
(3, 1, 9, 'waiting_payment', 'cancelled', 'Dibatalkan oleh customer.', '2026-12-02 04:39:05'),
(4, 2, 9, NULL, 'pending', 'Pesanan dibuat.', '2026-12-02 04:43:28'),
(5, 2, NULL, 'pending', 'waiting_payment', 'Menunggu pembayaran.', '2026-12-02 04:43:28'),
(6, 2, NULL, 'waiting_payment', 'searching_mitra', 'Pembayaran Midtrans berhasil. Mencari mitra.', '2026-12-02 04:45:43'),
(7, 2, 9, 'searching_mitra', 'cancelled', 'Dibatalkan oleh customer.', '2026-12-02 04:48:31'),
(8, 3, 9, NULL, 'pending', 'Pesanan dibuat.', '2026-12-02 06:52:00'),
(9, 3, NULL, 'pending', 'waiting_payment', 'Menunggu pembayaran.', '2026-12-02 06:52:00'),
(10, 3, 9, 'waiting_payment', 'cancelled', 'Dibatalkan oleh customer.', '2026-12-02 06:52:40'),
(11, 4, 9, NULL, 'pending', 'Pesanan dibuat.', '2026-12-02 06:55:19'),
(12, 4, NULL, 'pending', 'waiting_payment', 'Menunggu pembayaran.', '2026-12-02 06:55:19'),
(13, 4, 9, 'waiting_payment', 'cancelled', 'Dibatalkan oleh customer.', '2026-12-02 06:56:22'),
(14, 5, 9, NULL, 'pending', 'Pesanan dibuat.', '2026-12-02 07:00:02'),
(15, 5, NULL, 'pending', 'waiting_payment', 'Menunggu pembayaran.', '2026-12-02 07:00:02'),
(16, 5, 9, 'waiting_payment', 'cancelled', 'Dibatalkan oleh customer.', '2026-12-02 07:02:04'),
(17, 6, 9, NULL, 'pending', 'Pesanan dibuat.', '2026-12-02 11:19:17'),
(18, 6, NULL, 'pending', 'waiting_payment', 'Menunggu pembayaran.', '2026-12-02 11:19:17'),
(19, 6, NULL, 'waiting_payment', 'searching_mitra', 'Pembayaran disimulasikan (khusus dev).', '2026-12-02 11:19:28'),
(20, 6, 9, 'searching_mitra', 'cancelled', 'Dibatalkan oleh customer.', '2026-12-02 11:20:49'),
(21, 7, 9, NULL, 'pending', 'Pesanan dibuat.', '2026-12-03 01:17:06'),
(22, 7, NULL, 'pending', 'waiting_payment', 'Menunggu pembayaran.', '2026-12-03 01:17:07'),
(23, 7, NULL, 'waiting_payment', 'searching_mitra', 'Pembayaran disimulasikan (khusus dev).', '2026-12-03 01:17:15'),
(24, 7, 10, 'searching_mitra', 'confirmed', 'Mitra menerima pesanan.', '2026-12-03 01:17:47'),
(25, 7, 10, 'confirmed', 'on_the_way', 'Mitra berangkat menuju lokasi.', '2026-12-03 01:17:58'),
(26, 7, 10, 'on_the_way', 'arrived', 'Mitra tiba di lokasi.', '2026-12-03 01:19:33'),
(27, 7, 10, 'arrived', 'in_progress', 'Mitra mulai mengerjakan.', '2026-12-03 01:19:43'),
(28, 7, 10, 'in_progress', 'mitra_completed', 'Mitra menandai pekerjaan selesai beserta foto bukti: sudah donne yahhh', '2026-12-03 01:20:40'),
(29, 7, 9, 'mitra_completed', 'completed', 'Customer mengonfirmasi pekerjaan selesai.', '2026-12-03 01:21:15'),
(30, 8, 9, NULL, 'pending', 'Pesanan dibuat.', '2026-12-03 01:59:05'),
(31, 8, NULL, 'pending', 'waiting_payment', 'Menunggu pembayaran.', '2026-12-03 01:59:05'),
(32, 8, NULL, 'waiting_payment', 'searching_mitra', 'Pembayaran disimulasikan (khusus dev).', '2026-12-03 01:59:15'),
(33, 8, 9, 'searching_mitra', 'cancelled', 'Dibatalkan oleh customer.', '2026-12-03 01:59:32'),
(34, 9, 9, NULL, 'pending', 'Pesanan dibuat.', '2026-12-03 02:01:00'),
(35, 9, NULL, 'pending', 'waiting_payment', 'Menunggu pembayaran.', '2026-12-03 02:01:00'),
(36, 9, NULL, 'waiting_payment', 'searching_mitra', 'Pembayaran disimulasikan (khusus dev).', '2026-12-03 02:01:05'),
(37, 9, NULL, 'searching_mitra', 'cancelled', 'Tidak ada mitra yang menerima pesanan.', '2026-12-03 02:01:42'),
(38, 10, 9, NULL, 'pending', 'Pesanan dibuat.', '2026-12-04 08:08:22'),
(39, 10, NULL, 'pending', 'waiting_payment', 'Menunggu pembayaran.', '2026-12-04 08:08:22'),
(40, 10, NULL, 'waiting_payment', 'searching_mitra', 'Pembayaran Midtrans berhasil. Mencari mitra.', '2026-12-04 08:09:05'),
(41, 10, 10, 'searching_mitra', 'confirmed', 'Mitra menerima pesanan.', '2026-12-04 08:09:21'),
(42, 10, 10, 'confirmed', 'on_the_way', 'Mitra berangkat menuju lokasi.', '2026-12-04 08:09:35'),
(43, 10, 10, 'on_the_way', 'arrived', 'Mitra tiba di lokasi.', '2026-12-04 08:09:41'),
(44, 10, 10, 'arrived', 'in_progress', 'Mitra mulai mengerjakan.', '2026-12-04 08:09:44'),
(45, 10, 10, 'in_progress', 'mitra_completed', 'Mitra menandai pekerjaan selesai beserta foto bukti: selesai', '2026-12-04 08:10:11'),
(46, 10, 9, 'mitra_completed', 'completed', 'Customer mengonfirmasi pekerjaan selesai.', '2026-12-04 08:10:26'),
(47, 11, 9, NULL, 'pending', 'Pesanan dibuat.', '2026-12-04 08:11:57'),
(48, 11, NULL, 'pending', 'waiting_payment', 'Menunggu pembayaran.', '2026-12-04 08:11:57'),
(49, 11, NULL, 'waiting_payment', 'searching_mitra', 'Pembayaran disimulasikan (khusus dev).', '2026-12-04 08:12:01'),
(50, 11, 10, 'searching_mitra', 'confirmed', 'Mitra menerima pesanan.', '2026-12-04 08:12:14'),
(51, 12, 9, NULL, 'pending', 'Pesanan dibuat.', '2026-12-04 08:12:58'),
(52, 12, NULL, 'pending', 'waiting_payment', 'Menunggu pembayaran.', '2026-12-04 08:12:58'),
(53, 12, NULL, 'waiting_payment', 'searching_mitra', 'Pembayaran disimulasikan (khusus dev).', '2026-12-04 08:13:02'),
(54, 12, 10, 'searching_mitra', 'confirmed', 'Mitra menerima pesanan.', '2026-12-04 08:13:12'),
(55, 13, 11, NULL, 'pending', 'Pesanan dibuat.', '2026-12-08 03:25:12'),
(56, 13, NULL, 'pending', 'waiting_payment', 'Menunggu pembayaran.', '2026-12-08 03:25:12'),
(57, 13, 11, 'waiting_payment', 'cancelled', 'Dibatalkan oleh customer.', '2026-12-08 03:26:43'),
(58, 14, 11, NULL, 'pending', 'Pesanan dibuat.', '2026-12-08 03:26:59'),
(59, 14, NULL, 'pending', 'waiting_payment', 'Menunggu pembayaran.', '2026-12-08 03:26:59'),
(60, 14, NULL, 'waiting_payment', 'cancelled', 'Batas waktu pembayaran habis.', '2026-12-08 04:22:43'),
(61, 15, 11, NULL, 'pending', 'Pesanan dibuat.', '2026-12-08 04:23:35'),
(62, 15, NULL, 'pending', 'waiting_payment', 'Menunggu pembayaran.', '2026-12-08 04:23:35'),
(63, 16, 7, NULL, 'pending', 'Pesanan dibuat.', '2026-12-09 02:10:00'),
(64, 16, NULL, 'pending', 'waiting_payment', 'Menunggu pembayaran.', '2026-12-09 02:10:00'),
(65, 16, NULL, 'waiting_payment', 'searching_mitra', 'Pembayaran Midtrans berhasil. Mencari mitra.', '2026-12-09 02:11:41'),
(66, 16, 13, 'searching_mitra', 'confirmed', 'Mitra menerima pesanan.', '2026-12-09 02:12:11'),
(67, 17, 9, NULL, 'pending', 'Pesanan dibuat.', '2026-12-09 02:15:12'),
(68, 17, NULL, 'pending', 'waiting_payment', 'Menunggu pembayaran.', '2026-12-09 02:15:12'),
(69, 17, NULL, 'waiting_payment', 'searching_mitra', 'Pembayaran Midtrans berhasil. Mencari mitra.', '2026-12-09 02:17:47'),
(70, 17, 13, 'searching_mitra', 'confirmed', 'Mitra menerima pesanan.', '2026-12-09 02:18:11'),
(71, 18, 9, NULL, 'pending', 'Pesanan dibuat.', '2026-12-09 14:03:27'),
(72, 18, NULL, 'pending', 'waiting_payment', 'Menunggu pembayaran.', '2026-12-09 14:03:27'),
(73, 18, NULL, 'waiting_payment', 'searching_mitra', 'Pembayaran Midtrans berhasil. Mencari mitra.', '2026-12-09 14:03:59'),
(74, 18, 13, 'searching_mitra', 'confirmed', 'Mitra menerima pesanan.', '2026-12-09 14:04:28'),
(75, 16, 13, 'confirmed', 'on_the_way', 'Mitra berangkat menuju lokasi.', '2026-12-09 14:04:36'),
(76, 16, 13, 'on_the_way', 'arrived', 'Mitra tiba di lokasi.', '2026-12-09 14:04:37'),
(77, 16, 13, 'arrived', 'in_progress', 'Mitra mulai mengerjakan.', '2026-12-09 14:04:39'),
(78, 16, 13, 'in_progress', 'mitra_completed', 'Mitra menandai pekerjaan selesai beserta foto bukti.', '2026-12-09 14:04:48'),
(79, 16, 7, 'mitra_completed', 'completed', 'Customer mengonfirmasi pekerjaan selesai.', '2026-12-09 14:05:30'),
(80, 17, 13, 'confirmed', 'on_the_way', 'Mitra berangkat menuju lokasi.', '2026-12-09 14:05:45'),
(81, 17, 13, 'on_the_way', 'arrived', 'Mitra tiba di lokasi.', '2026-12-09 14:05:47'),
(82, 17, 13, 'arrived', 'in_progress', 'Mitra mulai mengerjakan.', '2026-12-09 14:05:48'),
(83, 17, 13, 'in_progress', 'mitra_completed', 'Mitra menandai pekerjaan selesai beserta foto bukti: mitra cape komandan', '2026-12-09 14:06:11'),
(84, 17, 9, 'mitra_completed', 'completed', 'Customer mengonfirmasi pekerjaan selesai.', '2026-12-09 14:06:41'),
(85, 18, 13, 'confirmed', 'on_the_way', 'Mitra berangkat menuju lokasi.', '2026-12-09 14:06:56'),
(86, 18, 13, 'on_the_way', 'arrived', 'Mitra tiba di lokasi.', '2026-12-09 14:06:57'),
(87, 18, 13, 'arrived', 'in_progress', 'Mitra mulai mengerjakan.', '2026-12-09 14:06:59'),
(88, 18, 13, 'in_progress', 'mitra_completed', 'Mitra menandai pekerjaan selesai beserta foto bukti.', '2026-12-09 14:07:21'),
(89, 18, 9, 'mitra_completed', 'completed', 'Customer mengonfirmasi pekerjaan selesai.', '2026-12-09 14:07:32'),
(90, 19, 9, NULL, 'pending', 'Pesanan dibuat.', '2026-12-09 14:08:56'),
(91, 19, NULL, 'pending', 'waiting_payment', 'Menunggu pembayaran.', '2026-12-09 14:08:56'),
(92, 19, NULL, 'waiting_payment', 'searching_mitra', 'Pembayaran Midtrans berhasil. Mencari mitra.', '2026-12-09 14:09:22'),
(93, 19, 13, 'searching_mitra', 'confirmed', 'Mitra menerima pesanan.', '2026-12-09 14:09:46'),
(94, 19, 13, 'confirmed', 'on_the_way', 'Mitra berangkat menuju lokasi.', '2026-12-09 14:10:02'),
(95, 19, 13, 'on_the_way', 'arrived', 'Mitra tiba di lokasi.', '2026-12-09 14:10:14'),
(96, 19, 13, 'arrived', 'in_progress', 'Mitra mulai mengerjakan.', '2026-12-09 14:10:28'),
(97, 19, 13, 'in_progress', 'mitra_completed', 'Mitra menandai pekerjaan selesai beserta foto bukti: Mitra kecapean', '2026-12-09 14:10:49'),
(98, 19, 9, 'mitra_completed', 'completed', 'Customer mengonfirmasi pekerjaan selesai.', '2026-12-09 14:11:03'),
(99, 20, NULL, NULL, 'pending', 'Pesanan dibuat.', '2026-12-09 14:15:30'),
(100, 20, NULL, 'pending', 'waiting_payment', 'Menunggu pembayaran.', '2026-12-09 14:15:30'),
(101, 20, NULL, 'waiting_payment', 'cancelled', 'Dibatalkan oleh customer.', '2026-12-09 14:16:24'),
(102, 21, NULL, NULL, 'pending', 'Pesanan dibuat.', '2026-12-09 14:17:17'),
(103, 21, NULL, 'pending', 'waiting_payment', 'Menunggu pembayaran.', '2026-12-09 14:17:17'),
(104, 21, NULL, 'waiting_payment', 'searching_mitra', 'Pembayaran Midtrans berhasil. Mencari mitra.', '2026-12-09 14:17:42'),
(105, 21, 13, 'searching_mitra', 'confirmed', 'Mitra menerima pesanan.', '2026-12-09 14:18:06'),
(106, 22, 15, NULL, 'pending', 'Pesanan dibuat.', '2026-12-13 05:28:03'),
(107, 22, NULL, 'pending', 'waiting_payment', 'Menunggu pembayaran.', '2026-12-13 05:28:03'),
(108, 22, NULL, 'waiting_payment', 'cancelled', 'Batas waktu pembayaran habis.', '2026-12-13 06:30:57'),
(109, 23, 15, NULL, 'pending', 'Pesanan dibuat.', '2026-12-13 06:31:13'),
(110, 23, NULL, 'pending', 'waiting_payment', 'Menunggu pembayaran.', '2026-12-13 06:31:13'),
(111, 23, 15, 'waiting_payment', 'cancelled', 'Dibatalkan oleh customer.', '2026-12-13 06:31:34'),
(112, 24, 15, NULL, 'pending', 'Pesanan dibuat.', '2026-12-13 06:32:34'),
(113, 24, NULL, 'pending', 'waiting_payment', 'Menunggu pembayaran.', '2026-12-13 06:32:34'),
(114, 24, NULL, 'waiting_payment', 'searching_mitra', 'Pembayaran Midtrans berhasil. Mencari mitra.', '2026-12-13 06:33:03'),
(115, 24, NULL, 'searching_mitra', 'cancelled', 'Tidak ada mitra yang menerima pesanan.', '2026-12-14 02:14:40'),
(116, 25, 14, NULL, 'pending', 'Pesanan dibuat.', '2026-12-14 02:15:25'),
(117, 25, NULL, 'pending', 'waiting_payment', 'Menunggu pembayaran.', '2026-12-14 02:15:25'),
(118, 25, NULL, 'waiting_payment', 'searching_mitra', 'Pembayaran Midtrans berhasil. Mencari mitra.', '2026-12-14 02:16:16'),
(119, 25, 13, 'searching_mitra', 'confirmed', 'Mitra menerima pesanan.', '2026-12-14 02:16:39'),
(120, 26, 14, NULL, 'pending', 'Pesanan dibuat.', '2026-12-14 10:13:49'),
(121, 26, NULL, 'pending', 'waiting_payment', 'Menunggu pembayaran.', '2026-12-14 10:13:49'),
(122, 27, 14, NULL, 'pending', 'Pesanan dibuat.', '2026-12-14 10:41:08'),
(123, 27, NULL, 'pending', 'waiting_payment', 'Menunggu pembayaran.', '2026-12-14 10:41:08'),
(124, 27, NULL, 'waiting_payment', 'searching_mitra', 'Pembayaran Midtrans berhasil. Mencari mitra.', '2026-12-14 10:41:33'),
(125, 27, 13, 'searching_mitra', 'confirmed', 'Mitra menerima pesanan.', '2026-12-14 10:41:48'),
(126, 27, 13, 'confirmed', 'on_the_way', 'Mitra berangkat menuju lokasi.', '2026-12-14 10:41:50'),
(127, 27, 13, 'on_the_way', 'arrived', 'Mitra tiba di lokasi.', '2026-12-14 10:41:52'),
(128, 27, 13, 'arrived', 'in_progress', 'Mitra mulai mengerjakan.', '2026-12-14 10:41:53'),
(129, 27, 13, 'in_progress', 'mitra_completed', 'Mitra menandai pekerjaan selesai beserta foto bukti.', '2026-12-14 10:42:03'),
(130, 27, 14, 'mitra_completed', 'completed', 'Customer mengonfirmasi pekerjaan selesai.', '2026-12-14 10:42:17'),
(131, 15, NULL, 'waiting_payment', 'cancelled', 'Batas waktu pembayaran habis.', '2026-12-14 11:42:49'),
(132, 28, NULL, NULL, 'pending', 'Pesanan dibuat.', '2026-12-14 12:51:20'),
(133, 28, NULL, 'pending', 'waiting_payment', 'Menunggu pembayaran.', '2026-12-14 12:51:20'),
(134, 28, NULL, 'waiting_payment', 'cancelled', 'Dibatalkan oleh customer.', '2026-12-14 12:51:23'),
(135, 29, NULL, NULL, 'pending', 'Pesanan dibuat.', '2026-12-14 12:54:28'),
(136, 29, NULL, 'pending', 'waiting_payment', 'Menunggu pembayaran.', '2026-12-14 12:54:28'),
(137, 30, 16, NULL, 'pending', 'Pesanan dibuat.', '2026-12-14 13:21:43'),
(138, 30, NULL, 'pending', 'waiting_payment', 'Menunggu pembayaran.', '2026-12-14 13:21:43'),
(139, 30, NULL, 'waiting_payment', 'searching_mitra', 'Pembayaran Midtrans berhasil. Mencari mitra.', '2026-12-14 13:22:08'),
(140, 30, NULL, 'searching_mitra', 'cancelled', 'Tidak ada mitra yang menerima pesanan.', '2026-12-14 13:25:30'),
(141, 29, NULL, 'waiting_payment', 'cancelled', 'Batas waktu pembayaran habis.', '2026-12-14 13:26:55'),
(142, 31, 16, NULL, 'pending', 'Pesanan dibuat.', '2026-12-14 13:29:22'),
(143, 31, NULL, 'pending', 'waiting_payment', 'Menunggu pembayaran.', '2026-12-14 13:29:22'),
(144, 31, NULL, 'waiting_payment', 'searching_mitra', 'Pembayaran Midtrans berhasil. Mencari mitra.', '2026-12-14 13:29:47'),
(145, 31, NULL, 'searching_mitra', 'cancelled', 'Tidak ada mitra yang menerima pesanan.', '2026-12-14 13:37:16'),
(146, 32, 16, NULL, 'pending', 'Pesanan dibuat.', '2026-12-14 14:06:30'),
(147, 32, NULL, 'pending', 'waiting_payment', 'Menunggu pembayaran.', '2026-12-14 14:06:30'),
(148, 32, NULL, 'waiting_payment', 'searching_mitra', 'Pembayaran Midtrans berhasil. Mencari mitra.', '2026-12-14 14:06:53'),
(149, 32, 16, 'searching_mitra', 'cancelled', 'Dibatalkan oleh customer.', '2026-12-14 14:07:37'),
(150, 33, 16, NULL, 'pending', 'Pesanan dibuat.', '2026-12-14 14:07:52'),
(151, 33, NULL, 'pending', 'waiting_payment', 'Menunggu pembayaran.', '2026-12-14 14:07:52'),
(152, 33, NULL, 'waiting_payment', 'searching_mitra', 'Pembayaran Midtrans berhasil. Mencari mitra.', '2026-12-14 14:08:06'),
(153, 33, 17, 'searching_mitra', 'confirmed', 'Mitra menerima pesanan.', '2026-12-14 14:08:21'),
(154, 33, 17, 'confirmed', 'on_the_way', 'Mitra berangkat menuju lokasi.', '2026-12-14 14:08:37'),
(155, 33, 17, 'on_the_way', 'arrived', 'Mitra tiba di lokasi.', '2026-12-14 14:08:44'),
(156, 33, 17, 'arrived', 'in_progress', 'Mitra mulai mengerjakan.', '2026-12-14 14:08:53'),
(157, 33, 17, 'in_progress', 'mitra_completed', 'Mitra menandai pekerjaan selesai beserta foto bukti: aman bos', '2026-12-14 14:09:07'),
(158, 33, 16, 'mitra_completed', 'completed', 'Customer mengonfirmasi pekerjaan selesai.', '2026-12-14 14:11:18'),
(159, 34, 16, NULL, 'pending', 'Pesanan dibuat.', '2026-12-14 14:50:17'),
(160, 34, NULL, 'pending', 'waiting_payment', 'Menunggu pembayaran.', '2026-12-14 14:50:17'),
(161, 34, NULL, 'waiting_payment', 'searching_mitra', 'Pembayaran Midtrans berhasil. Mencari mitra.', '2026-12-14 14:51:48'),
(162, 34, NULL, 'searching_mitra', 'cancelled', 'Tidak ada mitra yang menerima pesanan.', '2026-12-14 14:55:28'),
(163, 35, 16, NULL, 'pending', 'Pesanan dibuat.', '2026-12-14 15:15:27'),
(164, 35, NULL, 'pending', 'waiting_payment', 'Menunggu pembayaran.', '2026-12-14 15:15:27'),
(165, 35, NULL, 'waiting_payment', 'searching_mitra', 'Pembayaran Midtrans berhasil. Mencari mitra.', '2026-12-14 15:15:36'),
(166, 35, NULL, 'searching_mitra', 'cancelled', 'Tidak ada mitra yang menerima pesanan.', '2026-12-14 15:19:29'),
(167, 36, 16, NULL, 'pending', 'Pesanan dibuat.', '2026-12-14 15:59:45'),
(168, 36, NULL, 'pending', 'waiting_payment', 'Menunggu pembayaran.', '2026-12-14 15:59:45'),
(169, 36, NULL, 'waiting_payment', 'cancelled', 'Batas waktu pembayaran habis.', '2026-12-14 17:19:57');

-- --------------------------------------------------------

--
-- Struktur dari tabel `payments`
--

CREATE TABLE `payments` (
  `id` bigint UNSIGNED NOT NULL,
  `order_id` bigint UNSIGNED NOT NULL,
  `gateway` varchar(30) COLLATE utf8mb4_unicode_ci NOT NULL,
  `gateway_order_id` varchar(100) COLLATE utf8mb4_unicode_ci NOT NULL,
  `transaction_id` varchar(100) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `snap_token` text COLLATE utf8mb4_unicode_ci,
  `gateway_payload` json DEFAULT NULL,
  `amount` decimal(12,2) NOT NULL,
  `payment_method` varchar(50) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `payment_status` varchar(30) COLLATE utf8mb4_unicode_ci NOT NULL,
  `paid_at` datetime DEFAULT NULL,
  `expired_at` datetime DEFAULT NULL,
  `refund_amount` decimal(12,2) DEFAULT NULL,
  `refunded_at` datetime DEFAULT NULL,
  `created_at` timestamp NULL DEFAULT NULL,
  `updated_at` timestamp NULL DEFAULT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

--
-- Dumping data untuk tabel `payments`
--

INSERT INTO `payments` (`id`, `order_id`, `gateway`, `gateway_order_id`, `transaction_id`, `snap_token`, `gateway_payload`, `amount`, `payment_method`, `payment_status`, `paid_at`, `expired_at`, `refund_amount`, `refunded_at`, `created_at`, `updated_at`) VALUES
(1, 2, 'midtrans', 'JR-HBK9LFTV-1', '62db5edc-f3f1-4121-98b3-ad9179654eba', 'e0913d32-c631-4279-8f83-f47d04bfbce3', '{\"currency\": \"IDR\", \"order_id\": \"JR-HBK9LFTV-1\", \"va_numbers\": [{\"bank\": \"bca\", \"va_number\": \"34654791983361861324306\"}], \"expiry_time\": \"2026-12-02 12:12:40\", \"merchant_id\": \"M717934654\", \"status_code\": \"200\", \"fraud_status\": \"accept\", \"gross_amount\": \"75000.00\", \"payment_type\": \"bank_transfer\", \"signature_key\": \"b7416bd5ed401ca74c12360db884613f7bbdca01e22238534037659eed1f999deb3ec3887221d3b697d4070d03911c55d291bb5d40117a9439e0b271e4345dde\", \"status_message\": \"Success, transaction is found\", \"transaction_id\": \"62db5edc-f3f1-4121-98b3-ad9179654eba\", \"payment_amounts\": [], \"settlement_time\": \"2026-12-02 11:45:33\", \"transaction_time\": \"2026-12-02 11:45:17\", \"transaction_status\": \"settlement\"}', '75000.00', 'bank_transfer', 'refund_pending', '2026-12-02 11:45:43', '2026-12-02 12:13:28', '75000.00', NULL, '2026-12-02 04:43:40', '2026-12-02 04:48:31'),
(5, 4, 'midtrans', 'JR-3ZZWK8XR-1', NULL, '44b8da9d-478b-4056-a80a-5ae66b2dd3f7', '{\"redirect_url\": \"https://app.sandbox.midtrans.com/snap/v4/redirection/44b8da9d-478b-4056-a80a-5ae66b2dd3f7\"}', '510000.00', NULL, 'expired', NULL, '2026-12-02 14:25:19', NULL, NULL, '2026-12-02 06:55:52', '2026-12-02 11:05:13'),
(8, 5, 'midtrans', 'JR-J895MNTV-1', NULL, 'eb50413c-3847-4a58-ae54-880691467a5c', '{\"redirect_url\": \"https://app.sandbox.midtrans.com/snap/v4/redirection/eb50413c-3847-4a58-ae54-880691467a5c\"}', '255000.00', NULL, 'expired', NULL, '2026-12-02 14:30:02', NULL, NULL, '2026-12-02 07:00:44', '2026-12-02 11:05:12'),
(9, 6, 'simulator', 'JR-BC424V46-DEV1', NULL, NULL, '{\"simulated\": true}', '175000.00', 'simulator', 'refund_pending', '2026-12-02 18:19:27', NULL, '175000.00', NULL, '2026-12-02 11:19:28', '2026-12-02 11:20:49'),
(10, 7, 'simulator', 'JR-AVP8Q2B5-DEV1', NULL, NULL, '{\"simulated\": true}', '100000.00', 'simulator', 'paid', '2026-12-03 08:17:15', NULL, NULL, NULL, '2026-12-03 01:17:15', '2026-12-03 01:17:15'),
(11, 8, 'simulator', 'JR-943E3DKW-DEV1', NULL, NULL, '{\"simulated\": true}', '100000.00', 'simulator', 'refunded', '2026-12-03 08:59:15', NULL, '100000.00', '2026-12-07 09:28:46', '2026-12-03 01:59:15', '2026-12-07 02:28:46'),
(12, 9, 'simulator', 'JR-HJPWJZW8-DEV1', NULL, NULL, '{\"simulated\": true}', '160000.00', 'simulator', 'refunded', '2026-12-03 09:01:05', NULL, '160000.00', '2026-12-07 09:28:41', '2026-12-03 02:01:05', '2026-12-07 02:28:41'),
(13, 10, 'midtrans', 'JR-9CCYHYT9-1', 'b7e9debd-7ecc-437c-8701-33fa38a91675', '0c2a6a51-c1a9-4895-81e2-bbd5d7fead71', '{\"currency\": \"IDR\", \"order_id\": \"JR-9CCYHYT9-1\", \"va_numbers\": [{\"bank\": \"bca\", \"va_number\": \"34654613914365058200319\"}], \"expiry_time\": \"2026-12-04 15:37:27\", \"merchant_id\": \"M717934654\", \"status_code\": \"200\", \"fraud_status\": \"accept\", \"gross_amount\": \"255000.00\", \"payment_type\": \"bank_transfer\", \"signature_key\": \"0eff4689ddacd4320f582f6c831286da59078ee40b6f52c6ac424c25e24ddc125ce91859c202d767a0487d60c2ad351cef6819b03f2273c3c4db7158ed0647bc\", \"status_message\": \"Success, transaction is found\", \"transaction_id\": \"b7e9debd-7ecc-437c-8701-33fa38a91675\", \"payment_amounts\": [], \"settlement_time\": \"2026-12-04 15:09:01\", \"transaction_time\": \"2026-12-04 15:08:45\", \"transaction_status\": \"settlement\"}', '255000.00', 'bank_transfer', 'paid', '2026-12-04 15:09:05', '2026-12-04 15:38:22', NULL, NULL, '2026-12-04 08:08:27', '2026-12-04 08:09:05'),
(14, 11, 'simulator', 'JR-8QFSJLHL-DEV1', NULL, NULL, '{\"simulated\": true}', '175000.00', 'simulator', 'paid', '2026-12-04 15:12:01', NULL, NULL, NULL, '2026-12-04 08:12:01', '2026-12-04 08:12:01'),
(15, 12, 'simulator', 'JR-G2F9MTFK-DEV1', NULL, NULL, '{\"simulated\": true}', '80000.00', 'simulator', 'paid', '2026-12-04 15:13:02', NULL, NULL, NULL, '2026-12-04 08:13:02', '2026-12-04 08:13:02'),
(16, 13, 'midtrans', 'JR-CJADFQQA-1', NULL, '210440ca-f8f8-4112-b757-8574b1946a8f', '{\"redirect_url\": \"https://app.sandbox.midtrans.com/snap/v4/redirection/210440ca-f8f8-4112-b757-8574b1946a8f\"}', '175000.00', NULL, 'expired', NULL, '2026-12-08 10:55:12', NULL, NULL, '2026-12-08 03:25:20', '2026-12-08 04:22:43'),
(17, 14, 'midtrans', 'JR-QE5UXL4F-1', 'cdea702e-88cc-4475-a811-925ca07291cf', '903e6b5c-15a1-41e8-b9fa-89c911f07161', '{\"currency\": \"IDR\", \"order_id\": \"JR-QE5UXL4F-1\", \"expiry_time\": \"2026-12-08 10:56:03\", \"merchant_id\": \"M717934654\", \"status_code\": \"201\", \"fraud_status\": \"accept\", \"gross_amount\": \"150000.00\", \"payment_type\": \"qris\", \"signature_key\": \"17ae65866bf64a493c61c7395898e9ebd4b746854053ffbe8d32da864901b300ca511befab1b1f78f5c3c37573bea73fadaa07043773bea5cde6c9cdd376153f\", \"status_message\": \"Success, transaction is found\", \"transaction_id\": \"cdea702e-88cc-4475-a811-925ca07291cf\", \"transaction_time\": \"2026-12-08 10:27:12\", \"transaction_status\": \"pending\"}', '150000.00', 'qris', 'expired', NULL, '2026-12-08 10:56:59', NULL, NULL, '2026-12-08 03:27:03', '2026-12-08 04:22:43'),
(18, 15, 'midtrans', 'JR-CN9X4ASL-1', NULL, 'a2745903-a9d6-4cdc-8fca-96e5d4d421fc', '{\"redirect_url\": \"https://app.sandbox.midtrans.com/snap/v4/redirection/a2745903-a9d6-4cdc-8fca-96e5d4d421fc\"}', '445000.00', NULL, 'expired', NULL, '2026-12-08 11:53:35', NULL, NULL, '2026-12-08 04:23:42', '2026-12-14 11:42:48'),
(19, 16, 'midtrans', 'JR-57DMQZEG-1', '2e61158e-b2f3-421b-ab3a-21c6bdf0f7c1', 'd70df69e-0a02-4901-b4cd-525c5f511fa4', '{\"currency\": \"IDR\", \"order_id\": \"JR-57DMQZEG-1\", \"va_numbers\": [{\"bank\": \"bca\", \"va_number\": \"34654573338682401651400\"}], \"expiry_time\": \"2026-12-09 09:39:04\", \"merchant_id\": \"M717934654\", \"status_code\": \"200\", \"fraud_status\": \"accept\", \"gross_amount\": \"100000.00\", \"payment_type\": \"bank_transfer\", \"signature_key\": \"86c11e3197ec51641292116e3aef44c592d1a21a1d61aaf0d5862798db4ccaa60b07563bc5964bebd256b28af0e320ec1d614c3430632aa6d14c3040311e4cb7\", \"status_message\": \"Success, transaction is found\", \"transaction_id\": \"2e61158e-b2f3-421b-ab3a-21c6bdf0f7c1\", \"payment_amounts\": [], \"settlement_time\": \"2026-12-09 09:11:34\", \"transaction_time\": \"2026-12-09 09:10:27\", \"transaction_status\": \"settlement\"}', '100000.00', 'bank_transfer', 'paid', '2026-12-09 09:11:41', '2026-12-09 09:40:00', NULL, NULL, '2026-12-09 02:10:04', '2026-12-09 02:11:41'),
(20, 17, 'midtrans', 'JR-GDFXHXNK-1', '69165338-5c50-4634-b7f9-cc49aaca594c', '9ed8b568-d223-4bc8-869f-ba840b65a5bd', '{\"bill_key\": \"229467293393\", \"currency\": \"IDR\", \"order_id\": \"JR-GDFXHXNK-1\", \"biller_code\": \"70012\", \"expiry_time\": \"2026-12-09 09:44:25\", \"merchant_id\": \"M717934654\", \"status_code\": \"200\", \"fraud_status\": \"accept\", \"gross_amount\": \"100000.00\", \"payment_type\": \"echannel\", \"signature_key\": \"eb4b1796a029d94a43941b11f0c07c3f7ac4f6b6758c276b1133ddea88c3da6f7053c70f11e4c99a122452220bd276a75ec75e32569307b9b9afba98a139791f\", \"status_message\": \"Success, transaction is found\", \"transaction_id\": \"69165338-5c50-4634-b7f9-cc49aaca594c\", \"settlement_time\": \"2026-12-09 09:17:45\", \"transaction_time\": \"2026-12-09 09:16:45\", \"transaction_status\": \"settlement\"}', '100000.00', 'echannel', 'paid', '2026-12-09 09:17:47', '2026-12-09 09:45:12', NULL, NULL, '2026-12-09 02:15:25', '2026-12-09 02:17:47'),
(21, 18, 'midtrans', 'JR-WXWW8Y79-1', '23d5a15f-6813-4588-a359-a9d3bcd7dffc', '6ecdfe52-8680-489c-92c7-93903e4371e6', '{\"currency\": \"IDR\", \"order_id\": \"JR-WXWW8Y79-1\", \"va_numbers\": [{\"bank\": \"bca\", \"va_number\": \"34654418572437136265636\"}], \"expiry_time\": \"2026-12-09 21:32:31\", \"merchant_id\": \"M717934654\", \"status_code\": \"200\", \"fraud_status\": \"accept\", \"gross_amount\": \"100000.00\", \"payment_type\": \"bank_transfer\", \"signature_key\": \"520906a7db408f6e153f0389c10fcd3f04634cf6b6ed26f9938e19b718326d07c031b26719a28a0860c3df5f6023b54fdb7c806beac517176145dec6725cb339\", \"status_message\": \"Success, transaction is found\", \"transaction_id\": \"23d5a15f-6813-4588-a359-a9d3bcd7dffc\", \"payment_amounts\": [], \"settlement_time\": \"2026-12-09 21:04:01\", \"transaction_time\": \"2026-12-09 21:03:42\", \"transaction_status\": \"settlement\"}', '100000.00', 'bank_transfer', 'paid', '2026-12-09 21:03:59', '2026-12-09 21:33:27', NULL, NULL, '2026-12-09 14:03:31', '2026-12-09 14:03:59'),
(22, 19, 'midtrans', 'JR-RLMX3WDU-1', '520727e0-02a4-414f-9650-ee2b736b653b', '438ca584-e7fb-4d23-9032-35caa1d85c03', '{\"currency\": \"IDR\", \"order_id\": \"JR-RLMX3WDU-1\", \"va_numbers\": [{\"bank\": \"bca\", \"va_number\": \"34654132943177022744006\"}], \"expiry_time\": \"2026-12-09 21:37:59\", \"merchant_id\": \"M717934654\", \"status_code\": \"200\", \"fraud_status\": \"accept\", \"gross_amount\": \"175000.00\", \"payment_type\": \"bank_transfer\", \"signature_key\": \"6de5e45feb7fe2beede0605a821b8bab103c2ae348bcafa45896f4fcdcce6f2659533a7562216d233749567ffc517cb7335c747aa5d513abc3c466e36bef2b24\", \"status_message\": \"Success, transaction is found\", \"transaction_id\": \"520727e0-02a4-414f-9650-ee2b736b653b\", \"payment_amounts\": [], \"settlement_time\": \"2026-12-09 21:09:22\", \"transaction_time\": \"2026-12-09 21:09:09\", \"transaction_status\": \"settlement\"}', '175000.00', 'bank_transfer', 'paid', '2026-12-09 21:09:22', '2026-12-09 21:38:56', NULL, NULL, '2026-12-09 14:08:59', '2026-12-09 14:09:22'),
(23, 20, 'midtrans', 'JR-ZF86UPWE-1', NULL, 'd6dc3d85-d290-4897-954a-3901a2a513b2', '{\"redirect_url\": \"https://app.sandbox.midtrans.com/snap/v4/redirection/d6dc3d85-d290-4897-954a-3901a2a513b2\"}', '65000.00', NULL, 'expired', NULL, '2026-12-09 21:45:30', NULL, NULL, '2026-12-09 14:15:31', '2026-12-09 16:21:19'),
(24, 21, 'midtrans', 'JR-DLSYPYUD-1', '7cc097d5-0d3c-4321-9b5e-e14fc20b366e', 'f5803a96-484b-42de-bc6f-14338708756c', '{\"currency\": \"IDR\", \"order_id\": \"JR-DLSYPYUD-1\", \"va_numbers\": [{\"bank\": \"bca\", \"va_number\": \"34654310653655183113534\"}], \"expiry_time\": \"2026-12-09 21:46:19\", \"merchant_id\": \"M717934654\", \"status_code\": \"200\", \"fraud_status\": \"accept\", \"gross_amount\": \"160000.00\", \"payment_type\": \"bank_transfer\", \"signature_key\": \"8e96cb846dc08d36424ddec920c4b6658d37959a5c519bf0248d6fbd91e957a88043506389d5ec694dcba983a1e4d0775e3fc6a63a4d7a390b268d4b4d9e159a\", \"status_message\": \"Success, transaction is found\", \"transaction_id\": \"7cc097d5-0d3c-4321-9b5e-e14fc20b366e\", \"payment_amounts\": [], \"settlement_time\": \"2026-12-09 21:17:43\", \"transaction_time\": \"2026-12-09 21:17:33\", \"transaction_status\": \"settlement\"}', '160000.00', 'bank_transfer', 'paid', '2026-12-09 21:17:42', '2026-12-09 21:47:17', NULL, NULL, '2026-12-09 14:17:19', '2026-12-09 14:17:42'),
(25, 23, 'midtrans', 'JR-K3J7TYSQ-1', NULL, '2f3751d5-9f43-41ad-873b-cb639de7f732', '{\"redirect_url\": \"https://app.sandbox.midtrans.com/snap/v4/redirection/2f3751d5-9f43-41ad-873b-cb639de7f732\"}', '150000.00', NULL, 'expired', NULL, '2026-12-13 14:01:13', NULL, NULL, '2026-12-13 06:31:23', '2026-12-14 11:42:44'),
(26, 24, 'midtrans', 'JR-GCB7DK2B-1', 'c2078be4-0240-476e-80e0-80842806ba36', 'da98dae8-8977-411d-b23b-3bb55a040c03', '{\"currency\": \"IDR\", \"order_id\": \"JR-GCB7DK2B-1\", \"expiry_time\": \"2026-12-13 14:01:38\", \"merchant_id\": \"M717934654\", \"status_code\": \"200\", \"fraud_status\": \"accept\", \"gross_amount\": \"130000.00\", \"payment_type\": \"gopay\", \"signature_key\": \"79b8eccbfde6a4d2c04709a9a1412f346769447b55e114819a43517c130b205541bb89b5c1c643d09e2e29e9362f8659bbc870712fd2da3de0a3be7cf98ecb00\", \"status_message\": \"Success, transaction is found\", \"transaction_id\": \"c2078be4-0240-476e-80e0-80842806ba36\", \"settlement_time\": \"2026-12-13 13:32:51\", \"transaction_time\": \"2026-12-13 13:32:47\", \"transaction_status\": \"settlement\"}', '130000.00', 'gopay', 'refund_pending', '2026-12-13 13:33:03', '2026-12-13 14:02:34', '130000.00', NULL, '2026-12-13 06:32:38', '2026-12-14 02:14:40'),
(27, 25, 'midtrans', 'JR-NE8H48KA-1', '1b4c004a-d413-4420-ad29-3c1e990894a3', '09cb1d6a-3cf3-44bb-8a0b-e235de592e42', '{\"currency\": \"IDR\", \"order_id\": \"JR-NE8H48KA-1\", \"va_numbers\": [{\"bank\": \"bca\", \"va_number\": \"34654081219962483997644\"}], \"expiry_time\": \"2026-12-14 09:44:28\", \"merchant_id\": \"M717934654\", \"status_code\": \"200\", \"fraud_status\": \"accept\", \"gross_amount\": \"100000.00\", \"payment_type\": \"bank_transfer\", \"signature_key\": \"79462edb225fa05c5d2a9c845594916f315537430b7f8f71c910427ed450513971f575a750c4fccc7f14ce51c9e9203f7afdd41315e37f6c3ab4a436ca08db56\", \"status_message\": \"Success, transaction is found\", \"transaction_id\": \"1b4c004a-d413-4420-ad29-3c1e990894a3\", \"payment_amounts\": [], \"settlement_time\": \"2026-12-14 09:16:11\", \"transaction_time\": \"2026-12-14 09:15:41\", \"transaction_status\": \"settlement\"}', '100000.00', 'bank_transfer', 'paid', '2026-12-14 09:16:16', '2026-12-14 09:45:25', NULL, NULL, '2026-12-14 02:15:28', '2026-12-14 02:16:16'),
(28, 27, 'midtrans', 'JR-DPKV93XT-1', '9c7c32ed-e8a0-4bdb-b25c-8e151df12e31', '8add5481-4999-4062-bf1c-4c7beb578fbd', '{\"currency\": \"IDR\", \"order_id\": \"JR-DPKV93XT-1\", \"va_numbers\": [{\"bank\": \"bca\", \"va_number\": \"34654048892823778194159\"}], \"expiry_time\": \"2026-12-14 18:10:09\", \"merchant_id\": \"M717934654\", \"status_code\": \"200\", \"fraud_status\": \"accept\", \"gross_amount\": \"175000.00\", \"payment_type\": \"bank_transfer\", \"signature_key\": \"86e37444a8d1174ebf9dc838d5278a40836b9e4a9235300c8ad3cb4e50bc2d564fb4dfba8021639c6fa1b0b09353ea696db0bc0fab8ee6e9ca84e56b11f3695a\", \"status_message\": \"Success, transaction is found\", \"transaction_id\": \"9c7c32ed-e8a0-4bdb-b25c-8e151df12e31\", \"payment_amounts\": [], \"settlement_time\": \"2026-12-14 17:41:28\", \"transaction_time\": \"2026-12-14 17:41:20\", \"transaction_status\": \"settlement\"}', '175000.00', 'bank_transfer', 'paid', '2026-12-14 17:41:33', '2026-12-14 18:11:08', NULL, NULL, '2026-12-14 10:41:09', '2026-12-14 10:41:33'),
(29, 30, 'midtrans', 'JR-KYXDPP9N-1', '3fe4c354-94c6-4a55-8e0b-16674ad713c0', '3f28e292-1347-470d-b570-36f94717a583', '{\"currency\": \"IDR\", \"order_id\": \"JR-KYXDPP9N-1\", \"expiry_time\": \"2026-12-14 20:50:52\", \"merchant_id\": \"M717934654\", \"status_code\": \"200\", \"fraud_status\": \"accept\", \"gross_amount\": \"95000.00\", \"payment_type\": \"gopay\", \"signature_key\": \"0ef6e32edd6f3ea2d633a773bab8ae17ab0a678efa65c6e97c54bc8fafb9b54a3243751ed8b4cb519b23c2baccea68584ebf79d69d9a7efe8494fce20ceff196\", \"status_message\": \"Success, transaction is found\", \"transaction_id\": \"3fe4c354-94c6-4a55-8e0b-16674ad713c0\", \"settlement_time\": \"2026-12-14 20:22:02\", \"transaction_time\": \"2026-12-14 20:22:00\", \"transaction_status\": \"settlement\"}', '95000.00', 'gopay', 'refund_pending', '2026-12-14 20:22:08', '2026-12-14 20:51:43', '95000.00', NULL, '2026-12-14 13:21:52', '2026-12-14 13:25:30'),
(30, 31, 'midtrans', 'JR-CP6PA2JU-1', 'eedef715-9310-442c-bd89-c14b66a60c29', '18314203-dfa9-4741-a355-378059cc8c41', '{\"currency\": \"IDR\", \"order_id\": \"JR-CP6PA2JU-1\", \"expiry_time\": \"2026-12-14 20:58:28\", \"merchant_id\": \"M717934654\", \"status_code\": \"200\", \"fraud_status\": \"accept\", \"gross_amount\": \"100000.00\", \"payment_type\": \"gopay\", \"signature_key\": \"3d57d6a3612fdc481bc22c336f66f047c431a06220769ad99332d126776fd67a01bce6160258feac6532e436ce181b8a2d8303d63e58d96d2df45564ff49025f\", \"status_message\": \"Success, transaction is found\", \"transaction_id\": \"eedef715-9310-442c-bd89-c14b66a60c29\", \"settlement_time\": \"2026-12-14 20:29:41\", \"transaction_time\": \"2026-12-14 20:29:36\", \"transaction_status\": \"settlement\"}', '100000.00', 'gopay', 'refund_pending', '2026-12-14 20:29:47', '2026-12-14 20:59:22', '100000.00', NULL, '2026-12-14 13:29:28', '2026-12-14 13:37:16'),
(31, 32, 'midtrans', 'JR-ASJRQ5JH-1', '4828cd61-4eb4-45bc-8c00-34bface20eef', 'a32a6720-a2be-4ff5-bf14-65258b73a66a', '{\"currency\": \"IDR\", \"order_id\": \"JR-ASJRQ5JH-1\", \"expiry_time\": \"2026-12-14 21:35:31\", \"merchant_id\": \"M717934654\", \"status_code\": \"200\", \"fraud_status\": \"accept\", \"gross_amount\": \"100000.00\", \"payment_type\": \"gopay\", \"signature_key\": \"6ff0c8a47c2fb1fd202ad194adb78222d7328a208a87742836acbce500dc63a156d644947b4b9922449cf1b4310a547818a3d66cebae9d746be4902131afe7ea\", \"status_message\": \"Success, transaction is found\", \"transaction_id\": \"4828cd61-4eb4-45bc-8c00-34bface20eef\", \"settlement_time\": \"2026-12-14 21:06:48\", \"transaction_time\": \"2026-12-14 21:06:43\", \"transaction_status\": \"settlement\"}', '100000.00', 'gopay', 'refund_pending', '2026-12-14 21:06:53', '2026-12-14 21:36:30', '100000.00', NULL, '2026-12-14 14:06:31', '2026-12-14 14:07:37'),
(32, 33, 'midtrans', 'JR-7GKHJSMR-1', '39c3d71d-84f7-4e07-83f5-8615b6756781', '21728ec2-4b88-44f2-ae5c-c32acc8ce83f', '{\"currency\": \"IDR\", \"order_id\": \"JR-7GKHJSMR-1\", \"expiry_time\": \"2026-12-14 21:36:53\", \"merchant_id\": \"M717934654\", \"status_code\": \"200\", \"fraud_status\": \"accept\", \"gross_amount\": \"200000.00\", \"payment_type\": \"gopay\", \"signature_key\": \"052e8104e9dc2a4dc788ab8d801367c8f487092d2f34109b0f818c975e6438a55f85a5df2e7c77822315e188a8c59e497e6ba8f9473073149a2d5af5242c727f\", \"status_message\": \"Success, transaction is found\", \"transaction_id\": \"39c3d71d-84f7-4e07-83f5-8615b6756781\", \"settlement_time\": \"2026-12-14 21:08:01\", \"transaction_time\": \"2026-12-14 21:07:58\", \"transaction_status\": \"settlement\"}', '200000.00', 'gopay', 'paid', '2026-12-14 21:08:06', '2026-12-14 21:37:52', NULL, NULL, '2026-12-14 14:07:53', '2026-12-14 14:08:06'),
(33, 34, 'midtrans', 'JR-W7V3FYJP-1', '05da79a5-1d3f-4bab-ae40-420b46bbce56', '598a2731-5ecc-4a62-a766-2ea81e58d4d2', '{\"currency\": \"IDR\", \"order_id\": \"JR-W7V3FYJP-1\", \"expiry_time\": \"2026-12-14 22:19:42\", \"merchant_id\": \"M717934654\", \"status_code\": \"200\", \"fraud_status\": \"accept\", \"gross_amount\": \"100000.00\", \"payment_type\": \"gopay\", \"signature_key\": \"5ad63a95b76219adae9ec6156d3030a44b38303f07a22412ecebdb2e179260a35d2d82624fc38c19da11c557158a2cf97948b41995e938e56d312c350de298bd\", \"status_message\": \"Success, transaction is found\", \"transaction_id\": \"05da79a5-1d3f-4bab-ae40-420b46bbce56\", \"settlement_time\": \"2026-12-14 21:51:47\", \"transaction_time\": \"2026-12-14 21:51:45\", \"transaction_status\": \"settlement\"}', '100000.00', 'gopay', 'refund_pending', '2026-12-14 21:51:48', '2026-12-14 22:20:17', '100000.00', NULL, '2026-12-14 14:51:42', '2026-12-14 14:55:28'),
(34, 35, 'midtrans', 'JR-JEEMHKVA-1', '2673798a-4337-4551-9904-cccaf7092e70', '9275e5f3-ffcc-4d67-b9ff-f42f1eaeb658', '{\"currency\": \"IDR\", \"order_id\": \"JR-JEEMHKVA-1\", \"expiry_time\": \"2026-12-14 22:44:29\", \"merchant_id\": \"M717934654\", \"status_code\": \"200\", \"fraud_status\": \"accept\", \"gross_amount\": \"100000.00\", \"payment_type\": \"gopay\", \"signature_key\": \"28b498f797fb793e3c660473b3c1b5a8d6b8885a20560032e5dd1219b6a988e22f4dc2fe97c1d2b35cad136f87b106e71ee98e3a6b30b70485b7fc01ff521da1\", \"status_message\": \"Success, transaction is found\", \"transaction_id\": \"2673798a-4337-4551-9904-cccaf7092e70\", \"settlement_time\": \"2026-12-14 22:15:34\", \"transaction_time\": \"2026-12-14 22:15:32\", \"transaction_status\": \"settlement\"}', '100000.00', 'gopay', 'refund_pending', '2026-12-14 22:15:36', '2026-12-14 22:45:27', '100000.00', NULL, '2026-12-14 15:15:29', '2026-12-14 15:19:29');

-- --------------------------------------------------------

--
-- Struktur dari tabel `personal_access_tokens`
--

CREATE TABLE `personal_access_tokens` (
  `id` bigint UNSIGNED NOT NULL,
  `tokenable_type` varchar(255) COLLATE utf8mb4_unicode_ci NOT NULL,
  `tokenable_id` bigint UNSIGNED NOT NULL,
  `name` varchar(255) COLLATE utf8mb4_unicode_ci NOT NULL,
  `token` varchar(64) COLLATE utf8mb4_unicode_ci NOT NULL,
  `abilities` text COLLATE utf8mb4_unicode_ci,
  `last_used_at` timestamp NULL DEFAULT NULL,
  `expires_at` timestamp NULL DEFAULT NULL,
  `created_at` timestamp NULL DEFAULT NULL,
  `updated_at` timestamp NULL DEFAULT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

--
-- Dumping data untuk tabel `personal_access_tokens`
--

INSERT INTO `personal_access_tokens` (`id`, `tokenable_type`, `tokenable_id`, `name`, `token`, `abilities`, `last_used_at`, `expires_at`, `created_at`, `updated_at`) VALUES
(4, 'App\\Models\\User', 10, 'mobile', 'd005abad75db9bf15c4b5d43aa0dfac14a655b9ea065ce4a41c55b0a535577b2', '[\"*\"]', '2026-12-15 07:38:32', NULL, '2026-12-02 04:26:20', '2026-12-15 07:38:32'),
(5, 'App\\Models\\User', 10, 'mobile', '8f390dee3bb6b2234fc907b77dc781ce7c63dc26f3cbaa2ed9063c77b9627981', '[\"*\"]', '2026-12-07 03:52:46', NULL, '2026-12-04 06:12:10', '2026-12-07 03:52:46'),
(6, 'App\\Models\\User', 9, 'mobile', '3e97c2e5cbd351bf0d02e4710f78af0a2eb2dab18bdd93c691eba03b94c8b081', '[\"*\"]', '2026-12-07 02:59:27', NULL, '2026-12-04 06:12:20', '2026-12-07 02:59:27'),
(7, 'App\\Models\\User', 11, 'mobile', 'd83b025b100b04b36f5c6a1ae14de713dc85c855f1adc2829d1e8b26503bfd24', '[\"*\"]', '2026-12-14 11:42:54', NULL, '2026-12-08 03:24:39', '2026-12-14 11:42:54'),
(9, 'App\\Models\\User', 13, 'mobile', '4746ea97b67e19b1a1895752fb27226e64c62dae8edd5850087b3cc88dddfecc', '[\"*\"]', '2026-12-14 14:12:21', NULL, '2026-12-09 02:02:18', '2026-12-14 14:12:21'),
(14, 'App\\Models\\User', 14, 'mobile', '3d590f098b40795b01aa5e19355be78c155d4f4ac34d651361a0f76436c37da9', '[\"*\"]', '2026-12-14 10:42:32', NULL, '2026-12-09 16:23:15', '2026-12-14 10:42:32'),
(23, 'App\\Models\\User', 17, 'mobile', '390f4569555efd5ee4e75520e9aca206893ac06fcc6df37fc7c218589cc661af', '[\"*\"]', '2026-12-14 16:35:52', NULL, '2026-12-14 16:28:25', '2026-12-14 16:35:52'),
(24, 'App\\Models\\User', 19, 'mobile', '3c7da9377abcb0ddc40e437437f0e5ed6001b6dd70fd3eb150cacb65b55093d5', '[\"*\"]', '2026-12-14 19:12:12', NULL, '2026-12-14 18:33:29', '2026-12-14 19:12:12');

-- --------------------------------------------------------

--
-- Struktur dari tabel `property_sizes`
--

CREATE TABLE `property_sizes` (
  `id` bigint UNSIGNED NOT NULL,
  `property_type_id` bigint UNSIGNED NOT NULL,
  `size_name` varchar(100) COLLATE utf8mb4_unicode_ci NOT NULL,
  `min_area` decimal(10,2) DEFAULT NULL,
  `max_area` decimal(10,2) DEFAULT NULL,
  `is_active` tinyint(1) NOT NULL DEFAULT '1'
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

--
-- Dumping data untuk tabel `property_sizes`
--

INSERT INTO `property_sizes` (`id`, `property_type_id`, `size_name`, `min_area`, `max_area`, `is_active`) VALUES
(1, 1, 'Rumah Kecil', '21.00', '45.00', 1),
(2, 1, 'Rumah Sedang', '46.00', '90.00', 1),
(3, 1, 'Rumah Besar', '91.00', '200.00', 1),
(4, 2, 'Apartemen Kecil', '15.00', '35.00', 1),
(5, 2, 'Apartemen Sedang', '36.00', '65.00', 1),
(6, 2, 'Apartemen Besar', '66.00', '150.00', 1);

-- --------------------------------------------------------

--
-- Struktur dari tabel `property_types`
--

CREATE TABLE `property_types` (
  `id` bigint UNSIGNED NOT NULL,
  `type_name` varchar(100) COLLATE utf8mb4_unicode_ci NOT NULL,
  `is_active` tinyint(1) NOT NULL DEFAULT '1'
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

--
-- Dumping data untuk tabel `property_types`
--

INSERT INTO `property_types` (`id`, `type_name`, `is_active`) VALUES
(1, 'Rumah', 1),
(2, 'Apartemen', 1),
(3, 'Gudang', 1);

-- --------------------------------------------------------

--
-- Struktur dari tabel `ratings`
--

CREATE TABLE `ratings` (
  `id` bigint UNSIGNED NOT NULL,
  `order_id` bigint UNSIGNED NOT NULL,
  `mitra_id` bigint UNSIGNED NOT NULL,
  `customer_id` bigint UNSIGNED DEFAULT NULL,
  `rating` tinyint UNSIGNED NOT NULL,
  `review` text COLLATE utf8mb4_unicode_ci,
  `created_at` timestamp NULL DEFAULT NULL,
  `updated_at` timestamp NULL DEFAULT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

--
-- Dumping data untuk tabel `ratings`
--

INSERT INTO `ratings` (`id`, `order_id`, `mitra_id`, `customer_id`, `rating`, `review`, `created_at`, `updated_at`) VALUES
(1, 7, 5, 9, 5, 'mantap', '2026-12-03 01:21:37', '2026-12-03 01:21:37'),
(2, 10, 5, 9, 5, NULL, '2026-12-04 08:10:32', '2026-12-04 08:10:32'),
(3, 16, 7, 7, 5, NULL, '2026-12-09 14:05:33', '2026-12-09 14:05:33'),
(4, 17, 7, 9, 4, NULL, '2026-12-09 14:06:46', '2026-12-09 14:06:46'),
(5, 18, 7, 9, 5, NULL, '2026-12-09 14:07:37', '2026-12-09 14:07:37'),
(6, 19, 7, 9, 5, NULL, '2026-12-09 14:11:17', '2026-12-09 14:11:17'),
(7, 27, 7, 14, 5, NULL, '2026-12-14 10:42:20', '2026-12-14 10:42:20');

-- --------------------------------------------------------

--
-- Struktur dari tabel `services`
--

CREATE TABLE `services` (
  `id` bigint UNSIGNED NOT NULL,
  `category_id` bigint UNSIGNED NOT NULL,
  `service_name` varchar(100) COLLATE utf8mb4_unicode_ci NOT NULL,
  `description` text COLLATE utf8mb4_unicode_ci,
  `duration_minutes` int UNSIGNED DEFAULT NULL,
  `is_active` tinyint(1) NOT NULL DEFAULT '1',
  `created_at` timestamp NULL DEFAULT NULL,
  `updated_at` timestamp NULL DEFAULT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

--
-- Dumping data untuk tabel `services`
--

INSERT INTO `services` (`id`, `category_id`, `service_name`, `description`, `duration_minutes`, `is_active`, `created_at`, `updated_at`) VALUES
(1, 1, 'Bersih Rumah Menyeluruh', 'Pembersihan lengkap ruang keluarga, kamar tidur, dapur, dan kamar mandi.', 120, 1, '2026-11-29 12:08:08', '2026-11-29 12:08:09'),
(2, 2, 'Pemotongan Rumput Halaman', 'Pemotongan dan perapian rumput halaman rumah hingga rata dan bersih.', 120, 1, '2026-11-29 12:08:08', '2026-11-29 12:08:09'),
(3, 3, 'Pemangkasan Pohon & Ranting', 'Pemangkasan dahan dan ranting pohon agar rapi serta aman.', 120, 1, '2026-11-29 12:08:08', '2026-11-29 12:08:09'),
(4, 1, 'Menyapu & Mengepel Lantai', 'Penyapuan debu menyeluruh dan pengepelan lantai dengan cairan higienis.', 120, 1, '2026-11-29 12:08:09', '2026-11-29 12:08:09'),
(5, 1, 'Membersihkan Barang & Perabot', 'Pembersihan debu lemari, meja, rak, kaca jendela, dan perabot rumah.', 120, 1, '2026-11-29 12:08:09', '2026-11-29 12:08:09'),
(6, 1, 'Pembersihan Sofa & Kasur', 'Vakum debu, tungau, dan pembersihan noda ringan pada sofa serta kasur.', 120, 1, '2026-11-29 12:08:10', '2026-11-29 12:08:10'),
(7, 1, 'Pembersihan Dapur & Kulkas', 'Pembersihan area kompor, wastafel, meja dapur, dan bagian dalam kulkas.', 120, 1, '2026-11-29 12:08:10', '2026-11-29 12:08:10'),
(8, 2, 'Perapian Taman & Semak Hias', 'Pencabutan gulma liar, pembentukan semak hias, dan penyapuan taman.', 120, 1, '2026-11-29 12:08:10', '2026-11-29 12:08:10'),
(9, 2, 'Pembersihan & Buang Sampah Rumput', 'Pengumpulan potongan rumput kering, daun gugur, dan pengemasan rapi.', 120, 1, '2026-11-29 12:08:10', '2026-11-29 12:08:10'),
(10, 3, 'Tebang Rapi & Angkut Ranting', 'Pemotongan cabang pohon berlebih beserta perapian dan pengikatan ranting.', 120, 1, '2026-11-29 12:08:10', '2026-11-29 12:08:10'),
(11, 4, 'Pembersihan AC', 'Membersihkan ac sampai', NULL, 1, '2026-12-13 06:24:45', '2026-12-13 06:24:45');

-- --------------------------------------------------------

--
-- Struktur dari tabel `service_addons`
--

CREATE TABLE `service_addons` (
  `id` bigint UNSIGNED NOT NULL,
  `service_id` bigint UNSIGNED NOT NULL,
  `addon_name` varchar(100) COLLATE utf8mb4_unicode_ci NOT NULL,
  `description` text COLLATE utf8mb4_unicode_ci,
  `price` decimal(12,2) NOT NULL,
  `is_active` tinyint(1) NOT NULL DEFAULT '1'
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

--
-- Dumping data untuk tabel `service_addons`
--

INSERT INTO `service_addons` (`id`, `service_id`, `addon_name`, `description`, `price`, `is_active`) VALUES
(1, 1, 'Pembersihan Sofa', NULL, '50000.00', 0),
(2, 1, 'Pembersihan Kulkas', NULL, '35000.00', 0),
(3, 1, 'Cuci Karpet', NULL, '60000.00', 0),
(4, 2, 'Buang Sampah Rumput', NULL, '25000.00', 0),
(5, 3, 'Angkut Ranting', NULL, '50000.00', 0);

-- --------------------------------------------------------

--
-- Struktur dari tabel `service_categories`
--

CREATE TABLE `service_categories` (
  `id` bigint UNSIGNED NOT NULL,
  `category_name` varchar(100) COLLATE utf8mb4_unicode_ci NOT NULL,
  `description` text COLLATE utf8mb4_unicode_ci,
  `image_path` varchar(255) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `is_active` tinyint(1) NOT NULL DEFAULT '1'
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

--
-- Dumping data untuk tabel `service_categories`
--

INSERT INTO `service_categories` (`id`, `category_name`, `description`, `image_path`, `is_active`) VALUES
(1, 'Bersih-Bersih Rumah', 'Layanan kebersihan menyeluruh dalam ruangan dan perabot rumah.', 'service-categories/service_home_cleaning.jpg', 1),
(2, 'Pemotongan Rumput', 'Perawatan halaman rumput, taman rumah, dan pembersihan semak.', 'service-categories/service_lawn_mowing.jpg', 1),
(3, 'Pemangkasan Pohon', 'Pemangkasan dahan, perapian pohon hias, dan angkut ranting.', 'service-categories/service_tree_trimming.jpg', 1),
(4, 'Pembersihan barang elektronik rumah', 'Bersihhhhhh', 'service-categories/aLMOcXf5QNHtqDbWHPEmCOWv866djmBlMw20x80F.jpg', 0);

-- --------------------------------------------------------

--
-- Struktur dari tabel `service_prices`
--

CREATE TABLE `service_prices` (
  `id` bigint UNSIGNED NOT NULL,
  `service_id` bigint UNSIGNED NOT NULL,
  `property_size_id` bigint UNSIGNED NOT NULL,
  `price` decimal(12,2) NOT NULL,
  `is_active` tinyint(1) NOT NULL DEFAULT '1',
  `created_at` timestamp NULL DEFAULT NULL,
  `updated_at` timestamp NULL DEFAULT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

--
-- Dumping data untuk tabel `service_prices`
--

INSERT INTO `service_prices` (`id`, `service_id`, `property_size_id`, `price`, `is_active`, `created_at`, `updated_at`) VALUES
(1, 1, 1, '100000.00', 1, '2026-11-29 12:08:08', '2026-11-29 12:08:08'),
(2, 1, 2, '150000.00', 1, '2026-11-29 12:08:08', '2026-11-29 12:08:08'),
(3, 1, 3, '200000.00', 1, '2026-11-29 12:08:08', '2026-11-29 12:08:08'),
(4, 1, 4, '80000.00', 1, '2026-11-29 12:08:08', '2026-11-29 12:08:08'),
(5, 1, 5, '120000.00', 1, '2026-11-29 12:08:08', '2026-11-29 12:08:08'),
(6, 2, 1, '75000.00', 1, '2026-11-29 12:08:08', '2026-11-29 12:08:08'),
(7, 2, 2, '125000.00', 1, '2026-11-29 12:08:08', '2026-11-29 12:08:08'),
(8, 2, 3, '200000.00', 1, '2026-11-29 12:08:08', '2026-11-29 12:08:08'),
(9, 3, 1, '150000.00', 1, '2026-11-29 12:08:08', '2026-11-29 12:08:08'),
(10, 3, 2, '250000.00', 1, '2026-11-29 12:08:08', '2026-11-29 12:08:08'),
(11, 3, 3, '400000.00', 1, '2026-11-29 12:08:08', '2026-11-29 12:08:08'),
(12, 4, 1, '75000.00', 1, '2026-11-29 12:08:09', '2026-11-29 12:08:09'),
(13, 4, 2, '110000.00', 1, '2026-11-29 12:08:09', '2026-11-29 12:08:09'),
(14, 4, 3, '150000.00', 1, '2026-11-29 12:08:09', '2026-11-29 12:08:09'),
(15, 4, 4, '65000.00', 1, '2026-11-29 12:08:09', '2026-11-29 12:08:09'),
(16, 4, 5, '95000.00', 1, '2026-11-29 12:08:09', '2026-11-29 12:08:09'),
(17, 5, 1, '80000.00', 1, '2026-11-29 12:08:09', '2026-11-29 12:08:09'),
(18, 5, 2, '115000.00', 1, '2026-11-29 12:08:09', '2026-11-29 12:08:09'),
(19, 5, 3, '160000.00', 1, '2026-11-29 12:08:09', '2026-11-29 12:08:09'),
(20, 5, 4, '70000.00', 1, '2026-11-29 12:08:10', '2026-11-29 12:08:10'),
(21, 5, 5, '100000.00', 1, '2026-11-29 12:08:10', '2026-11-29 12:08:10'),
(22, 6, 1, '95000.00', 1, '2026-11-29 12:08:10', '2026-11-29 12:08:10'),
(23, 6, 2, '135000.00', 1, '2026-11-29 12:08:10', '2026-11-29 12:08:10'),
(24, 6, 3, '185000.00', 1, '2026-11-29 12:08:10', '2026-11-29 12:08:10'),
(25, 6, 4, '85000.00', 1, '2026-11-29 12:08:10', '2026-11-29 12:08:10'),
(26, 6, 5, '120000.00', 1, '2026-11-29 12:08:10', '2026-11-29 12:08:10'),
(27, 7, 1, '90000.00', 1, '2026-11-29 12:08:10', '2026-11-29 12:08:10'),
(28, 7, 2, '130000.00', 1, '2026-11-29 12:08:10', '2026-11-29 12:08:10'),
(29, 7, 3, '175000.00', 1, '2026-11-29 12:08:10', '2026-11-29 12:08:10'),
(30, 7, 4, '80000.00', 1, '2026-11-29 12:08:10', '2026-11-29 12:08:10'),
(31, 7, 5, '115000.00', 1, '2026-11-29 12:08:10', '2026-11-29 12:08:10'),
(32, 8, 1, '90000.00', 1, '2026-11-29 12:08:10', '2026-11-29 12:08:10'),
(33, 8, 2, '140000.00', 1, '2026-11-29 12:08:10', '2026-11-29 12:08:10'),
(34, 8, 3, '220000.00', 1, '2026-11-29 12:08:10', '2026-11-29 12:08:10'),
(35, 9, 1, '65000.00', 1, '2026-11-29 12:08:10', '2026-11-29 12:08:10'),
(36, 9, 2, '95000.00', 1, '2026-11-29 12:08:10', '2026-11-29 12:08:10'),
(37, 9, 3, '140000.00', 1, '2026-11-29 12:08:10', '2026-11-29 12:08:10'),
(38, 10, 1, '180000.00', 1, '2026-11-29 12:08:10', '2026-11-29 12:08:10'),
(39, 10, 2, '290000.00', 1, '2026-11-29 12:08:10', '2026-11-29 12:08:10'),
(40, 10, 3, '450000.00', 1, '2026-11-29 12:08:10', '2026-11-29 12:08:10'),
(41, 1, 6, '160000.00', 1, '2026-12-02 12:22:06', '2026-12-02 12:22:06'),
(42, 4, 6, '130000.00', 1, '2026-12-02 12:22:06', '2026-12-02 12:22:06'),
(43, 5, 6, '135000.00', 1, '2026-12-02 12:22:06', '2026-12-02 12:22:06'),
(44, 6, 6, '160000.00', 1, '2026-12-02 12:22:06', '2026-12-02 12:22:06'),
(45, 7, 6, '155000.00', 1, '2026-12-02 12:22:06', '2026-12-02 12:22:06'),
(46, 11, 1, '20000.00', 1, '2026-12-13 06:24:45', '2026-12-13 06:24:45'),
(47, 11, 2, '50000.00', 1, '2026-12-13 06:24:45', '2026-12-13 06:24:45'),
(48, 11, 3, '80000.00', 1, '2026-12-13 06:24:45', '2026-12-13 06:24:45'),
(49, 11, 4, '15000.00', 1, '2026-12-13 06:24:45', '2026-12-13 06:24:45'),
(50, 11, 5, '30000.00', 1, '2026-12-13 06:24:45', '2026-12-13 06:24:45'),
(51, 11, 6, '79995.00', 1, '2026-12-13 06:24:45', '2026-12-13 06:24:45');

-- --------------------------------------------------------

--
-- Struktur dari tabel `users`
--

CREATE TABLE `users` (
  `id` bigint UNSIGNED NOT NULL,
  `full_name` varchar(100) COLLATE utf8mb4_unicode_ci NOT NULL,
  `phone` varchar(20) COLLATE utf8mb4_unicode_ci NOT NULL,
  `email` varchar(100) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `password` varchar(255) COLLATE utf8mb4_unicode_ci NOT NULL,
  `role` varchar(20) COLLATE utf8mb4_unicode_ci NOT NULL,
  `account_status` varchar(20) COLLATE utf8mb4_unicode_ci NOT NULL,
  `created_at` timestamp NULL DEFAULT NULL,
  `updated_at` timestamp NULL DEFAULT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

--
-- Dumping data untuk tabel `users`
--

INSERT INTO `users` (`id`, `full_name`, `phone`, `email`, `password`, `role`, `account_status`, `created_at`, `updated_at`) VALUES
(1, 'Admin Jasa Rumahan', '081200000001', NULL, '$2y$10$yNoB.2yb3dX2pIdzSJKgQOblwtaBGrOfMkKlWlUDiFPjhDGeGiudu', 'admin', 'active', '2026-11-29 12:08:11', '2026-11-29 12:08:11'),
(2, 'Budi Santoso', '081200000011', NULL, '$2y$10$yNoB.2yb3dX2pIdzSJKgQOblwtaBGrOfMkKlWlUDiFPjhDGeGiudu', 'customer', 'active', '2026-11-29 12:08:11', '2026-11-29 12:08:11'),
(3, 'Siti Aminah', '081200000012', NULL, '$2y$10$yNoB.2yb3dX2pIdzSJKgQOblwtaBGrOfMkKlWlUDiFPjhDGeGiudu', 'customer', 'active', '2026-11-29 12:08:11', '2026-11-29 12:08:11'),
(4, 'Andi Pratama', '081200000021', NULL, '$2y$10$yNoB.2yb3dX2pIdzSJKgQOblwtaBGrOfMkKlWlUDiFPjhDGeGiudu', 'mitra', 'active', '2026-11-29 12:08:11', '2026-11-29 12:08:11'),
(5, 'Dewi Lestari', '081200000022', NULL, '$2y$10$yNoB.2yb3dX2pIdzSJKgQOblwtaBGrOfMkKlWlUDiFPjhDGeGiudu', 'mitra', 'active', '2026-11-29 12:08:12', '2026-11-29 12:08:12'),
(6, 'Rudi Hartono', '081200000023', NULL, '$2y$10$yNoB.2yb3dX2pIdzSJKgQOblwtaBGrOfMkKlWlUDiFPjhDGeGiudu', 'mitra', 'active', '2026-11-29 12:08:12', '2026-11-29 12:08:12'),
(7, 'jay', '088888888888', NULL, '$2y$10$a7/c/KX1iZORDgMvd36OzOuDWYVMQTHvfc47t.yCBzhQSqT6F.snC', 'customer', 'active', '2026-12-01 10:59:10', '2026-12-01 10:59:10'),
(8, 'Yehez', '088888888881', NULL, '$2y$10$ydQ6Gk4L3aOG0KheUr2C.eD.k6doRK.MPHItftm1cbiNqH0eIX6P6', 'mitra', 'active', '2026-12-01 11:00:51', '2026-12-01 11:00:51'),
(9, 'Bambang', '081234567890', NULL, '$2y$10$wBXBxTCN01nW4VUnZBeKyO0UwkEY8ey5IKF035oeUJB2CQ99Q2k5S', 'customer', 'active', '2026-12-02 04:24:39', '2026-12-02 04:24:39'),
(10, 'Budii susanto', '081234567891', NULL, '$2y$10$0C4Tc4NHBw5/Y07KIieOq.RzK.s0akfxW8viJpGV3cY1KFPECzreS', 'mitra', 'active', '2026-12-02 04:26:19', '2026-12-02 04:26:19'),
(11, 'Yehezz', '087754354037', NULL, '$2y$10$GthlhDyJX14LU9SrJUHEH.H2jTpbpL5tLB9Nz6WnE8C02z3I1rV3q', 'customer', 'active', '2026-12-08 03:24:39', '2026-12-08 03:24:39'),
(12, 'Tehezz', '085973083960', NULL, '$2y$10$E75njGXQi2P5dChu2evBk.KrcDT5pGC0gHRCTGfLdvnDqHgVdz3He', 'mitra', 'active', '2026-12-08 03:26:12', '2026-12-08 03:26:12'),
(13, 'Ahmad Shabil', '081234567898', NULL, '$2y$10$/7ELS6bQnOPiQxplUuXBTOw5w/XrlgOVyoM58rup1LMhvVemxuI9S', 'mitra', 'active', '2026-12-09 02:02:17', '2026-12-09 02:02:17'),
(14, 'Akbar', '085123456789', NULL, '$2y$10$cmMeDnMx44u.fTP9pgesLuBrLHIFiTq22X4nFlQK1y5IizUUyew46', 'customer', 'active', '2026-12-09 16:23:15', '2026-12-09 16:23:15'),
(15, 'ciyoo', '08123456789', NULL, '$2y$10$3K5T7T/FBbgOJ37jKcSxBu.19.GB./4z0WA9aQtbabMz.zEu1Fn/m', 'customer', 'active', '2026-12-13 05:27:29', '2026-12-13 05:27:29'),
(16, 'ciyo', '0812345678910', NULL, '$2y$10$3GB26dZiYvdXQzce4X67ae489sAwn4oWqrSK.MelP.cPWOcB1rvMq', 'customer', 'active', '2026-12-14 12:57:23', '2026-12-14 12:57:23'),
(17, 'cyo', '08123456789101', NULL, '$2y$10$nblsepo4Mky8ga033kL/Pukx.qqfpaqC/RP7jP0oH3EWzp40D2IQS', 'mitra', 'active', '2026-12-14 13:59:59', '2026-12-14 13:59:59'),
(18, 'cio', '08111111111', NULL, '$2y$10$UxT47o.NkoAruzVYoYPPQ.d8ZZkhvTF38E0gKq0nZaE7jO68i5hbi', 'mitra', 'active', '2026-12-14 15:14:28', '2026-12-14 15:14:28'),
(19, 'coba', '0812355555', NULL, '$2y$10$fSy4jMgwMLOtADBWSCl5B.1.r1Aqyy3SVyZinW82k5L3P0coRhJzC', 'customer', 'active', '2026-12-14 18:33:29', '2026-12-14 18:33:29');

--
-- Indexes for dumped tables
--

--
-- Indeks untuk tabel `customer_addresses`
--
ALTER TABLE `customer_addresses`
  ADD PRIMARY KEY (`id`),
  ADD KEY `customer_addresses_customer_id_foreign` (`customer_id`);

--
-- Indeks untuk tabel `failed_jobs`
--
ALTER TABLE `failed_jobs`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `failed_jobs_uuid_unique` (`uuid`);

--
-- Indeks untuk tabel `migrations`
--
ALTER TABLE `migrations`
  ADD PRIMARY KEY (`id`);

--
-- Indeks untuk tabel `mitra_availabilities`
--
ALTER TABLE `mitra_availabilities`
  ADD PRIMARY KEY (`id`),
  ADD KEY `mitra_availabilities_mitra_id_foreign` (`mitra_id`);

--
-- Indeks untuk tabel `mitra_notifications`
--
ALTER TABLE `mitra_notifications`
  ADD PRIMARY KEY (`id`),
  ADD KEY `mitra_notifications_mitra_id_read_at_id_index` (`mitra_id`,`read_at`,`id`),
  ADD KEY `mitra_notifications_order_id_type_index` (`order_id`,`type`);

--
-- Indeks untuk tabel `mitra_profiles`
--
ALTER TABLE `mitra_profiles`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `mitra_profiles_user_id_unique` (`user_id`);

--
-- Indeks untuk tabel `mitra_reports`
--
ALTER TABLE `mitra_reports`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `mitra_reports_order_id_unique` (`order_id`),
  ADD KEY `mitra_reports_reported_by_user_id_foreign` (`reported_by_user_id`),
  ADD KEY `mitra_reports_resolved_by_foreign` (`resolved_by`),
  ADD KEY `mitra_reports_status_id_index` (`status`,`id`),
  ADD KEY `mitra_reports_mitra_id_status_index` (`mitra_id`,`status`);

--
-- Indeks untuk tabel `mitra_services`
--
ALTER TABLE `mitra_services`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `mitra_services_mitra_id_service_id_unique` (`mitra_id`,`service_id`),
  ADD KEY `mitra_services_service_id_foreign` (`service_id`);

--
-- Indeks untuk tabel `orders`
--
ALTER TABLE `orders`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `orders_order_code_unique` (`order_code`),
  ADD KEY `orders_customer_id_foreign` (`customer_id`),
  ADD KEY `orders_customer_address_id_foreign` (`customer_address_id`),
  ADD KEY `orders_mitra_id_foreign` (`mitra_id`),
  ADD KEY `orders_service_id_foreign` (`service_id`),
  ADD KEY `orders_property_size_id_foreign` (`property_size_id`),
  ADD KEY `orders_customer_phone_index` (`customer_phone`),
  ADD KEY `orders_order_status_index` (`order_status`),
  ADD KEY `orders_scheduled_at_index` (`scheduled_at`);

--
-- Indeks untuk tabel `order_addons`
--
ALTER TABLE `order_addons`
  ADD PRIMARY KEY (`id`),
  ADD KEY `order_addons_order_id_foreign` (`order_id`),
  ADD KEY `order_addons_service_addon_id_foreign` (`service_addon_id`);

--
-- Indeks untuk tabel `order_messages`
--
ALTER TABLE `order_messages`
  ADD PRIMARY KEY (`id`),
  ADD KEY `order_messages_sender_user_id_foreign` (`sender_user_id`),
  ADD KEY `order_messages_order_id_id_index` (`order_id`,`id`);

--
-- Indeks untuk tabel `order_mitra_attempts`
--
ALTER TABLE `order_mitra_attempts`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `order_mitra_attempts_order_id_mitra_id_unique` (`order_id`,`mitra_id`),
  ADD UNIQUE KEY `order_mitra_attempts_order_id_attempt_number_unique` (`order_id`,`attempt_number`),
  ADD KEY `order_mitra_attempts_mitra_id_foreign` (`mitra_id`);

--
-- Indeks untuk tabel `order_services`
--
ALTER TABLE `order_services`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `order_services_order_id_service_id_unique` (`order_id`,`service_id`),
  ADD KEY `order_services_service_id_foreign` (`service_id`);

--
-- Indeks untuk tabel `order_status_histories`
--
ALTER TABLE `order_status_histories`
  ADD PRIMARY KEY (`id`),
  ADD KEY `order_status_histories_order_id_foreign` (`order_id`),
  ADD KEY `order_status_histories_changed_by_user_id_foreign` (`changed_by_user_id`);

--
-- Indeks untuk tabel `payments`
--
ALTER TABLE `payments`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `payments_gateway_order_id_unique` (`gateway_order_id`),
  ADD KEY `payments_order_id_foreign` (`order_id`),
  ADD KEY `payments_payment_status_index` (`payment_status`);

--
-- Indeks untuk tabel `personal_access_tokens`
--
ALTER TABLE `personal_access_tokens`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `personal_access_tokens_token_unique` (`token`),
  ADD KEY `personal_access_tokens_tokenable_type_tokenable_id_index` (`tokenable_type`,`tokenable_id`);

--
-- Indeks untuk tabel `property_sizes`
--
ALTER TABLE `property_sizes`
  ADD PRIMARY KEY (`id`),
  ADD KEY `property_sizes_property_type_id_foreign` (`property_type_id`);

--
-- Indeks untuk tabel `property_types`
--
ALTER TABLE `property_types`
  ADD PRIMARY KEY (`id`);

--
-- Indeks untuk tabel `ratings`
--
ALTER TABLE `ratings`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `ratings_order_id_unique` (`order_id`),
  ADD KEY `ratings_customer_id_foreign` (`customer_id`),
  ADD KEY `ratings_mitra_id_index` (`mitra_id`);

--
-- Indeks untuk tabel `services`
--
ALTER TABLE `services`
  ADD PRIMARY KEY (`id`),
  ADD KEY `services_category_id_foreign` (`category_id`);

--
-- Indeks untuk tabel `service_addons`
--
ALTER TABLE `service_addons`
  ADD PRIMARY KEY (`id`),
  ADD KEY `service_addons_service_id_foreign` (`service_id`);

--
-- Indeks untuk tabel `service_categories`
--
ALTER TABLE `service_categories`
  ADD PRIMARY KEY (`id`);

--
-- Indeks untuk tabel `service_prices`
--
ALTER TABLE `service_prices`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `service_prices_service_id_property_size_id_unique` (`service_id`,`property_size_id`),
  ADD KEY `service_prices_property_size_id_foreign` (`property_size_id`);

--
-- Indeks untuk tabel `users`
--
ALTER TABLE `users`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `users_phone_unique` (`phone`),
  ADD UNIQUE KEY `users_email_unique` (`email`),
  ADD KEY `users_role_index` (`role`);

--
-- AUTO_INCREMENT untuk tabel yang dibuang
--

--
-- AUTO_INCREMENT untuk tabel `customer_addresses`
--
ALTER TABLE `customer_addresses`
  MODIFY `id` bigint UNSIGNED NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=10;

--
-- AUTO_INCREMENT untuk tabel `failed_jobs`
--
ALTER TABLE `failed_jobs`
  MODIFY `id` bigint UNSIGNED NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT untuk tabel `migrations`
--
ALTER TABLE `migrations`
  MODIFY `id` int UNSIGNED NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=30;

--
-- AUTO_INCREMENT untuk tabel `mitra_availabilities`
--
ALTER TABLE `mitra_availabilities`
  MODIFY `id` bigint UNSIGNED NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=64;

--
-- AUTO_INCREMENT untuk tabel `mitra_notifications`
--
ALTER TABLE `mitra_notifications`
  MODIFY `id` bigint UNSIGNED NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=10;

--
-- AUTO_INCREMENT untuk tabel `mitra_profiles`
--
ALTER TABLE `mitra_profiles`
  MODIFY `id` bigint UNSIGNED NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=10;

--
-- AUTO_INCREMENT untuk tabel `mitra_reports`
--
ALTER TABLE `mitra_reports`
  MODIFY `id` bigint UNSIGNED NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT untuk tabel `mitra_services`
--
ALTER TABLE `mitra_services`
  MODIFY `id` bigint UNSIGNED NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=45;

--
-- AUTO_INCREMENT untuk tabel `orders`
--
ALTER TABLE `orders`
  MODIFY `id` bigint UNSIGNED NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=37;

--
-- AUTO_INCREMENT untuk tabel `order_addons`
--
ALTER TABLE `order_addons`
  MODIFY `id` bigint UNSIGNED NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT untuk tabel `order_messages`
--
ALTER TABLE `order_messages`
  MODIFY `id` bigint UNSIGNED NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=3;

--
-- AUTO_INCREMENT untuk tabel `order_mitra_attempts`
--
ALTER TABLE `order_mitra_attempts`
  MODIFY `id` bigint UNSIGNED NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=34;

--
-- AUTO_INCREMENT untuk tabel `order_services`
--
ALTER TABLE `order_services`
  MODIFY `id` bigint UNSIGNED NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=53;

--
-- AUTO_INCREMENT untuk tabel `order_status_histories`
--
ALTER TABLE `order_status_histories`
  MODIFY `id` bigint UNSIGNED NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=170;

--
-- AUTO_INCREMENT untuk tabel `payments`
--
ALTER TABLE `payments`
  MODIFY `id` bigint UNSIGNED NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=35;

--
-- AUTO_INCREMENT untuk tabel `personal_access_tokens`
--
ALTER TABLE `personal_access_tokens`
  MODIFY `id` bigint UNSIGNED NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=25;

--
-- AUTO_INCREMENT untuk tabel `property_sizes`
--
ALTER TABLE `property_sizes`
  MODIFY `id` bigint UNSIGNED NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=7;

--
-- AUTO_INCREMENT untuk tabel `property_types`
--
ALTER TABLE `property_types`
  MODIFY `id` bigint UNSIGNED NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=4;

--
-- AUTO_INCREMENT untuk tabel `ratings`
--
ALTER TABLE `ratings`
  MODIFY `id` bigint UNSIGNED NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=8;

--
-- AUTO_INCREMENT untuk tabel `services`
--
ALTER TABLE `services`
  MODIFY `id` bigint UNSIGNED NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=12;

--
-- AUTO_INCREMENT untuk tabel `service_addons`
--
ALTER TABLE `service_addons`
  MODIFY `id` bigint UNSIGNED NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=6;

--
-- AUTO_INCREMENT untuk tabel `service_categories`
--
ALTER TABLE `service_categories`
  MODIFY `id` bigint UNSIGNED NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=5;

--
-- AUTO_INCREMENT untuk tabel `service_prices`
--
ALTER TABLE `service_prices`
  MODIFY `id` bigint UNSIGNED NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=52;

--
-- AUTO_INCREMENT untuk tabel `users`
--
ALTER TABLE `users`
  MODIFY `id` bigint UNSIGNED NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=20;

--
-- Ketidakleluasaan untuk tabel pelimpahan (Dumped Tables)
--

--
-- Ketidakleluasaan untuk tabel `customer_addresses`
--
ALTER TABLE `customer_addresses`
  ADD CONSTRAINT `customer_addresses_customer_id_foreign` FOREIGN KEY (`customer_id`) REFERENCES `users` (`id`);

--
-- Ketidakleluasaan untuk tabel `mitra_availabilities`
--
ALTER TABLE `mitra_availabilities`
  ADD CONSTRAINT `mitra_availabilities_mitra_id_foreign` FOREIGN KEY (`mitra_id`) REFERENCES `mitra_profiles` (`id`) ON DELETE CASCADE;

--
-- Ketidakleluasaan untuk tabel `mitra_notifications`
--
ALTER TABLE `mitra_notifications`
  ADD CONSTRAINT `mitra_notifications_mitra_id_foreign` FOREIGN KEY (`mitra_id`) REFERENCES `mitra_profiles` (`id`) ON DELETE CASCADE,
  ADD CONSTRAINT `mitra_notifications_order_id_foreign` FOREIGN KEY (`order_id`) REFERENCES `orders` (`id`) ON DELETE SET NULL;

--
-- Ketidakleluasaan untuk tabel `mitra_profiles`
--
ALTER TABLE `mitra_profiles`
  ADD CONSTRAINT `mitra_profiles_user_id_foreign` FOREIGN KEY (`user_id`) REFERENCES `users` (`id`);

--
-- Ketidakleluasaan untuk tabel `mitra_reports`
--
ALTER TABLE `mitra_reports`
  ADD CONSTRAINT `mitra_reports_mitra_id_foreign` FOREIGN KEY (`mitra_id`) REFERENCES `mitra_profiles` (`id`) ON DELETE CASCADE,
  ADD CONSTRAINT `mitra_reports_order_id_foreign` FOREIGN KEY (`order_id`) REFERENCES `orders` (`id`) ON DELETE CASCADE,
  ADD CONSTRAINT `mitra_reports_reported_by_user_id_foreign` FOREIGN KEY (`reported_by_user_id`) REFERENCES `users` (`id`) ON DELETE SET NULL,
  ADD CONSTRAINT `mitra_reports_resolved_by_foreign` FOREIGN KEY (`resolved_by`) REFERENCES `users` (`id`) ON DELETE SET NULL;

--
-- Ketidakleluasaan untuk tabel `mitra_services`
--
ALTER TABLE `mitra_services`
  ADD CONSTRAINT `mitra_services_mitra_id_foreign` FOREIGN KEY (`mitra_id`) REFERENCES `mitra_profiles` (`id`),
  ADD CONSTRAINT `mitra_services_service_id_foreign` FOREIGN KEY (`service_id`) REFERENCES `services` (`id`);

--
-- Ketidakleluasaan untuk tabel `orders`
--
ALTER TABLE `orders`
  ADD CONSTRAINT `orders_customer_address_id_foreign` FOREIGN KEY (`customer_address_id`) REFERENCES `customer_addresses` (`id`),
  ADD CONSTRAINT `orders_customer_id_foreign` FOREIGN KEY (`customer_id`) REFERENCES `users` (`id`),
  ADD CONSTRAINT `orders_mitra_id_foreign` FOREIGN KEY (`mitra_id`) REFERENCES `mitra_profiles` (`id`),
  ADD CONSTRAINT `orders_property_size_id_foreign` FOREIGN KEY (`property_size_id`) REFERENCES `property_sizes` (`id`),
  ADD CONSTRAINT `orders_service_id_foreign` FOREIGN KEY (`service_id`) REFERENCES `services` (`id`);

--
-- Ketidakleluasaan untuk tabel `order_addons`
--
ALTER TABLE `order_addons`
  ADD CONSTRAINT `order_addons_order_id_foreign` FOREIGN KEY (`order_id`) REFERENCES `orders` (`id`),
  ADD CONSTRAINT `order_addons_service_addon_id_foreign` FOREIGN KEY (`service_addon_id`) REFERENCES `service_addons` (`id`);

--
-- Ketidakleluasaan untuk tabel `order_messages`
--
ALTER TABLE `order_messages`
  ADD CONSTRAINT `order_messages_order_id_foreign` FOREIGN KEY (`order_id`) REFERENCES `orders` (`id`),
  ADD CONSTRAINT `order_messages_sender_user_id_foreign` FOREIGN KEY (`sender_user_id`) REFERENCES `users` (`id`);

--
-- Ketidakleluasaan untuk tabel `order_mitra_attempts`
--
ALTER TABLE `order_mitra_attempts`
  ADD CONSTRAINT `order_mitra_attempts_mitra_id_foreign` FOREIGN KEY (`mitra_id`) REFERENCES `mitra_profiles` (`id`),
  ADD CONSTRAINT `order_mitra_attempts_order_id_foreign` FOREIGN KEY (`order_id`) REFERENCES `orders` (`id`);

--
-- Ketidakleluasaan untuk tabel `order_services`
--
ALTER TABLE `order_services`
  ADD CONSTRAINT `order_services_order_id_foreign` FOREIGN KEY (`order_id`) REFERENCES `orders` (`id`) ON DELETE RESTRICT,
  ADD CONSTRAINT `order_services_service_id_foreign` FOREIGN KEY (`service_id`) REFERENCES `services` (`id`) ON DELETE RESTRICT;

--
-- Ketidakleluasaan untuk tabel `order_status_histories`
--
ALTER TABLE `order_status_histories`
  ADD CONSTRAINT `order_status_histories_changed_by_user_id_foreign` FOREIGN KEY (`changed_by_user_id`) REFERENCES `users` (`id`),
  ADD CONSTRAINT `order_status_histories_order_id_foreign` FOREIGN KEY (`order_id`) REFERENCES `orders` (`id`);

--
-- Ketidakleluasaan untuk tabel `payments`
--
ALTER TABLE `payments`
  ADD CONSTRAINT `payments_order_id_foreign` FOREIGN KEY (`order_id`) REFERENCES `orders` (`id`);

--
-- Ketidakleluasaan untuk tabel `property_sizes`
--
ALTER TABLE `property_sizes`
  ADD CONSTRAINT `property_sizes_property_type_id_foreign` FOREIGN KEY (`property_type_id`) REFERENCES `property_types` (`id`);

--
-- Ketidakleluasaan untuk tabel `ratings`
--
ALTER TABLE `ratings`
  ADD CONSTRAINT `ratings_customer_id_foreign` FOREIGN KEY (`customer_id`) REFERENCES `users` (`id`) ON DELETE SET NULL,
  ADD CONSTRAINT `ratings_mitra_id_foreign` FOREIGN KEY (`mitra_id`) REFERENCES `mitra_profiles` (`id`) ON DELETE RESTRICT,
  ADD CONSTRAINT `ratings_order_id_foreign` FOREIGN KEY (`order_id`) REFERENCES `orders` (`id`) ON DELETE RESTRICT;

--
-- Ketidakleluasaan untuk tabel `services`
--
ALTER TABLE `services`
  ADD CONSTRAINT `services_category_id_foreign` FOREIGN KEY (`category_id`) REFERENCES `service_categories` (`id`);

--
-- Ketidakleluasaan untuk tabel `service_addons`
--
ALTER TABLE `service_addons`
  ADD CONSTRAINT `service_addons_service_id_foreign` FOREIGN KEY (`service_id`) REFERENCES `services` (`id`);

--
-- Ketidakleluasaan untuk tabel `service_prices`
--
ALTER TABLE `service_prices`
  ADD CONSTRAINT `service_prices_property_size_id_foreign` FOREIGN KEY (`property_size_id`) REFERENCES `property_sizes` (`id`),
  ADD CONSTRAINT `service_prices_service_id_foreign` FOREIGN KEY (`service_id`) REFERENCES `services` (`id`);
COMMIT;

/*!40101 SET CHARACTER_SET_CLIENT=@OLD_CHARACTER_SET_CLIENT */;
/*!40101 SET CHARACTER_SET_RESULTS=@OLD_CHARACTER_SET_RESULTS */;
/*!40101 SET COLLATION_CONNECTION=@OLD_COLLATION_CONNECTION */;
