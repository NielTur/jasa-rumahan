<?php

namespace App\Http\Resources;

use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

class ServiceCategoryResource extends JsonResource
{
    public function toArray(Request $request): array
    {
        $host = $request->getSchemeAndHttpHost() ?: rtrim((string) config('app.url', 'http://127.0.0.1:8000'), '/');

        return [
            'id' => $this->id,
            'category_name' => $this->category_name,
            'description' => $this->description,
            'image_url' => $this->resource->imageUrl($host),
        ];
    }
}