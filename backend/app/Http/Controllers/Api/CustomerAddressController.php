<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Http\Requests\CustomerAddressRequest;
use App\Http\Resources\CustomerAddressResource;
use App\Services\CustomerAddressService;
use App\Support\ApiResponse;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

class CustomerAddressController extends Controller
{
    public function __construct(private CustomerAddressService $addresses)
    {
    }

    // GET /customer/addresses
    public function index(Request $request): JsonResponse
    {
        $items = $this->addresses->listForCustomer($request->user())
            ->map(fn($a) => (new CustomerAddressResource($a))->resolve())
            ->values()
            ->all();

        return ApiResponse::success($items);
    }

    // POST /customer/addresses
    public function store(CustomerAddressRequest $request): JsonResponse
    {
        $address = $this->addresses->store($request->user(), $request->validated());

        return ApiResponse::success(
            (new CustomerAddressResource($address))->resolve(),
            'Alamat berhasil ditambahkan.',
            201
        );
    }

    // PUT /customer/addresses/{id}
    public function update(CustomerAddressRequest $request, int $id): JsonResponse
    {
        $address = $this->addresses->update($request->user(), $id, $request->validated());

        return ApiResponse::success(
            (new CustomerAddressResource($address))->resolve(),
            'Alamat berhasil diperbarui.'
        );
    }
}
