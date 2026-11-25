<?php

namespace App\Http\Requests;

use App\Support\PhoneNormalizer;

class CustomerAddressRequest extends ApiFormRequest
{
    protected function prepareForValidation(): void
    {
        parent::prepareForValidation();

        if ($this->has('recipient_phone')) {
            $this->merge([
                'recipient_phone' => PhoneNormalizer::normalize((string) $this->input('recipient_phone')),
            ]);
        }
    }

    public function rules(): array
    {
        return [
            'label' => ['required', 'string', 'in:Rumah,Apartemen'],
            'recipient_name' => ['required', 'string', 'max:100'],
            'recipient_phone' => ['required', 'regex:/^08[0-9]{8,12}$/'],
            'province' => ['required', 'string', 'max:100'],
            'city' => ['required', 'string', 'max:100'],
            'full_address' => ['required', 'string'],
            'is_primary' => ['sometimes', 'boolean'],
        ];
    }

    public function attributes(): array
    {
        return array_merge(parent::attributes(), [
            'label' => 'Label alamat',
            'recipient_name' => 'Nama penerima',
            'recipient_phone' => 'Nomor telepon penerima',
            'province' => 'Provinsi',
            'city' => 'Kota/Kabupaten',
            'full_address' => 'Alamat lengkap',
        ]);
    }
}
