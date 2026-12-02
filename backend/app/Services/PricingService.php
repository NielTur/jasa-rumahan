<?php

namespace App\Services;

use App\Exceptions\ApiException;
use App\Models\PropertySize;
use App\Models\Service;
use App\Models\ServiceAddon;
use App\Models\ServicePrice;

// Satu-satunya tempat harga dihitung (B-3). Total dari Flutter tidak pernah dipercaya.
// Nanti dipakai juga saat membuat pesanan (P2) supaya angkanya pasti sama dengan quote.
class PricingService
{
    public const MAX_SERVICES_PER_ORDER = 3;

    /**
     * @param  array<int, array{service_addon_id:int, quantity?:int}>  $addons
     * @param  array<int>  $serviceIds
     * @return array<string, mixed>
     */
    public function quote(int $serviceId, int $propertySizeId, array $addons = [], array $serviceIds = []): array
    {
        $requestedIds = !empty($serviceIds)
            ? array_values(array_unique(array_map('intval', $serviceIds)))
            : [$serviceId];

        if (count($requestedIds) < 1) {
            throw new ApiException('Pilih minimal 1 layanan jasa.', 422);
        }
        if (count($requestedIds) > self::MAX_SERVICES_PER_ORDER) {
            throw new ApiException('Maksimal 3 layanan jasa dalam satu pesanan.', 422);
        }

        $serviceMap = Service::bookable()
            ->whereIn('id', $requestedIds)
            ->get()
            ->keyBy('id');

        if ($serviceMap->count() !== count($requestedIds)) {
            throw new ApiException('Jasa tidak ditemukan atau sedang tidak aktif.', 422);
        }

        $orderedServices = collect($requestedIds)->map(fn($id) => $serviceMap->get($id));
        $primaryService = $orderedServices->first();

        $size = PropertySize::where('id', $propertySizeId)
            ->where('is_active', true)
            ->whereHas('propertyType', fn($q) => $q->where('is_active', true))
            ->first();
        if (!$size) {
            throw new ApiException('Ukuran properti tidak ditemukan atau sedang tidak aktif.', 422);
        }

        $priceMap = ServicePrice::whereIn('service_id', $requestedIds)
            ->where('property_size_id', $size->id)
            ->where('is_active', true)
            ->get()
            ->keyBy('service_id');

        $serviceLines = [];
        $servicesTotal = 0;
        foreach ($orderedServices as $svc) {
            $price = $priceMap->get($svc->id);
            if (!$price) {
                $message = $orderedServices->count() === 1
                    ? 'Jasa ini belum tersedia untuk ukuran properti tersebut.'
                    : "Jasa {$svc->service_name} belum tersedia untuk ukuran properti tersebut.";
                throw new ApiException($message, 422);
            }

            $svcPrice = (int) $price->price;
            $servicesTotal += $svcPrice;
            $serviceLines[] = [
                'service_id' => $svc->id,
                'service_name' => $svc->service_name,
                'price' => $svcPrice,
                'duration_minutes' => (int) ($svc->duration_minutes ?? 120),
            ];
        }

        // Durasi: 1 jasa mengikuti durasi asli; multi-jasa (2-3) tambah +30 mnt/jasa tambahan (maks 240 mnt)
        // agar tetap realistis dalam jam operasional 08:00-20:00 WIB.
        $baseDuration = (int) ($primaryService->duration_minutes ?? 120);
        $totalDuration = count($serviceLines) === 1
            ? $baseDuration
            : min(240, $baseDuration + (count($serviceLines) - 1) * 30);

        // Add-on harus milik jasa yang dipilih dan aktif
        $quantities = [];
        foreach ($addons as $item) {
            $quantities[(int) $item['service_addon_id']] = (int) ($item['quantity'] ?? 1);
        }

        $addonRows = ServiceAddon::whereIn('service_id', $requestedIds)
            ->where('is_active', true)
            ->whereIn('id', array_keys($quantities))
            ->get();

        if ($addonRows->count() !== count($quantities)) {
            throw new ApiException('Ada add-on yang tidak valid untuk jasa ini.', 422);
        }

        $addonLines = [];
        $addonsTotal = 0;
        foreach ($addonRows as $addon) {
            $qty = $quantities[$addon->id];
            $subtotal = $addon->price * $qty;
            $addonsTotal += $subtotal;

            $addonLines[] = [
                'service_addon_id' => $addon->id,
                'name' => $addon->addon_name,
                'unit_price' => $addon->price,
                'quantity' => $qty,
                'subtotal' => $subtotal,
            ];
        }

        $displayName = $orderedServices->pluck('service_name')->implode(', ');

        return [
            'service_id' => $primaryService->id,
            'service_name' => $displayName,
            'services' => $serviceLines,
            'property_size_id' => $size->id,
            'size_name' => $size->size_name,
            'duration_minutes' => $totalDuration,
            'addons' => $addonLines,
            'pricing' => [
                'service_price' => $servicesTotal,
                'addons_total' => $addonsTotal,
                'total_price' => $servicesTotal + $addonsTotal,
            ],
        ];
    }
}