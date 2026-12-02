<?php

namespace App\Http\Controllers\Api;

use App\Exceptions\ApiException;
use App\Http\Controllers\Controller;
use App\Http\Resources\PropertyTypeResource;
use App\Http\Resources\ServiceCategoryResource;
use App\Http\Resources\ServiceResource;
use App\Models\PropertyType;
use App\Models\Service;
use App\Models\ServiceCategory;
use App\Support\ApiResponse;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Storage;
use Symfony\Component\HttpFoundation\StreamedResponse;

// Katalog publik (tanpa login). Hanya data aktif yang tampil.
class CatalogController extends Controller
{
    public function categories(): JsonResponse
    {
        $data = ServiceCategory::where('is_active', true)
            ->orderBy('id')
            ->get();

        return ApiResponse::success(
            $data->map(fn($c) => (new ServiceCategoryResource($c))->resolve())->all()
        );
    }

    // Sajikan foto kategori lewat jalur /api/* agar bebas CORS di Flutter Web & bebas symlink Windows.
    public function categoryPhoto(int $id): StreamedResponse
    {
        $category = ServiceCategory::find($id);

        if (!$category || !$category->image_path || !Storage::disk('public')->exists($category->image_path)) {
            throw new ApiException('Foto kategori tidak ditemukan.', 404);
        }

        return Storage::disk('public')->response(
            $category->image_path,
            null,
            ['Cache-Control' => 'public, max-age=3600']
        );
    }

    public function services(Request $request): JsonResponse
    {
        $data = Service::bookable()
            ->withMin([
                'prices as starting_price' => fn($q) => $q->where('is_active', true)
                    ->whereHas('propertySize', fn($s) => $s->where('is_active', true)
                        ->whereHas('propertyType', fn($t) => $t->where('is_active', true))),
            ], 'price')
            ->when(
                $request->filled('category_id'),
                fn($q) => $q->where('category_id', $request->integer('category_id'))
            )
            ->orderBy('id')
            ->get();

        return ApiResponse::success(
            $data->map(fn($service) => (new ServiceResource($service))->resolve())->all()
        );
    }

    public function showService(int $id): JsonResponse
    {
        $service = Service::bookable()
            ->with([
                'addons' => fn($q) => $q->where('is_active', true)->orderBy('id'),
                'prices' => fn($q) => $q->where('is_active', true)
                    ->whereHas('propertySize', fn($s) => $s->where('is_active', true)
                        ->whereHas('propertyType', fn($t) => $t->where('is_active', true)))
                    ->orderBy('property_size_id'),
                'prices.propertySize.propertyType',
            ])
            ->find($id);

        if (!$service) {
            throw new ApiException('Jasa tidak ditemukan.', 404);
        }

        return ApiResponse::success((new ServiceResource($service))->resolve());
    }

    public function propertyTypes(): JsonResponse
    {
        $data = PropertyType::where('is_active', true)
            ->with(['sizes' => fn($q) => $q->where('is_active', true)->orderBy('id')])
            ->orderBy('id')
            ->get();

        return ApiResponse::success(
            $data->map(fn($t) => (new PropertyTypeResource($t))->resolve())->all()
        );
    }
}
