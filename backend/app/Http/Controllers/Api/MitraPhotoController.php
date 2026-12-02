<?php

namespace App\Http\Controllers\Api;

use App\Exceptions\ApiException;
use App\Http\Controllers\Controller;
use App\Models\MitraProfile;
use Illuminate\Support\Facades\Storage;
use Symfony\Component\HttpFoundation\StreamedResponse;

// Menyajikan foto profil mitra lewat jalur /api/* agar bebas CORS di Flutter Web & bebas symlink di Windows.
class MitraPhotoController extends Controller
{
    public function show(int $mitraId): StreamedResponse
    {
        $mitra = MitraProfile::find($mitraId);

        if (!$mitra || !$mitra->profile_photo_path || !Storage::disk('public')->exists($mitra->profile_photo_path)) {
            throw new ApiException('Foto profil mitra tidak ditemukan.', 404);
        }

        return Storage::disk('public')->response(
            $mitra->profile_photo_path,
            null,
            ['Cache-Control' => 'public, max-age=3600']
        );
    }
}
