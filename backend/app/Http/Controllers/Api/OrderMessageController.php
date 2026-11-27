<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Http\Requests\OrderActionRequest;
use App\Http\Requests\SendOrderMessageRequest;
use App\Http\Resources\OrderMessageResource;
use App\Models\User;
use App\Services\OrderAccessService;
use App\Services\OrderChatService;
use App\Support\ApiResponse;
use Illuminate\Http\JsonResponse;

// CR-17: Chat customer/guest pada satu pesanan.
class OrderMessageController extends Controller
{
    public function __construct(
        private OrderAccessService $access,
        private OrderChatService $chat,
    ) {
    }

    // GET /orders/{order_code}/messages?phone=08... (guest kirim phone)
    public function index(OrderActionRequest $request, string $orderCode): JsonResponse
    {
        $user = $request->user('sanctum');
        $order = $this->access->find($orderCode, $user, $request->input('phone'));

        return ApiResponse::success($this->chat->listForCustomer($order));
    }

    // POST /orders/{order_code}/messages   body: body, phone (guest)
    public function store(SendOrderMessageRequest $request, string $orderCode): JsonResponse
    {
        $user = $request->user('sanctum');
        $order = $this->access->find($orderCode, $user, $request->input('phone'));
        $customer = $user && $user->role === 'customer' ? $user : null;

        $message = $this->chat->sendFromCustomer($order, $customer, (string) $request->input('body'));

        return ApiResponse::success(
            (new OrderMessageResource($message))->resolve(),
            'Pesan terkirim.',
            201
        );
    }
}
