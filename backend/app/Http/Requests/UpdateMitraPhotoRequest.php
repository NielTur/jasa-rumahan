<?php

namespace App\Http\Requests;

class UpdateMitraPhotoRequest extends ApiFormRequest
{
    public function rules(): array
    {
        return [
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
