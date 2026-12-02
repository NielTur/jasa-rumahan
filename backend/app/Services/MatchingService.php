<?php

namespace App\Services;

use App\Models\Order;
use App\Models\OrderMitraAttempt;
use App\Support\OrderStatus;
use Illuminate\Support\Facades\Cache;
use Illuminate\Support\Facades\DB;

// Pencarian mitra bertahap (docs desain 9.3): satu mitra per attempt, dicatat di order_mitra_attempts.
// Batas waktu dan batas percobaan dari config/marketplace.php (B-6), bukan angka literal.
// D-25: pencarian HANYA berjalan untuk order yang pembayarannya sudah 'paid'.
class MatchingService
{
    public function __construct(
        private SchedulingService $scheduling,
        private OrderStatusService $status,
    ) {
    }

    // Dipakai endpoint baca (lazy, B-15). Murah kalau order sudah tidak mencari mitra.
    public function refreshIfSearching(Order $order): Order
    {
        if ($order->order_status !== OrderStatus::SEARCHING_MITRA) {
            return $order;
        }

        return $this->advance($order);
    }

    /**
     * Majukan pencarian: tutup offer kedaluwarsa, lalu tawarkan ke mitra berikutnya
     * atau batalkan order. Aman dipanggil berulang (idempotent) dan dari banyak proses
     * sekaligus, karena baris order dikunci.
     */
    public function advance(Order $order): Order
    {
        return DB::transaction(function () use ($order) {
            $locked = Order::whereKey($order->id)->lockForUpdate()->firstOrFail();

            // Order sudah tidak mencari mitra: tutup offer yang masih menggantung
            if ($locked->order_status !== OrderStatus::SEARCHING_MITRA) {
                OrderMitraAttempt::where('order_id', $locked->id)
                    ->where('status', 'offered')
                    ->update(['status' => 'expired', 'responded_at' => now()]);

                return $locked;
            }

            // D-25: order yang belum dibayar tidak boleh ditawarkan ke mitra mana pun
            if (!$locked->payments()->where('payment_status', 'paid')->exists()) {
                return $locked;
            }

            // 1. Offer yang lewat batas waktu jadi expired
            OrderMitraAttempt::where('order_id', $locked->id)
                ->where('status', 'offered')
                ->where('offered_at', '<=', $this->deadline())
                ->update(['status' => 'expired', 'responded_at' => now()]);

            // 2. Masih ada offer aktif: tunggu respons mitra itu
            $hasActive = OrderMitraAttempt::where('order_id', $locked->id)
                ->where('status', 'offered')
                ->exists();
            if ($hasActive) {
                return $locked;
            }

            // 3. Batas percobaan habis: batalkan (D-05)
            $attempts = OrderMitraAttempt::where('order_id', $locked->id)->count();
            if ($attempts >= (int) config('marketplace.max_mitra_attempts')) {
                return $this->cancelNoMitra($locked);
            }

            // 4. Cari mitra berikutnya
            $mitraId = $this->nextCandidate($locked);
            if ($mitraId === null) {
                return $this->cancelNoMitra($locked);
            }

            OrderMitraAttempt::create([
                'order_id' => $locked->id,
                'mitra_id' => $mitraId, // mitra_profiles.id (B-11)
                'attempt_number' => $attempts + 1,
                'status' => 'offered',
                'offered_at' => now(),
                'responded_at' => null,
            ]);

            return $locked;
        });
    }

    // Untuk scheduler: proses semua order yang punya offer kedaluwarsa, ditambah order berstatus
    // searching_mitra (sudah dibayar) yang tidak punya offer aktif sama sekali, misalnya karena
    // proses mati tepat setelah webhook. advance() aman dipanggil berulang. Mengembalikan jumlah order.
    public function processAllExpired(): int
    {
        $expired = OrderMitraAttempt::where('status', 'offered')
            ->where('offered_at', '<=', $this->deadline())
            ->pluck('order_id');

        $tanpaOffer = Order::where('order_status', OrderStatus::SEARCHING_MITRA)
            ->whereHas('payments', fn($q) => $q->where('payment_status', 'paid'))
            ->whereNotIn('id', OrderMitraAttempt::where('status', 'offered')->select('order_id'))
            ->pluck('id');

        $ids = $expired->merge($tanpaOffer)->unique();

        foreach ($ids as $id) {
            $order = Order::find($id);
            if ($order) {
                $this->advance($order);
            }
        }

        return $ids->count();
    }

    private function deadline()
    {
        return now()->subSeconds((int) config('marketplace.mitra_response_seconds'));
    }

    // D-26: pembayaran sudah masuk tapi tidak ada mitra. Order dibatalkan dan uang customer
    // ditandai refund_pending (refund penuh); Admin memprosesnya manual (D-08).
    // Dipanggil di dalam transaksi advance(), jadi urutan kunci tetap order -> payment.
    private function cancelNoMitra(Order $order): Order
    {
        $cancelled = $this->status->transition(
            $order,
            OrderStatus::CANCELLED,
            null,
            'Tidak ada mitra yang menerima pesanan.',
            'system'
        );

        $cancelled->payments()
            ->where('payment_status', 'paid')
            ->get()
            ->each(fn($p) => $p->update([
                'payment_status' => 'refund_pending',
                'refund_amount' => $p->amount,
            ]));

        return $cancelled;
    }

    // D-16 + CR-35: mitra eligible yang belum pernah ditawari.
    // Prioritas 3 tingkat agar mitra yang benar-benar login tidak kalah dari akun demo offline:
    //   Tier 0 = aktif baru-baru ini (heartbeat cache / token <= 15 mnt)
    //   Tier 1 = sedang login (punya token Sanctum aktif meski tab sempat idle di background)
    //   Tier 2 = belum pernah login / sudah logout
    // Dalam tier yang sama: urut beban order hari itu paling sedikit, lalu aktivitas terbaru.
    private function nextCandidate(Order $order): ?int
    {
        $duration = (int) ($order->duration_minutes ?? 120);
        $slot = $this->scheduling->findSlot($order->scheduled_at, $duration);
        [$start, $end] = $slot ?? [$order->scheduled_at->copy(), $order->scheduled_at->copy()->addMinutes($duration)];

        $tried = OrderMitraAttempt::where('order_id', $order->id)->pluck('mitra_id');

        $candidates = $this->scheduling
            ->eligibleMitraIds($order->serviceIds(), $start, $end, $duration)
            ->diff($tried)
            ->values();

        if ($candidates->isEmpty()) {
            return null;
        }

        $load = Order::whereIn('mitra_id', $candidates)
            ->whereDate('scheduled_at', $start->toDateString())
            ->whereIn('order_status', OrderStatus::SCHEDULE_BLOCKING)
            ->selectRaw('mitra_id, COUNT(*) as total')
            ->groupBy('mitra_id')
            ->pluck('total', 'mitra_id');

        // Ambil aktivitas token Sanctum terakhir per mitra (untuk bedakan sedang login vs akun demo tak aktif).
        $tokenStats = DB::table('mitra_profiles')
            ->join('personal_access_tokens', function ($join) {
                $join->on('personal_access_tokens.tokenable_id', '=', 'mitra_profiles.user_id')
                    ->where('personal_access_tokens.tokenable_type', '=', \App\Models\User::class);
            })
            ->whereIn('mitra_profiles.id', $candidates)
            ->selectRaw('mitra_profiles.id as mitra_id, MAX(COALESCE(personal_access_tokens.last_used_at, personal_access_tokens.created_at)) as last_active')
            ->groupBy('mitra_profiles.id')
            ->pluck('last_active', 'mitra_id');

        $recentCutoff = now()->subMinutes(15);

        return $candidates
            ->shuffle()
            ->sortBy(function ($id) use ($load, $tokenStats, $recentCutoff) {
                $lastActiveRaw = $tokenStats->get($id);
                $lastActive = $lastActiveRaw ? \Carbon\Carbon::parse($lastActiveRaw) : null;

                if (Cache::has("mitra:online:{$id}") || ($lastActive !== null && $lastActive->gte($recentCutoff))) {
                    $tier = 0;
                } elseif ($lastActive !== null) {
                    $tier = 1;
                } else {
                    $tier = 2;
                }

                // Negatif timestamp agar yang paling baru aktif didahulukan di dalam tier yang sama.
                $recencySort = $lastActive ? -$lastActive->timestamp : 0;

                return [
                    $tier,
                    (int) $load->get($id, 0),
                    $recencySort,
                ];
            })
            ->values()
            ->first();
    }
}