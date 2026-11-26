<?php

namespace App\Http\Requests;

// CR-21: Label alamat Rumah/Apartemen, Provinsi, Kota/Kabupaten, dan Alamat Lengkap wajib diisi.
class RegisterCustomerRequest extends ApiFormRequest
{
    public function rules(): array
    {
        return [
            'full_name' => ['required', 'string', 'max:100'],
            'phone' => ['required', 'regex:/^08[0-9]{8,12}$/', 'unique:users,phone'],
            'password' => ['required', 'string', 'min:8', 'confirmed'],
            'address' => ['required', 'array'],
            'address.label' => ['required', 'string', 'in:Rumah,Apartemen'],
            'address.province' => ['required', 'string', 'max:100'],
            'address.city' => ['required', 'string', 'max:100'],
            'address.full_address' => ['required', 'string'],
            'address.postal_code' => ['nullable', 'string', 'max:10'],
        ];
    }

    public function messages(): array
    {
        return array_merge(parent::messages(), [
            'address.label.in' => 'Label alamat harus Rumah atau Apartemen.',
        ]);
    }
}
