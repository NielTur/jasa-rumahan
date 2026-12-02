<?php

namespace App\Services;

use App\Exceptions\ApiException;
use App\Models\MitraProfile;
use App\Models\Order;
use App\Models\OrderMitraAttempt;
use App\Support\OrderStatus;
use Illuminate\Support\Collection;
use Illuminate\Support\Facades\Cache;
use Illuminate\Support\Facades\DB;

// Sisi mitra untuk penawaran: lihat, terima (B-5), tolak.
// Urutan kunci SELALU: order dulu, baru mitra_profile (supaya tidak deadlock).
class MitraOfferService
{
    public function __construct(
        private SchedulingService $scheduling,
        private OrderStatusService $status,
        private MatchingService $matching,
    ) {
    }

    // Tawaran yang masih berlaku untuk mitra ini.
    public function activeOffers(MitraProfile $mitra): Collection
    {
        // Catat heartbeat online agar matching memprioritaskan mitra yang sedang aktif di aplikasi.
        Cache::put("mitra:online:{$mitra->id}", true, now()->addMinutes(60));

        $deadline = $this->deadline();

        // Lazy expiry (B-15): tutup tawaran kedaluwarsa (termasuk pada mitra lain yang offline)
        // dan majukan pencarian agar mitra yang sedang aktif langsung menerima giliran tanpa scheduler.
        $this->matching->processAllExpired();

        // CR-35: Jika ada order lunas yang sedang tertahan di akun demo offline (0 token login & tidak online)
        // sementara mitra yang login sekarang memenuhi syarat, percepat rotasi ke mitra aktif ini.
        $this->handoffFromOfflineDemo($mitra);

        return OrderMitraAttempt::with(['order.service', 'order.orderServices', 'order.propertySize', 'order.addons'])
            ->where('mitra_id', $mitra->id)
            ->where('status', 'offered')
            ->where('offered_at', '>', $deadline)
            // D-25: hanya order yang sudah dibayar (payment paid) yang boleh tampil di mitra
            ->whereHas('order', fn($q) => $q
                ->where('order_status', OrderStatus::SEARCHING_MITRA)
                ->whereHas('payments', fn($p) => $p->where('payment_status', 'paid')))
            ->orderBy('offered_at')
            ->get();
    }

    private function handoffFromOfflineDemo(MitraProfile $mitra): void
    {
        if (!$mitra->is_available || $mitra->verification_status !== 'approved') {
            return;
        }

        // Hanya aktif bagi mitra yang benar-benar punya sesi token Sanctum (tidak mengganggu unit test actingAs tanpa token).
        $callerHasToken = DB::table('personal_access_tokens')
            ->where('tokenable_id', $mitra->user_id)
            ->where('tokenable_type', \App\Models\User::class)
            ->exists();
        if (!$callerHasToken) {
            return;
        }

        $stuckAttempts = OrderMitraAttempt::with(['order.orderServices', 'mitra'])
            ->where('status', 'offered')
            ->where('mitra_id', '!=', $mitra->id)
            ->whereHas('order', fn($q) => $q
                ->where('order_status', OrderStatus::SEARCHING_MITRA)
                ->whereHas('payments', fn($p) => $p->where('payment_status', 'paid')))
            ->get();

        foreach ($stuckAttempts as $attempt) {
            $holder = $attempt->mitra;
            $order = $attempt->order;
            if (!$holder || !$order) {
                continue;
            }

            // Jangan pindahkan jika pemegang tawaran saat ini online atau punya token login aktif.
            if (Cache::has("mitra:online:{$holder->id}")) {
                continue;
            }
            $holderHasToken = DB::table('personal_access_tokens')
                ->where('tokenable_id', $holder->user_id)
                ->where('tokenable_type', \App\Models\User::class)
                ->exists();
            if ($holderHasToken) {
                continue;
            }

            // Pastikan masih ada kuota percobaan agar handoff tidak memicu pembatalan karena batas percobaan habis.
            $attemptCount = OrderMitraAttempt::where('order_id', $order->id)->count();
            if ($attemptCount >= (int) config('marketplace.max_mitra_attempts')) {
                continue;
            }

            // Pastikan mitra pemanggil belum pernah ditawari/menolak order ini dan memang eligible.
            $alreadyTried = OrderMitraAttempt::where('order_id', $order->id)
                ->where('mitra_id', $mitra->id)
                ->exists();
            if ($alreadyTried) {
                continue;
            }

            $duration = (int) ($order->duration_minutes ?? 120);
            [$start, $end] = $this->scheduling->findSlot($order->scheduled_at, $duration)
                ?? [$order->scheduled_at->copy(), $order->scheduled_at->copy()->addMinutes($duration)];

            if (!$this->scheduling->eligibleMitraIds($order->serviceIds(), $start, $end, $duration)->contains($mitra->id)) {
                continue;
            }

            $expired = DB::transaction(function () use ($attempt) {
                $locked = OrderMitraAttempt::whereKey($attempt->id)->lockForUpdate()->first();
                if (!$locked || $locked->status !== 'offered') {
                    return false;
                }
                $locked->update([
                    'status' => 'expired',
                    'responded_at' => now(),
                ]);

                return true;
            });

            if ($expired) {
                $this->matching->advance(Order::findOrFail($order->id));
            }
        }
    }

    /**
     * B-5: terima tawaran. Semua pengecekan diulang SETELAH order dan mitra dikunci,
     * jadi request yang datang belakangan melihat hasil request yang menang (lalu dapat 409).
     */
    public function accept(MitraProfile $mitra, int $attemptId): Order
    {
        $preview = $this->ownAttempt($mitra, $attemptId); // 404 kalau bukan milik mitra ini

        return DB::transaction(function () use ($mitra, $preview) {
            // Kunci: order -> mitra_profile -> attempt
            $order = Order::whereKey($preview->order_id)->lockForUpdate()->firstOrFail();
            $profile = MitraProfile::with('user')->whereKey($mitra->id)->lockForUpdate()->firstOrFail();
            $attempt = OrderMitraAttempt::whereKey($preview->id)->lockForUpdate()->firstOrFail();

            // Mitra belum disetujui atau akun tidak aktif tidak boleh menerima order
            if ($profile->verification_status !== 'approved' || $profile->user->account_status !== 'active') {
                throw new ApiException('Akun mitra Anda belum aktif untuk menerima pesanan.', 403);
            }

            // Cek ulang kondisi order (B-5)
            if ($order->order_status !== OrderStatus::SEARCHING_MITRA) {
                throw new ApiException('Pesanan ini sudah tidak mencari mitra.', 409);
            }
            if ($order->mitra_id !== null) {
                throw new ApiException('Pesanan sudah diambil mitra lain.', 409);
            }
            // D-25: cek ulang pembayaran di dalam kunci. Order yang belum dibayar tidak boleh diambil.
            if (!$order->payments()->where('payment_status', 'paid')->exists()) {
                throw new ApiException('Pesanan belum dibayar customer.', 409);
            }

            // Cek ulang tawaran: masih offered dan belum kedaluwarsa
            if ($attempt->status !== 'offered') {
                throw new ApiException('Tawaran ini sudah tidak berlaku.', 409);
            }
            if ($attempt->offered_at->lte($this->deadline())) {
                throw new ApiException('Tawaran sudah kedaluwarsa.', 409);
            }

            // Cek ulang jadwal: tidak bentrok dengan order lain milik mitra ini.
            // Karena mitra_profile dikunci, dua order berjam sama yang di-accept bersamaan
            // diproses satu per satu, jadi yang kedua melihat yang pertama dan ditolak.
            $orderDuration = (int) ($order->duration_minutes ?? 120);
            [$start, $end] = $this->scheduling->findSlot($order->scheduled_at, $orderDuration)
                ?? [$order->scheduled_at->copy(), $order->scheduled_at->copy()->addMinutes($orderDuration)];

            if (!$this->scheduling->eligibleMitraIds($order->serviceIds(), $start, $end, $orderDuration)->contains($profile->id)) {
                throw new ApiException('Jadwal Anda bentrok atau Anda tidak lagi memenuhi syarat untuk pesanan ini.', 409);
            }

            // Semua lolos: tetapkan mitra (mitra_id = mitra_profiles.id, B-11)
            $attempt->status = 'accepted';
            $attempt->responded_at = now();
            $attempt->save();

            $order->mitra_id = $profile->id;
            $order->save();

            // Status hanya berubah lewat OrderStatusService (B-4).
            // D-25: pembayaran sudah lunas sebelum matching, jadi accept langsung confirmed.
            return $this->status->transition(
                $order,
                OrderStatus::CONFIRMED,
                $profile->user,
                'Mitra menerima pesanan.',
                'mitra'
            );
        });
    }

    // Tolak tawaran, lalu pencarian dimajukan ke mitra berikutnya (atau order dibatalkan).
    public function reject(MitraProfile $mitra, int $attemptId): void
    {
        $preview = $this->ownAttempt($mitra, $attemptId);

        DB::transaction(function () use ($preview) {
            $order = Order::whereKey($preview->order_id)->lockForUpdate()->firstOrFail();
            $attempt = OrderMitraAttempt::whereKey($preview->id)->lockForUpdate()->firstOrFail();

            if ($order->order_status !== OrderStatus::SEARCHING_MITRA || $attempt->status !== 'offered') {
                throw new ApiException('Tawaran ini sudah tidak berlaku.', 409);
            }

            $attempt->status = 'rejected';
            $attempt->responded_at = now();
            $attempt->save();
        });

        // Di luar transaksi: advance() mengunci order sendiri
        $this->matching->advance(Order::findOrFail($preview->order_id));
    }

    // Tawaran milik mitra ini. Punya mitra lain atau tidak ada = 404 (tidak bocorkan eksistensi).
    private function ownAttempt(MitraProfile $mitra, int $attemptId): OrderMitraAttempt
    {
        $attempt = OrderMitraAttempt::whereKey($attemptId)->where('mitra_id', $mitra->id)->first();

        if (!$attempt) {
            throw new ApiException('Tawaran tidak ditemukan.', 404);
        }

        return $attempt;
    }

    // Sama dengan MatchingService::deadline() (B-6: dari config, bukan angka literal)
    private function deadline()
    {
        return now()->subSeconds((int) config('marketplace.mitra_response_seconds'));
    }
}