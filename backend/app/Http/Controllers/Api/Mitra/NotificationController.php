<?php

namespace App\Http\Controllers\Api\Mitra;

use App\Http\Controllers\Controller;
use App\Http\Resources\MitraNotificationResource;
use App\Services\MitraReminderService;
use App\Support\ApiResponse;
use App\Support\CurrentMitra;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

// Notifikasi pengingat jadwal untuk Mitra login (lazy dispatch + baca/tandai dibaca).
class NotificationController extends Controller
{
    public function __construct(private MitraReminderService $reminders)
    {
    }

    // GET /api/mitra/notifications
    public function index(Request $request): JsonResponse
    {
        $mitra = CurrentMitra::profile($request);
        $result = $this->reminders->listForMitra($mitra, 30);

        $items = $result['items']
            ->map(fn($n) => (new MitraNotificationResource($n))->resolve())
            ->values()
            ->all();

        return ApiResponse::success([
            'unread_count' => $result['unread_count'],
            'items' => $items,
        ]);
    }

    // POST /api/mitra/notifications/{id}/read
    public function read(Request $request, int $id): JsonResponse
    {
        $mitra = CurrentMitra::profile($request);
        $data = $this->reminders->markAsRead($mitra, $id);

        return ApiResponse::success($data, 'Notifikasi ditandai telah dibaca.');
    }

    // POST /api/mitra/notifications/read-all
    public function readAll(Request $request): JsonResponse
    {
        $mitra = CurrentMitra::profile($request);
        $data = $this->reminders->markAllAsRead($mitra);

        return ApiResponse::success($data, 'Semua notifikasi ditandai telah dibaca.');
    }
}
