<?php

namespace App\Services;

use App\Exceptions\ApiException;
use App\Models\Order;
use App\Models\Rating;
use App\Models\User;
use App\Support\OrderStatus;
use Illuminate\Support\Facades\DB;

// Layanan rating bintang mitra berbasis agregat SQL nyata (tanpa data dummy).
class RatingService
{
    /**
     * Hitung rata-rata rating & jumlah ulasan untuk satu mitra.
     *
     * @return array{average_rating: float|null, total_reviews: int}
     */
    public function summaryForMitra(int $mitraId): array
    {
        $map = $this->summaryForMitraIds([$mitraId]);

        return $map[$mitraId] ?? [
            'average_rating' => null,
            'total_reviews' => 0,
        ];
    }

    /**
     * Agregasi rating banyak mitra sekaligus dalam satu query SQL (cegah N+1):
     * SELECT mitra_id, ROUND(AVG(rating), 1) AS average_rating, COUNT(*) AS total_reviews
     * FROM ratings GROUP BY mitra_id
     *
     * @param  array<int>  $mitraIds
     * @return array<int, array{average_rating: float|null, total_reviews: int}>
     */
    public function summaryForMitraIds(array $mitraIds): array
    {
        $ids = array_values(array_unique(array_filter(array_map('intval', $mitraIds), fn($id) => $id > 0)));
        if (empty($ids)) {
            return [];
        }

        $result = [];
        foreach ($ids as $id) {
            $result[$id] = [
                'average_rating' => null,
                'total_reviews' => 0,
            ];
        }

        $rows = DB::table('ratings')
            ->selectRaw('mitra_id, ROUND(AVG(rating), 1) AS average_rating, COUNT(*) AS total_reviews')
            ->whereIn('mitra_id', $ids)
            ->groupBy('mitra_id')
            ->get();

        foreach ($rows as $row) {
            $total = (int) $row->total_reviews;
            $result[(int) $row->mitra_id] = [
                'average_rating' => $total > 0 ? (float) $row->average_rating : null,
                'total_reviews' => $total,
            ];
        }

        return $result;
    }

    /**
     * Simpan rating customer untuk pesanan yang sudah completed (1 pesanan = maksimal 1 rating).
     */
    public function rateOrder(Order $order, ?User $customer, int $rating, ?string $review = null): Order
    {
        return DB::transaction(function () use ($order, $customer, $rating, $review) {
            $locked = Order::whereKey($order->id)->lockForUpdate()->firstOrFail();

            if ($locked->order_status !== OrderStatus::COMPLETED || $locked->mitra_id === null) {
                throw new ApiException(
                    'Rating hanya dapat diberikan setelah pesanan selesai dikerjakan oleh mitra.',
                    409
                );
            }

            if ($locked->rating()->exists()) {
                throw new ApiException('Pesanan ini sudah pernah diberi rating.', 409);
            }

            $cleanReview = $review !== null ? trim($review) : null;
            if ($cleanReview === '') {
                $cleanReview = null;
            }

            Rating::create([
                'order_id' => $locked->id,
                'mitra_id' => $locked->mitra_id,
                'customer_id' => ($customer && $customer->role === 'customer')
                    ? $customer->id
                    : $locked->customer_id,
                'rating' => $rating,
                'review' => $cleanReview,
            ]);

            return $locked->fresh([
                'service',
                'propertySize',
                'addons',
                'mitra.user',
                'payments',
                'rating',
            ]);
        });
    }
}
