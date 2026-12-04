<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;
use Illuminate\Database\Eloquent\Relations\BelongsToMany;
use Illuminate\Database\Eloquent\Relations\HasMany;
use Illuminate\Http\Request;

// PERHATIAN: id model ini = "mitra_id" di seluruh sistem. Bukan users.id (B-11).
class MitraProfile extends Model
{
    protected $fillable = [
        'user_id',
        'bio',
        'service_area',
        'profile_photo_path',
        'verification_status', // pending | approved | rejected
        'is_available',
    ];

    protected $casts = [
        'is_available' => 'boolean',
    ];

    public function user(): BelongsTo
    {
        return $this->belongsTo(User::class, 'user_id');
    }

    public function availabilities(): HasMany
    {
        return $this->hasMany(MitraAvailability::class, 'mitra_id');
    }

    // Jasa yang dipilih mitra (pivot mitra_services, kolom status = active|inactive).
    // Saat attach/sync wajib isi status, contoh: attach($id, ['status' => 'active'])
    public function services(): BelongsToMany
    {
        return $this->belongsToMany(Service::class, 'mitra_services', 'mitra_id', 'service_id')
            ->withPivot('status');
    }

    public function orders(): HasMany
    {
        return $this->hasMany(Order::class, 'mitra_id');
    }

    public function attempts(): HasMany
    {
        return $this->hasMany(OrderMitraAttempt::class, 'mitra_id');
    }

    public function ratings(): HasMany
    {
        return $this->hasMany(Rating::class, 'mitra_id');
    }

    public function notifications(): HasMany
    {
        return $this->hasMany(MitraNotification::class, 'mitra_id')->orderByDesc('id');
    }

    // URL publik foto profil mitra lewat /api/* agar bebas CORS di Flutter Web & bebas symlink di Windows.
    public function photoUrl(?Request $request = null): ?string
    {
        if (!$this->profile_photo_path) {
            return null;
        }

        $req = $request ?? request();
        $host = $req?->getSchemeAndHttpHost() ?: rtrim((string) config('app.url', 'http://127.0.0.1:8000'), '/');
        $version = substr(md5($this->profile_photo_path), 0, 12);

        return rtrim($host, '/') . "/api/mitra/{$this->id}/photo?v={$version}";
    }
}