<?php

namespace App\Http\Controllers\Api\Mitra;

use App\Http\Controllers\Controller;
use App\Http\Requests\SendOrderMessageRequest;
use App\Http\Resources\OrderMessageResource;
use App\Services\OrderChatService;
use App\Support\ApiResponse;
use App\Support\CurrentMitra;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

// CR-17: Chat mitra pada pesanan yang ditugaskan kepadanya.
class OrderMessageController extends Controller
{
    public function __construct(private OrderChatService $chat)
    {
    }

    // GET /mitra/orders/{order_code}/messages
    public function index(Request $request, string $orderCode): JsonResponse
    {
        $data = $this->chat->listForMitra(CurrentMitra::profile($request), $orderCode);

        return ApiResponse::success($data);
    }

    // POST /mitra/orders/{order_code}/messages
    public function store(SendOrderMessageRequest $request, string $orderCode): JsonResponse
    {
        $message = $this->chat->sendFromMitra(
            CurrentMitra::profile($request),
            $orderCode,
            (string) $request->input('body')
        );

        return ApiResponse::success(
            (new OrderMessageResource($message))->resolve(),
            'Pesan terkirim.',
            201
        );
    }
}
