<?php

namespace App\Http\Requests;

class FinishMitraOrderRequest extends ApiFormRequest
{
    public function rules(): array
    {
        return [
            'photo' => ['sometimes', 'nullable', 'file', 'mimes:jpg,jpeg,png,webp', 'max:5120'],
            'completion_note' => ['sometimes', 'nullable', 'string', 'max:500'],
        ];
    }

    public function messages(): array
    {
        return array_merge(parent::messages(), [
            'photo.file' => 'Foto laporan tidak valid.',
            'photo.mimes' => 'Foto laporan harus berformat JPG, PNG, atau WEBP.',
            'photo.max' => 'Ukuran foto laporan maksimal 5 MB.',
        ]);
    }

    public function attributes(): array
    {
        return array_merge(parent::attributes(), [
            'photo' => 'Foto bukti pekerjaan',
            'completion_note' => 'Catatan penyelesaian',
        ]);
    }
}
