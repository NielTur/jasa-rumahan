<?php

namespace App\Http\Resources;

use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

// Membungkus OrderMitraAttempt. D-12: TANPA nama/telepon/alamat customer dan tanpa order_code.
// Detail lengkap baru ada di respons accept dan /mitra/orders/{kode}.
class MitraOfferResource extends JsonResource
{
    public function toArray(Request $request): array
    {
        $order = $this->order;
        $order->loadMissing(['service', 'orderServices', 'propertySize', 'addons']);
        $expiresAt = $this->offered_at->copy()
            ->addSeconds((int) config('marketplace.mitra_response_seconds'));

        $serviceLines = $order->orderServices->isNotEmpty()
            ? $order->orderServices->map(fn($line) => [
                'service_id' => (int) $line->service_id,
                'service_name' => $line->service_name,
                'price' => (int) $line->service_price,
                'duration_minutes' => (int) $line->duration_minutes,
            ])->values()->all()
            : [[
                'service_id' => (int) $order->service_id,
                'service_name' => $order->service->service_name,
                'price' => (int) $order->service_price,
                'duration_minutes' => (int) ($order->duration_minutes ?? 120),
            ]];

        return [
            'attempt_id' => $this->id,
            'attempt_number' => $this->attempt_number,
            'offered_at' => $this->offered_at->toIso8601String(),
            'expires_at' => $expiresAt->toIso8601String(), // untuk countdown di Flutter
            'service' => [
                'id' => $order->service_id,
                'service_name' => $order->displayServiceName(),
            ],
            'services' => $serviceLines,
            'property_size' => [
                'id' => $order->property_size_id,
                'size_name' => $order->propertySize->size_name,
            ],
            'scheduled_at' => $order->scheduled_at->toIso8601String(),
            'duration_minutes' => $order->duration_minutes,
            'addons' => $order->addons->map(fn($a) => [
                'name' => $a->addon_name,
                'quantity' => $a->quantity,
            ])->values()->all(),
            'pricing' => [
                'service_price' => $order->service_price,
                'addons_total' => $order->addons_total,
                'total_price' => $order->total_price,
            ],
        ];
    }
}