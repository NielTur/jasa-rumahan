<?php

namespace App\Http\Requests;

class StoreOrderRatingRequest extends ApiFormRequest
{
    public function rules(): array
    {
        return [
            'rating' => ['required', 'integer', 'min:1', 'max:5'],
            'review' => ['nullable', 'string', 'max:500'],
            'phone' => ['nullable', 'string'],
        ];
    }

    public function messages(): array
    {
        return array_merge(parent::messages(), [
            'rating.required' => 'Rating bintang wajib dipilih.',
            'rating.integer' => 'Rating harus berupa angka bulat 1 sampai 5.',
            'rating.min' => 'Rating minimal 1 bintang.',
            'rating.max' => 'Rating maksimal 5 bintang.',
            'review.max' => 'Ulasan maksimal 500 karakter.',
        ]);
    }

    public function attributes(): array
    {
        return array_merge(parent::attributes(), [
            'rating' => 'Rating bintang',
            'review' => 'Ulasan',
        ]);
    }
}
