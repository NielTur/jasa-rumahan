<?php

namespace App\Http\Requests;

class SendOrderMessageRequest extends ApiFormRequest
{
    public function rules(): array
    {
        return [
            'body' => ['required', 'string', 'min:1', 'max:1000'],
            'phone' => ['sometimes', 'nullable', 'string', 'max:20'],
        ];
    }

    public function attributes(): array
    {
        return array_merge(parent::attributes(), [
            'body' => 'Pesan chat',
        ]);
    }
}
