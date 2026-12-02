<?php

namespace App\Http\Resources;

use App\Services\RatingService;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

// Nama field jelas supaya ID tidak tertukar (B-11):
// user_id = users.id, mitra_id = mitra_profiles.id
class UserResource extends JsonResource
{
    public function toArray(Request $request): array
    {
        $data = [
            'user_id' => $this->id,
            'full_name' => $this->full_name,
            'phone' => $this->phone,
            'email' => $this->email,
            'role' => $this->role,
            'account_status' => $this->account_status,
        ];

        if ($this->role === 'mitra' && $this->mitraProfile) {
            $rating = app(RatingService::class)->summaryForMitra($this->mitraProfile->id);
            $data['mitra_id'] = $this->mitraProfile->id;
            $data['verification_status'] = $this->mitraProfile->verification_status;
            $data['photo_url'] = $this->mitraProfile->photoUrl($request);
            $data['average_rating'] = $rating['average_rating'];
            $data['total_reviews'] = $rating['total_reviews'];
        }

        // CR-22: Sertakan alamat utama customer agar otomatis terisi saat checkout
        if ($this->role === 'customer') {
            $primary = $this->addresses()
                ->orderByDesc('is_primary')
                ->orderByDesc('id')
                ->first();

            $data['primary_address'] = $primary
                ? (new CustomerAddressResource($primary))->resolve()
                : null;
        }

        return $data;
    }
}
