<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Http\Requests\StoreOrderRatingRequest;
use App\Http\Resources\OrderResource;
use App\Models\User;
use App\Services\OrderAccessService;
use App\Services\OrderExpiryService;
use App\Services\RatingService;
use App\Support\ApiResponse;
use Illuminate\Http\JsonResponse;

// Customer login atau guest (order_code + phone) memberi rating bintang ke mitra setelah pesanan selesai.
class OrderRatingController extends Controller
{
    public function __construct(
        private OrderAccessService $access,
        private OrderExpiryService $expiry,
        private RatingService $ratings,
    ) {
    }

    // POST /api/orders/{order_code}/rating
    public function store(StoreOrderRatingRequest $request, string $orderCode): JsonResponse
    {
        $user = $request->user('sanctum');
        $order = $this->access->find($orderCode, $user, $request->input('phone'));
        $order = $this->expiry->refresh($order);

        $customer = ($user instanceof User && $user->role === 'customer') ? $user : null;

        $order = $this->ratings->rateOrder(
            $order,
            $customer,
            (int) $request->input('rating'),
            $request->input('review')
        );

        return ApiResponse::success(
            (new OrderResource($order))->resolve(),
            'Terima kasih atas ulasan Anda.',
            201
        );
    }
}
