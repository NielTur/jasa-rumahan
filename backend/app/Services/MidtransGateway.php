<?php

namespace App\Services;

use Midtrans\Config;
use Midtrans\Snap;
use Midtrans\Transaction;

class MidtransGateway
{
    private function configure(int $connectTimeout = 10, int $timeout = 20): void
    {
        Config::$serverKey = (string) config('marketplace.midtrans.server_key');
        Config::$isProduction = (bool) config('marketplace.midtrans.is_production');
        Config::$isSanitized = true;
        Config::$is3ds = true;
        // Hardening CR-31 + CR-36:
        // - Paksa IPv4 (CURL_IPRESOLVE_V4) agar libcurl Windows tidak terkena jeda DNS AAAA/IPv6 (3-6 detik saat beban CPU tinggi seperti OBS).
        // - CURLOPT_NOSIGNAL wajib aktif pada Apache mpm_winnt multi-thread (PHP ZTS).
        // - Cache DNS 5 menit + TCP keepalive mempercepat transaksi/polling beruntun.
        // - Tetap membatasi timeout agar mode offline tetap fail-fast dan tidak menggantung worker.
        // - CURLOPT_HTTPHEADER wajib non-empty karena ApiRequestor SDK v2.6.2 mengecek truthiness-nya sebelum merge.
        Config::$curlOptions = [
            CURLOPT_HTTPHEADER => ['Accept: application/json'],
            CURLOPT_IPRESOLVE => CURL_IPRESOLVE_V4,
            CURLOPT_DNS_CACHE_TIMEOUT => 300,
            CURLOPT_TCP_KEEPALIVE => 1,
            CURLOPT_NOSIGNAL => 1,
            CURLOPT_CONNECTTIMEOUT => $connectTimeout,
            CURLOPT_TIMEOUT => $timeout,
        ];
    }

    public function createSnapTransaction(array $parameters): object
    {
        // Cukup longgar untuk beban CPU/jaringan saat demo + rekaman OBS, tetap < ApiClient Web (25s).
        $this->configure(10, 20);

        return Snap::createTransaction($parameters);
    }

    public function fetchTransactionStatus(string $gatewayOrderId): object
    {
        // Polling status lebih singkat dari Snap namun tidak terlalu mepet (sebelumnya 3s/5s mudah RTO saat OBS).
        $this->configure(6, 12);

        return Transaction::status($gatewayOrderId);
    }
}
