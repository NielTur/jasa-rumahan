<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\HasMany;

class ServiceCategory extends Model
{
    public const DEFAULT_IMAGES = [
        'service-categories/service_home_cleaning.jpg',
        'service-categories/service_lawn_mowing.jpg',
        'service-categories/service_tree_trimming.jpg',
    ];

    public $timestamps = false;

    protected $fillable = [
        'category_name',
        'description',
        'image_path',
        'is_active',
    ];

    protected $casts = [
        'is_active' => 'boolean',
    ];

    public function services(): HasMany
    {
        return $this->hasMany(Service::class, 'category_id');
    }

    // URL publik foto kategori lewat /api/* agar bebas CORS di Flutter Web & bebas symlink di Windows.
    public function imageUrl(?string $baseUrl = null): ?string
    {
        if (!$this->image_path) {
            return null;
        }

        $host = $baseUrl !== null && $baseUrl !== ''
            ? rtrim($baseUrl, '/')
            : rtrim((string) (request()?->getSchemeAndHttpHost() ?: config('app.url', 'http://127.0.0.1:8000')), '/');

        $version = substr(md5($this->image_path), 0, 12);

        return "{$host}/api/service-categories/{$this->id}/photo?v={$version}";
    }

    public function getImageUrlAttribute(): ?string
    {
        return $this->imageUrl();
    }
}