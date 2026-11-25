<?php

namespace App\Services;

use App\Exceptions\ApiException;
use App\Models\CustomerAddress;
use App\Models\User;
use Illuminate\Support\Collection;
use Illuminate\Support\Facades\DB;

// CR-22: Pengelolaan buku alamat customer ala Shopee (pilih utama, tambah, ubah).
class CustomerAddressService
{
    public function listForCustomer(User $customer): Collection
    {
        return CustomerAddress::where('customer_id', $customer->id)
            ->orderByDesc('is_primary')
            ->orderByDesc('id')
            ->get();
    }

    public function store(User $customer, array $data): CustomerAddress
    {
        return DB::transaction(function () use ($customer, $data) {
            $hasExisting = CustomerAddress::where('customer_id', $customer->id)->exists();
            $makePrimary = ($data['is_primary'] ?? false) || !$hasExisting;

            if ($makePrimary) {
                CustomerAddress::where('customer_id', $customer->id)->update(['is_primary' => false]);
            }

            return CustomerAddress::create([
                'customer_id' => $customer->id,
                'address_label' => $data['label'],
                'recipient_name' => $data['recipient_name'],
                'recipient_phone' => $data['recipient_phone'],
                'province' => $data['province'],
                'city' => $data['city'],
                'full_address' => $data['full_address'],
                'postal_code' => null,
                'is_primary' => $makePrimary,
            ]);
        });
    }

    public function update(User $customer, int $addressId, array $data): CustomerAddress
    {
        return DB::transaction(function () use ($customer, $addressId, $data) {
            $address = CustomerAddress::where('id', $addressId)
                ->where('customer_id', $customer->id)
                ->lockForUpdate()
                ->first();

            if (!$address) {
                throw new ApiException('Alamat tidak ditemukan.', 404);
            }

            $makePrimary = $data['is_primary'] ?? $address->is_primary;

            if ($makePrimary) {
                CustomerAddress::where('customer_id', $customer->id)
                    ->where('id', '!=', $address->id)
                    ->update(['is_primary' => false]);
            }

            $address->update([
                'address_label' => $data['label'],
                'recipient_name' => $data['recipient_name'],
                'recipient_phone' => $data['recipient_phone'],
                'province' => $data['province'],
                'city' => $data['city'],
                'full_address' => $data['full_address'],
                'is_primary' => (bool) $makePrimary,
            ]);

            return $address->fresh();
        });
    }
}
