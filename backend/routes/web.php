<?php

use App\Http\Controllers\Admin\AuthController as AdminAuthController;
use App\Http\Controllers\Admin\DashboardController as AdminDashboardController;
use App\Http\Controllers\Admin\MitraController;
use App\Http\Controllers\Admin\OrderController;
use App\Http\Controllers\Admin\PaymentController;
use App\Http\Controllers\Admin\PropertySizeController;
use App\Http\Controllers\Admin\PropertyTypeController;
use App\Http\Controllers\Admin\ServiceCategoryController;
use App\Http\Controllers\Admin\ServiceController;
use App\Http\Controllers\Admin\UserController;
use Illuminate\Support\Facades\Route;

Route::get('/', function () {
    return view('welcome');
});

// Admin Dashboard (Blade, guard web / session). Memakai Service layer yang sama dengan API (B-1).
Route::prefix('admin')->name('admin.')->group(function () {
    Route::redirect('/', '/admin/dashboard');

    // Halaman login: hanya untuk yang belum login (yang sudah login dialihkan ke HOME)
    Route::middleware('guest')->group(function () {
        Route::get('login', [AdminAuthController::class, 'showLogin'])->name('login');
        Route::post('login', [AdminAuthController::class, 'login'])
            ->middleware('throttle:10,1')
            ->name('login.submit');
    });

    // Semua halaman admin lain
    Route::middleware('admin')->group(function () {
        Route::post('logout', [AdminAuthController::class, 'logout'])->name('logout');
        Route::get('dashboard', [AdminDashboardController::class, 'index'])->name('dashboard');
        Route::get('dashboard/export', [AdminDashboardController::class, 'export'])->name('dashboard.export');

        // Harga jasa kini disatukan ke dalam halaman Jasa (alihkan tautan lama agar rapi).
        Route::redirect('service-prices', '/admin/services');

        // Data master katalog & properti: daftar, tambah, ubah, Aktifkan/Nonaktifkan, dan Hapus aman (B-12).
        $master = [
            'service-categories' => ServiceCategoryController::class,
            'services' => ServiceController::class,
            'property-types' => PropertyTypeController::class,
            'property-sizes' => PropertySizeController::class,
        ];

        foreach ($master as $uri => $controller) {
            Route::get($uri, [$controller, 'index'])->name("$uri.index");
            Route::get("$uri/create", [$controller, 'create'])->name("$uri.create");
            Route::post($uri, [$controller, 'store'])->name("$uri.store");
            Route::get("$uri/{id}/edit", [$controller, 'edit'])->whereNumber('id')->name("$uri.edit");
            Route::put("$uri/{id}", [$controller, 'update'])->whereNumber('id')->name("$uri.update");
            Route::patch("$uri/{id}/toggle", [$controller, 'toggle'])->whereNumber('id')->name("$uri.toggle");
            Route::delete("$uri/{id}", [$controller, 'destroy'])->whereNumber('id')->name("$uri.destroy");
        }

        // Akun dan mitra (T3c)
        Route::get('users', [UserController::class, 'index'])->name('users.index');
        Route::patch('users/{id}/status', [UserController::class, 'updateStatus'])
            ->whereNumber('id')->name('users.status');
        Route::delete('users/{id}', [UserController::class, 'destroy'])
            ->whereNumber('id')->name('users.destroy');

        Route::get('mitra', [MitraController::class, 'index'])->name('mitra.index');
        Route::patch('mitra/{id}/verification', [MitraController::class, 'updateVerification'])
            ->whereNumber('id')->name('mitra.verification');

        // Pesanan dan pembayaran (T3d)
        Route::get('orders', [OrderController::class, 'index'])->name('orders.index');
        Route::get('orders/{id}', [OrderController::class, 'show'])->whereNumber('id')->name('orders.show');
        Route::get('orders/{id}/report-photo', [OrderController::class, 'reportPhoto'])
            ->whereNumber('id')->name('orders.report-photo');
        Route::post('orders/{id}/force-complete', [OrderController::class, 'forceComplete'])
            ->whereNumber('id')->name('orders.force-complete');
        Route::post('orders/{id}/send-reminder', [OrderController::class, 'sendReminder'])
            ->whereNumber('id')->name('orders.send-reminder');

        Route::get('payments', [PaymentController::class, 'index'])->name('payments.index');
        Route::patch('payments/{id}/refund', [PaymentController::class, 'updateRefund'])
            ->whereNumber('id')->name('payments.refund');
    });
});