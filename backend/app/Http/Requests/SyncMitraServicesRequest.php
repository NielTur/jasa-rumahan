<?php

namespace App\Http\Requests;

use App\Models\Service;
use Closure;

// CR-20: Maksimal 5 jasa layanan yang dapat dipilih per Mitra.
class SyncMitraServicesRequest extends ApiFormRequest
{
    public function rules(): array
    {
        return [
            'service_ids' => ['present', 'array', 'max:5'],
            'service_ids.*' => [
                'bail',
                'integer',
                'distinct',
                function (string $attribute, mixed $value, Closure $fail) {
                    if (!Service::bookable()->whereKey($value)->exists()) {
                        $fail('Jasa tidak ditemukan atau sudah nonaktif.');
                    }
                },
            ],
        ];
    }

    public function messages(): array
    {
        return array_merge(parent::messages(), [
            'service_ids.present' => 'Daftar jasa wajib dikirim (boleh kosong).',
            'service_ids.array' => 'Daftar jasa harus berupa array.',
            'service_ids.max' => 'Maksimal 5 layanan jasa yang dapat dipilih oleh setiap mitra.',
            'service_ids.*.integer' => 'ID jasa harus berupa angka.',
            'service_ids.*.distinct' => 'ID jasa tidak boleh dobel.',
        ]);
    }
}
