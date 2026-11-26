<?php

namespace App\Http\Resources;

use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

// Satu jasa katalog + kategori + flag selected.
class MitraServiceResource extends JsonResource
{
    public function toArray(Request $request): array
    {
        return [
            'id' => $this->id,
            'category_id' => $this->category_id,
            'category_name' => $this->category?->category_name ?? 'Layanan Jasa',
            'service_name' => $this->service_name,
            'description' => $this->description,
            'duration_minutes' => $this->duration_minutes,
            'selected' => (bool) $this->selected,
        ];
    }
}
