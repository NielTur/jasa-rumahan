<?php

namespace App\Http\Requests;

// Area layanan & foto profil wajah mitra wajib diisi saat pendaftaran.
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
            'profile_photo' => ['required', 'image', 'mimes:jpg,jpeg,png,webp', 'max:5120'],
        ];
    }

    public function messages(): array
    {
        return array_merge(parent::messages(), [
            'profile_photo.required' => 'Foto profil wajah wajib diunggah.',
            'profile_photo.image' => 'Foto profil wajah harus berupa berkas gambar.',
            'profile_photo.mimes' => 'Foto profil wajah harus berformat JPG, PNG, atau WEBP.',
            'profile_photo.max' => 'Ukuran foto profil wajah maksimal 5 MB.',
        ]);
    }

    public function attributes(): array
    {
        return array_merge(parent::attributes(), [
            'profile_photo' => 'Foto profil wajah',
        ]);
    }
}
