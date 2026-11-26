<?php

namespace App\Services;

use App\Exceptions\ApiException;
use App\Http\Resources\OrderMessageResource;
use App\Models\MitraProfile;
use App\Models\Order;
use App\Models\OrderMessage;
use App\Models\User;
use App\Support\OrderStatus;

// CR-17: Chat di dalam aplikasi per pesanan antara Customer/Guest dan Mitra.
// Demi privasi D-12, chat baru aktif setelah mitra menerima pesanan (confirmed s/d mitra_completed),
// dan bersifat baca-saja setelah pesanan completed/cancelled.
class OrderChatService
{
    private const ACTIVE_SEND_STATUSES = [
        OrderStatus::CONFIRMED,
        OrderStatus::ON_THE_WAY,
        OrderStatus::ARRIVED,
        OrderStatus::IN_PROGRESS,
        OrderStatus::MITRA_COMPLETED,
    ];

    public function __construct(
        private MitraOrderService $mitraOrders,
        private OrderExpiryService $expiry,
    ) {
    }

    public function canSend(Order $order): bool
    {
        return $order->mitra_id !== null
            && in_array($order->order_status, self::ACTIVE_SEND_STATUSES, true);
    }

    public function listForCustomer(Order $order): array
    {
        $order = $this->expiry->refresh($order);

        return $this->formatThread($order);
    }

    public function listForMitra(MitraProfile $mitra, string $orderCode): array
    {
        $order = $this->mitraOrders->find($mitra, $orderCode);

        return $this->formatThread($order);
    }

    public function sendFromCustomer(Order $order, ?User $customer, string $body): OrderMessage
    {
        $order = $this->expiry->refresh($order);
        $this->ensureCanSend($order);

        $text = trim($body);
        if ($text === '') {
            throw new ApiException('Pesan chat tidak boleh kosong.', 422);
        }

        return OrderMessage::create([
            'order_id' => $order->id,
            'sender_role' => 'customer',
            'sender_user_id' => $customer?->id,
            'sender_name' => $order->customer_name,
            'body' => $text,
        ]);
    }

    public function sendFromMitra(MitraProfile $mitra, string $orderCode, string $body): OrderMessage
    {
        $order = $this->mitraOrders->find($mitra, $orderCode);
        $this->ensureCanSend($order);

        $text = trim($body);
        if ($text === '') {
            throw new ApiException('Pesan chat tidak boleh kosong.', 422);
        }

        $mitra->loadMissing('user');

        return OrderMessage::create([
            'order_id' => $order->id,
            'sender_role' => 'mitra',
            'sender_user_id' => $mitra->user_id,
            'sender_name' => $mitra->user->full_name,
            'body' => $text,
        ]);
    }

    private function ensureCanSend(Order $order): void
    {
        if (!$this->canSend($order)) {
            throw new ApiException(
                'Chat hanya dapat dikirim saat pesanan sedang aktif ditangani oleh mitra.',
                409
            );
        }
    }

    private function formatThread(Order $order): array
    {
        $messages = $order->messages()
            ->orderBy('id')
            ->limit(200)
            ->get()
            ->map(fn($msg) => (new OrderMessageResource($msg))->resolve())
            ->values()
            ->all();

        return [
            'order_code' => $order->order_code,
            'order_status' => $order->order_status,
            'can_send' => $this->canSend($order),
            'messages' => $messages,
        ];
    }
}
