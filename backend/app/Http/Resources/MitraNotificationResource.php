<?php

namespace App\Http\Resources;

use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

// Kontrak JSON notifikasi pengingat jadwal Mitra (CR-38).
class MitraNotificationResource extends JsonResource
{
    public function toArray(Request $request): array
    {
        $tz = (string) config('app.timezone', 'Asia/Jakarta');

        return [
            'id' => (int) $this->id,
            'order_code' => $this->order?->order_code,
            'type' => (string) $this->type,
            'title' => (string) $this->title,
            'body' => (string) $this->body,
            'triggered_by' => (string) $this->triggered_by,
            'scheduled_at' => $this->scheduled_for?->copy()->timezone($tz)->toIso8601String(),
            'read_at' => $this->read_at?->copy()->timezone($tz)->toIso8601String(),
            'is_read' => $this->read_at !== null,
            'created_at' => $this->created_at?->copy()->timezone($tz)->toIso8601String(),
        ];
    }
}
