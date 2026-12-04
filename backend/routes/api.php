<?php

use App\Http\Controllers\Api\AuthController;
use App\Http\Controllers\Api\CatalogController;
use App\Http\Controllers\Api\CustomerAddressController;
use App\Http\Controllers\Api\Dev\SimulatePaidController;
use App\Http\Controllers\Api\Mitra\AvailabilityController;
use App\Http\Controllers\Api\Mitra\NotificationController as MitraNotificationController;
use App\Http\Controllers\Api\Mitra\OfferController;
use App\Http\Controllers\Api\Mitra\OrderController as MitraOrderController;
use App\Http\Controllers\Api\Mitra\OrderMessageController as MitraOrderMessageController;
use App\Http\Controllers\Api\Mitra\ProfileController;
use App\Http\Controllers\Api\Mitra\ServiceController;
use App\Http\Controllers\Api\MitraPhotoController;
use App\Http\Controllers\Api\OrderActionController;
use App\Http\Controllers\Api\OrderController;
use App\Http\Controllers\Api\OrderMessageController;
use App\Http\Controllers\Api\OrderRatingController;
use App\Http\Controllers\Api\OrderReportPhotoController;
use App\Http\Controllers\Api\PaymentController;
use App\Http\Controllers\Api\MidtransWebhookController;
use App\Http\Controllers\Api\QuoteController;
use App\Http\Controllers\Api\SlotController;
use Illuminate\Support\Facades\Route;

// Semua route di sini otomatis berawalan /api (lihat RouteServiceProvider)

Route::prefix('auth')->group(function () {
    Route::post('register/customer', [AuthController::class, 'registerCustomer']);
    Route::post('register/mitra', [AuthController::class, 'registerMitra']);
    Route::post('login', [AuthController::class, 'login'])->middleware('throttle:10,1');

    Route::middleware('auth:sanctum')->group(function () {
        Route::post('logout', [AuthController::class, 'logout']);
        Route::get('me', [AuthController::class, 'me']);
    });
});

// Katalog publik (guest boleh)
Route::get('service-categories', [CatalogController::class, 'categories']);
Route::get('service-categories/{id}/photo', [CatalogController::class, 'categoryPhoto'])->whereNumber('id');
Route::get('mitra/{mitra_id}/photo', [MitraPhotoController::class, 'show'])->whereNumber('mitra_id');
Route::get('services', [CatalogController::class, 'services']);
Route::get('services/{id}', [CatalogController::class, 'showService'])->whereNumber('id');
Route::get('property-types', [CatalogController::class, 'propertyTypes']);
Route::get('slots', [SlotController::class, 'index']);

// Pesanan: guest atau login (pemilik dibaca dari token kalau ada)
Route::post('orders/quote', [QuoteController::class, 'store']);
Route::post('orders', [OrderController::class, 'store'])->middleware('throttle:20,1');
Route::post('orders/track', [OrderController::class, 'track']);
Route::get('orders/{order_code}/status-history', [OrderController::class, 'history']);
// P4a: aksi customer/guest pada satu pesanan (guest kirim phone, akses dicek OrderAccessService)
Route::post('orders/{order_code}/cancel', [OrderActionController::class, 'cancel']);
Route::post('orders/{order_code}/confirm-completion', [OrderActionController::class, 'confirmCompletion']);
Route::post('orders/{order_code}/rating', [OrderRatingController::class, 'store'])->middleware('throttle:20,1');
Route::get('orders/{order_code}/messages', [OrderMessageController::class, 'index']);
Route::post('orders/{order_code}/messages', [OrderMessageController::class, 'store'])->middleware('throttle:30,1');
Route::get('orders/{order_code}/report-photo', [OrderReportPhotoController::class, 'show']);
Route::post('orders/{order_code}/payments', [PaymentController::class, 'store'])->middleware('throttle:10,1');
Route::get('orders/{order_code}/payment', [PaymentController::class, 'show']);
Route::post('webhooks/midtrans', MidtransWebhookController::class);

// Khusus customer login
Route::middleware(['auth:sanctum', 'role:customer'])->group(function () {
    Route::get('customer/orders', [OrderController::class, 'myOrders']);
    Route::get('orders/{order_code}', [OrderController::class, 'show']);
    Route::get('customer/addresses', [CustomerAddressController::class, 'index']);
    Route::post('customer/addresses', [CustomerAddressController::class, 'store']);
    Route::put('customer/addresses/{id}', [CustomerAddressController::class, 'update'])->whereNumber('id');
});

// Khusus mitra login (P3a: profil, jasa, jadwal. P3b: offers. P3c: order + progres)
Route::middleware(['auth:sanctum', 'role:mitra'])->prefix('mitra')->group(function () {
    Route::get('profile', [ProfileController::class, 'show']);
    Route::put('profile', [ProfileController::class, 'update']);
    Route::post('profile/photo', [ProfileController::class, 'updatePhoto']);

    Route::get('services', [ServiceController::class, 'index']);
    Route::put('services', [ServiceController::class, 'update']);

    Route::get('availabilities', [AvailabilityController::class, 'index']);
    Route::put('availabilities', [AvailabilityController::class, 'update']);

    Route::get('offers', [OfferController::class, 'index']);
    Route::post('offers/{attempt_id}/accept', [OfferController::class, 'accept'])->whereNumber('attempt_id');
    Route::post('offers/{attempt_id}/reject', [OfferController::class, 'reject'])->whereNumber('attempt_id');

    Route::get('notifications', [MitraNotificationController::class, 'index']);
    Route::post('notifications/read-all', [MitraNotificationController::class, 'readAll']);
    Route::post('notifications/{id}/read', [MitraNotificationController::class, 'read'])->whereNumber('id');

    Route::get('orders', [MitraOrderController::class, 'index']);
    Route::get('orders/{order_code}', [MitraOrderController::class, 'show']);
    Route::post('orders/{order_code}/depart', [MitraOrderController::class, 'depart']);
    Route::post('orders/{order_code}/arrive', [MitraOrderController::class, 'arrive']);
    Route::post('orders/{order_code}/start', [MitraOrderController::class, 'start']);
    Route::post('orders/{order_code}/finish', [MitraOrderController::class, 'finish']);
    Route::get('orders/{order_code}/messages', [MitraOrderMessageController::class, 'index']);
    Route::post('orders/{order_code}/messages', [MitraOrderMessageController::class, 'store'])->middleware('throttle:30,1');
});

// KHUSUS DEVELOPMENT: dibalas 404 kalau APP_ENV bukan local (dicek di DevPaymentService)
Route::post('dev/orders/{order_code}/simulate-paid', [SimulatePaidController::class, 'store']);