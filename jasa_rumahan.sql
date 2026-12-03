-- phpMyAdmin SQL Dump
-- version 5.2.0
-- https://www.phpmyadmin.net/
--
-- Host: localhost
-- Waktu pembuatan: 03 Des 2026 pada 02.04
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
(4, 9, 'Rumah', 'Bambang', '081234567890', 'Jalan Kaliabang Tengah', 'Bekasi', 'Jawa barat', NULL, 1, '2026-12-02 04:24:39', '2026-12-02 04:24:39');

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
(27, '2026_12_02_200001_standardize_apartment_property_sizes', 3);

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
(35, 5, 6, '08:00:00', '20:00:00', 1);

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
  `created_at` timestamp NULL DEFAULT NULL,
  `updated_at` timestamp NULL DEFAULT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

--
-- Dumping data untuk tabel `mitra_profiles`
--

INSERT INTO `mitra_profiles` (`id`, `user_id`, `bio`, `service_area`, `profile_photo_path`, `verification_status`, `is_available`, `created_at`, `updated_at`) VALUES
(1, 4, NULL, 'Bekasi dan sekitarnya', 'mitra-photos/demo-andi-pratama.png', 'approved', 1, '2026-11-29 12:08:11', '2026-11-29 12:08:11'),
(2, 5, NULL, 'Bekasi dan Jakarta Timur', 'mitra-photos/demo-dewi-lestari.png', 'approved', 1, '2026-11-29 12:08:12', '2026-11-29 12:08:12'),
(3, 6, NULL, 'Bekasi, Bogor, Depok', 'mitra-photos/demo-rudi-hartono.png', 'approved', 1, '2026-11-29 12:08:12', '2026-11-29 12:08:12'),
(4, 8, NULL, 'Bekasi', 'mitra-photos/YsKvzRqVFPEIMEZYJDojf6FRR0pq9y3cBF5ozkq3.jpg', 'approved', 1, '2026-12-01 11:00:51', '2026-12-01 11:00:51'),
(5, 10, NULL, 'Bekasi', 'mitra-photos/2Za5qKs35FxSxLGKIZu8OllAEg6FiMT115CZaYSj.png', 'approved', 1, '2026-12-02 04:26:19', '2026-12-02 04:26:19');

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
(23, 5, 6, 'active', '2026-12-02 04:26:45');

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
(9, 'JR-HJPWJZW8', 9, 4, NULL, 1, 4, '2026-12-03 11:00:00', 150, 'Bambang', '081234567890', 'Jalan Kaliabang Tengah, Bekasi, Jawa barat', NULL, '160000.00', '0.00', '160000.00', 'cancelled', NULL, '2026-12-03 09:01:41', 'Tidak ada mitra yang menerima pesanan.', 'system', NULL, NULL, NULL, '2026-12-03 02:01:00', '2026-12-03 02:01:41');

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
(6, 9, 5, 1, 'rejected', '2026-12-03 09:01:05', '2026-12-03 09:01:41');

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
(15, 9, 7, 'Pembersihan Dapur & Kulkas', '80000.00', 120);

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
(37, 9, NULL, 'searching_mitra', 'cancelled', 'Tidak ada mitra yang menerima pesanan.', '2026-12-03 02:01:42');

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
(11, 8, 'simulator', 'JR-943E3DKW-DEV1', NULL, NULL, '{\"simulated\": true}', '100000.00', 'simulator', 'refund_pending', '2026-12-03 08:59:15', NULL, '100000.00', NULL, '2026-12-03 01:59:15', '2026-12-03 01:59:32'),
(12, 9, 'simulator', 'JR-HJPWJZW8-DEV1', NULL, NULL, '{\"simulated\": true}', '160000.00', 'simulator', 'refund_pending', '2026-12-03 09:01:05', NULL, '160000.00', NULL, '2026-12-03 02:01:05', '2026-12-03 02:01:42');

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
(4, 'App\\Models\\User', 10, 'mobile', 'd005abad75db9bf15c4b5d43aa0dfac14a655b9ea065ce4a41c55b0a535577b2', '[\"*\"]', '2026-12-03 02:03:41', NULL, '2026-12-02 04:26:20', '2026-12-03 02:03:41');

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
(2, 'Apartemen', 1);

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
(1, 7, 5, 9, 5, 'mantap', '2026-12-03 01:21:37', '2026-12-03 01:21:37');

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
(10, 3, 'Tebang Rapi & Angkut Ranting', 'Pemotongan cabang pohon berlebih beserta perapian dan pengikatan ranting.', 120, 1, '2026-11-29 12:08:10', '2026-11-29 12:08:10');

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
(3, 'Pemangkasan Pohon', 'Pemangkasan dahan, perapian pohon hias, dan angkut ranting.', 'service-categories/service_tree_trimming.jpg', 1);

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
(45, 7, 6, '155000.00', 1, '2026-12-02 12:22:06', '2026-12-02 12:22:06');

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
(10, 'Budii susanto', '081234567891', NULL, '$2y$10$0C4Tc4NHBw5/Y07KIieOq.RzK.s0akfxW8viJpGV3cY1KFPECzreS', 'mitra', 'active', '2026-12-02 04:26:19', '2026-12-02 04:26:19');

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
-- Indeks untuk tabel `mitra_profiles`
--
ALTER TABLE `mitra_profiles`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `mitra_profiles_user_id_unique` (`user_id`);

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
  MODIFY `id` bigint UNSIGNED NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=5;

--
-- AUTO_INCREMENT untuk tabel `failed_jobs`
--
ALTER TABLE `failed_jobs`
  MODIFY `id` bigint UNSIGNED NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT untuk tabel `migrations`
--
ALTER TABLE `migrations`
  MODIFY `id` int UNSIGNED NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=28;

--
-- AUTO_INCREMENT untuk tabel `mitra_availabilities`
--
ALTER TABLE `mitra_availabilities`
  MODIFY `id` bigint UNSIGNED NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=36;

--
-- AUTO_INCREMENT untuk tabel `mitra_profiles`
--
ALTER TABLE `mitra_profiles`
  MODIFY `id` bigint UNSIGNED NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=6;

--
-- AUTO_INCREMENT untuk tabel `mitra_services`
--
ALTER TABLE `mitra_services`
  MODIFY `id` bigint UNSIGNED NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=24;

--
-- AUTO_INCREMENT untuk tabel `orders`
--
ALTER TABLE `orders`
  MODIFY `id` bigint UNSIGNED NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=10;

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
  MODIFY `id` bigint UNSIGNED NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=7;

--
-- AUTO_INCREMENT untuk tabel `order_services`
--
ALTER TABLE `order_services`
  MODIFY `id` bigint UNSIGNED NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=16;

--
-- AUTO_INCREMENT untuk tabel `order_status_histories`
--
ALTER TABLE `order_status_histories`
  MODIFY `id` bigint UNSIGNED NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=38;

--
-- AUTO_INCREMENT untuk tabel `payments`
--
ALTER TABLE `payments`
  MODIFY `id` bigint UNSIGNED NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=13;

--
-- AUTO_INCREMENT untuk tabel `personal_access_tokens`
--
ALTER TABLE `personal_access_tokens`
  MODIFY `id` bigint UNSIGNED NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=5;

--
-- AUTO_INCREMENT untuk tabel `property_sizes`
--
ALTER TABLE `property_sizes`
  MODIFY `id` bigint UNSIGNED NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=7;

--
-- AUTO_INCREMENT untuk tabel `property_types`
--
ALTER TABLE `property_types`
  MODIFY `id` bigint UNSIGNED NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=3;

--
-- AUTO_INCREMENT untuk tabel `ratings`
--
ALTER TABLE `ratings`
  MODIFY `id` bigint UNSIGNED NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=2;

--
-- AUTO_INCREMENT untuk tabel `services`
--
ALTER TABLE `services`
  MODIFY `id` bigint UNSIGNED NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=11;

--
-- AUTO_INCREMENT untuk tabel `service_addons`
--
ALTER TABLE `service_addons`
  MODIFY `id` bigint UNSIGNED NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=6;

--
-- AUTO_INCREMENT untuk tabel `service_categories`
--
ALTER TABLE `service_categories`
  MODIFY `id` bigint UNSIGNED NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=4;

--
-- AUTO_INCREMENT untuk tabel `service_prices`
--
ALTER TABLE `service_prices`
  MODIFY `id` bigint UNSIGNED NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=46;

--
-- AUTO_INCREMENT untuk tabel `users`
--
ALTER TABLE `users`
  MODIFY `id` bigint UNSIGNED NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=11;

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
-- Ketidakleluasaan untuk tabel `mitra_profiles`
--
ALTER TABLE `mitra_profiles`
  ADD CONSTRAINT `mitra_profiles_user_id_foreign` FOREIGN KEY (`user_id`) REFERENCES `users` (`id`);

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
