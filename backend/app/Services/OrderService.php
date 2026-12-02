<?php

namespace App\Services;

use App\Exceptions\ApiException;
use App\Models\CustomerAddress;
use App\Models\Order;
use App\Models\OrderAddon;
use App\Models\OrderServiceLine;
use App\Models\Service;
use App\Models\User;
use App\Support\OrderStatus;
use Carbon\Carbon;
use Illuminate\Support\Facades\Cache;
use Illuminate\Support\Facades\DB;

// Membuat pesanan (guest atau login). Harga SELALU dihitung ulang di server (B-3).
class OrderService
{
    public function __construct(
        private PricingService $pricing,
        private SchedulingService $scheduling,
        private OrderStatusService $status,
    ) {
    }

    public function create(array $data, ?User $user): Order
    {
        if ($user && $user->role !== 'customer') {
            throw new ApiException('Hanya customer atau guest yang bisa membuat pesanan.', 403);
        }

        // 1. Harga: dihitung ulang dari database, total dari Flutter tidak dipakai (mendukung 1..3 jasa, CR-34)
        $requestedServiceIds = is_array($data['service_ids'] ?? null) && !empty($data['service_ids'])
            ? array_values(array_unique(array_map('intval', $data['service_ids'])))
            : [(int) $data['service_id']];

        $quote = $this->pricing->quote(
            $requestedServiceIds[0],
            (int) $data['property_size_id'],
            $data['addons'] ?? [],
            $requestedServiceIds
        );
        $service = Service::bookable()->findOrFail($quote['service_id']);
        $selectedServiceIds = array_column($quote['services'], 'service_id');

        // 2. Jadwal (CR-23): fleksibel dalam jam operasional 08:00-20:00 WIB, cukup jauh dari sekarang, dan ada mitra eligible
        $scheduledAt = Carbon::parse($data['scheduled_at'])->setTimezone(config('app.timezone'));
        $duration = (int) ($quote['duration_minutes'] ?? 120);
        $slot = $this->scheduling->findSlot($scheduledAt, $duration);
        if (!$slot) {
            $maxStart = Carbon::today(config('app.timezone'))->setTime(20, 0)->subMinutes(max($duration, 30))->format('H:i');
            throw new ApiException(
                "Jam kedatangan harus antara pukul 08:00 hingga {$maxStart} WIB (pengerjaan selesai maksimal pukul 20:00 WIB).",
                422
            );
        }
        [$start, $end] = $slot;

        if (!$this->scheduling->isFarEnough($start)) {
            throw new ApiException('Slot ini terlalu dekat dengan waktu sekarang. Pilih slot berikutnya.', 422);
        }
        if ($this->scheduling->eligibleMitraIds($selectedServiceIds, $start, $end, $duration)->isEmpty()) {
            $msg = count($selectedServiceIds) > 1
                ? 'Belum ada mitra yang menyediakan kombinasi layanan tersebut pada jadwal ini. Coba jadwal lain atau kurangi pilihan jasa.'
                : 'Slot waktu ini sudah tidak tersedia. Pilih slot lain.';
            throw new ApiException($msg, 409);
        }

        // 3. Alamat tersimpan (opsional, hanya milik user yang login)
        $addressId = null;
        if (!empty($data['customer_address_id'])) {
            $address = $user
                ? CustomerAddress::where('id', $data['customer_address_id'])->where('customer_id', $user->id)->first()
                : null;
            if (!$address) {
                throw new ApiException('Alamat tersimpan tidak ditemukan.', 422);
            }
            $addressId = $address->id;
        }

        // 4. Cegah dobel-tap: kunci singkat + cek pesanan identik yang masih berjalan
        $lock = Cache::lock("create-order:{$data['customer_phone']}:{$service->id}:{$start->timestamp}", 10);
        if (!$lock->get()) {
            throw new ApiException('Pesanan sedang diproses. Mohon tunggu sebentar.', 409);
        }

        try {
            $duplicate = Order::where('customer_phone', $data['customer_phone'])
                ->where('service_id', $service->id)
                ->where('scheduled_at', $start->format('Y-m-d H:i:s'))
                ->whereNotIn('order_status', [OrderStatus::CANCELLED, OrderStatus::COMPLETED])
                ->exists();
            if ($duplicate) {
                throw new ApiException('Pesanan yang sama sudah dibuat. Cek lewat menu Lacak Pesanan.', 409);
            }

            $order = DB::transaction(function () use ($data, $user, $addressId, $quote, $start) {
                $order = Order::create([
                    'order_code' => $this->generateOrderCode(),
                    'customer_id' => $user?->id,
                    'customer_address_id' => $addressId,
                    'mitra_id' => null,
                    'service_id' => $quote['service_id'],
                    'property_size_id' => $quote['property_size_id'],
                    'scheduled_at' => $start,
                    'duration_minutes' => $quote['duration_minutes'],
                    'customer_name' => $data['customer_name'],
                    'customer_phone' => $data['customer_phone'],
                    'service_address' => $data['service_address'],
                    'address_notes' => $data['address_notes'] ?? null,
                    'customer_note' => $data['customer_note'] ?? null,
                    'service_price' => $quote['pricing']['service_price'],
                    'addons_total' => $quote['pricing']['addons_total'],
                    'total_price' => $quote['pricing']['total_price'],
                    'order_status' => OrderStatus::PENDING,
                ]);

                // Snapshot layanan terpilih (1..3 jasa, CR-34)
                foreach ($quote['services'] as $svcLine) {
                    OrderServiceLine::create([
                        'order_id' => $order->id,
                        'service_id' => $svcLine['service_id'],
                        'service_name' => $svcLine['service_name'],
                        'service_price' => $svcLine['price'],
                        'duration_minutes' => $svcLine['duration_minutes'],
                    ]);
                }

                // Snapshot add-on: nama dan harga disalin, bukan referensi
                foreach ($quote['addons'] as $line) {
                    OrderAddon::create([
                        'order_id' => $order->id,
                        'service_addon_id' => $line['service_addon_id'],
                        'addon_name' => $line['name'],
                        'unit_price' => $line['unit_price'],
                        'quantity' => $line['quantity'],
                        'subtotal' => $line['subtotal'],
                    ]);
                }

                $this->status->logCreated($order, $user);
                // D-25: order baru menunggu pembayaran. TIDAK ada pencarian mitra di sini;
                // matching baru dipicu webhook/Status API Midtrans setelah payment 'paid'.
                $this->status->transition($order, OrderStatus::WAITING_PAYMENT, null, 'Menunggu pembayaran.', 'system');

                return $order->fresh();
            });

            return $order;
        } finally {
            $lock->release();
        }
    }

    // D-10: JR- + 8 karakter acak tanpa 0, O, 1, I. Ulangi kalau bentrok.
    private function generateOrderCode(): string
    {
        $cfg = config('marketplace.order_code');
        $alphabet = $cfg['alphabet'];
        $max = strlen($alphabet) - 1;

        for ($try = 0; $try < 10; $try++) {
            $code = $cfg['prefix'];
            for ($i = 0; $i < $cfg['length']; $i++) {
                $code .= $alphabet[random_int(0, $max)];
            }

            if (!Order::where('order_code', $code)->exists()) {
                return $code;
            }
        }

        throw new ApiException('Gagal membuat kode pesanan. Coba lagi.', 500);
    }
}