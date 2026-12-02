<?php

namespace App\Http\Requests;

class QuoteRequest extends ApiFormRequest
{
    protected function prepareForValidation(): void
    {
        parent::prepareForValidation();

        $serviceIds = $this->input('service_ids');
        if (is_array($serviceIds) && count($serviceIds) > 0 && !$this->filled('service_id')) {
            $first = reset($serviceIds);
            if ($first !== false && $first !== null && $first !== '') {
                $this->merge(['service_id' => $first]);
            }
        }
    }

    public function rules(): array
    {
        return [
            'service_id' => ['required_without:service_ids', 'integer'],
            'service_ids' => ['nullable', 'array', 'min:1', 'max:3'],
            'service_ids.*' => ['required', 'integer', 'distinct'],
            'property_size_id' => ['required', 'integer'],
            'addons' => ['nullable', 'array'],
            'addons.*.service_addon_id' => ['required', 'integer', 'distinct'],
            'addons.*.quantity' => ['nullable', 'integer', 'min:1', 'max:20'],
        ];
    }

    public function messages(): array
    {
        return array_merge(parent::messages(), [
            'integer' => ':attribute harus berupa angka.',
            'distinct' => ':attribute tidak boleh dobel.',
            'service_ids.min' => 'Pilih minimal 1 layanan jasa.',
            'service_ids.max' => 'Maksimal 3 layanan jasa dalam satu pesanan.',
        ]);
    }

    public function attributes(): array
    {
        return array_merge(parent::attributes(), [
            'service_id' => 'Jasa',
            'service_ids' => 'Pilihan jasa',
            'service_ids.*' => 'Jasa',
            'property_size_id' => 'Ukuran properti',
            'addons' => 'Add-on',
            'addons.*.service_addon_id' => 'Add-on',
            'addons.*.quantity' => 'Jumlah add-on',
        ]);
    }
}