<?php

namespace App\Http\Requests;

use App\Support\PhoneNormalizer;

class CreateOrderRequest extends ApiFormRequest
{
    // Selain 'phone', telepon customer di pesanan juga dinormalisasi (D-14)
    protected function prepareForValidation(): void
    {
        parent::prepareForValidation();

        if ($this->has('customer_phone')) {
            $this->merge(['customer_phone' => PhoneNormalizer::normalize((string) $this->input('customer_phone'))]);
        }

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
        // Total harga TIDAK ada di sini: dihitung server (B-3)
        return [
            'service_id' => ['required_without:service_ids', 'integer'],
            'service_ids' => ['nullable', 'array', 'min:1', 'max:3'],
            'service_ids.*' => ['required', 'integer', 'distinct'],
            'property_size_id' => ['required', 'integer'],
            'addons' => ['nullable', 'array'],
            'addons.*.service_addon_id' => ['required', 'integer', 'distinct'],
            'addons.*.quantity' => ['nullable', 'integer', 'min:1', 'max:20'],
            'scheduled_at' => ['required', 'date'],
            'customer_name' => ['required', 'string', 'max:100'],
            'customer_phone' => ['required', 'regex:/^08[0-9]{8,12}$/'],
            'service_address' => ['required', 'string'],
            'address_notes' => ['nullable', 'string'],
            'customer_note' => ['nullable', 'string'],
            'customer_address_id' => ['nullable', 'integer'],
        ];
    }

    public function messages(): array
    {
        return array_merge(parent::messages(), [
            'integer' => ':attribute harus berupa angka.',
            'distinct' => ':attribute tidak boleh dobel.',
            'date' => 'Format :attribute tidak valid.',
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
            'scheduled_at' => 'Jadwal',
            'customer_name' => 'Nama',
            'customer_phone' => 'Nomor telepon',
            'service_address' => 'Alamat pengerjaan',
            'address_notes' => 'Catatan alamat',
            'customer_note' => 'Catatan',
            'customer_address_id' => 'Alamat tersimpan',
        ]);
    }
}