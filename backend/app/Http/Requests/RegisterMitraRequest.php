<?php

namespace App\Http\Requests;

// CR-21: Area layanan mitra wajib diisi; bio opsional/dihapus dari UI.
class RegisterMitraRequest extends ApiFormRequest
{
    public function rules(): array
    {
        return [
            'full_name' => ['required', 'string', 'max:100'],
            'phone' => ['required', 'regex:/^08[0-9]{8,12}$/', 'unique:users,phone'],
            'password' => ['required', 'string', 'min:8', 'confirmed'],
            'bio' => ['nullable', 'string'],
            'service_area' => ['required', 'string', 'max:255'],
        ];
    }
}
