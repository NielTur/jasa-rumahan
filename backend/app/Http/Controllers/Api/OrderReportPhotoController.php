<?php

namespace App\Http\Controllers\Api;

use App\Exceptions\ApiException;
use App\Http\Controllers\Controller;
use App\Http\Resources\OrderResource;
use App\Models\Order;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Storage;
use Symfony\Component\HttpFoundation\StreamedResponse;

// CR-18: Menyajikan file foto bukti penyelesaian mitra lewat jalur /api/* agar header CORS aktif
// untuk Flutter Web (CanvasKit/Skwasm) dan tervalidasi tanda tangan HMAC.
class OrderReportPhotoController extends Controller
{
    public function show(Request $request, string $orderCode): StreamedResponse
    {
        $code = strtoupper(trim($orderCode));
        $order = Order::where('order_code', $code)->first();

        if (!$order || !$order->completion_photo_path) {
            throw new ApiException('Foto laporan tidak ditemukan.', 404);
        }

        $expectedSig = OrderResource::reportPhotoSignature($order->order_code, $order->completion_photo_path);
        $providedSig = (string) $request->query('sig', '');

        if ($providedSig === '' || !hash_equals($expectedSig, $providedSig)) {
            throw new ApiException('Foto laporan tidak ditemukan.', 404);
        }

        if (!Storage::disk('public')->exists($order->completion_photo_path)) {
            throw new ApiException('Berkas foto laporan tidak ditemukan.', 404);
        }

        return Storage::disk('public')->response(
            $order->completion_photo_path,
            null,
            ['Cache-Control' => 'public, max-age=3600']
        );
    }
}
