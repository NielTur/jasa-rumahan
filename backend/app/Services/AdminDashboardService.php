<?php

namespace App\Services;

use App\Models\MitraProfile;
use App\Models\Order;
use App\Models\Payment;
use App\Support\OrderStatus;
use App\Support\PaymentStatus;
use Illuminate\Support\Facades\DB;

// Angka ringkasan & data grafik untuk dashboard admin. Controller tipis, semua hitungan di sini (B-1).
class AdminDashboardService
{
    private const BULAN_ID = [
        1 => 'Jan',
        2 => 'Feb',
        3 => 'Mar',
        4 => 'Apr',
        5 => 'Mei',
        6 => 'Jun',
        7 => 'Jul',
        8 => 'Agu',
        9 => 'Sep',
        10 => 'Okt',
        11 => 'Nov',
        12 => 'Des',
    ];

    public function summary(): array
    {
        $tz = (string) config('app.timezone', 'Asia/Jakarta');
        $now = now($tz);

        $perStatus = Order::selectRaw('order_status, COUNT(*) as total')
            ->groupBy('order_status')
            ->pluck('total', 'order_status');

        // Semua status tetap dihitung berurutan untuk kompatibilitas laporan & pengujian.
        $statusCounts = [];
        foreach (array_keys(OrderStatus::TRANSITIONS) as $status) {
            $statusCounts[] = [
                'status' => $status,
                'label' => OrderStatus::label($status),
                'total' => (int) $perStatus->get($status, 0),
            ];
        }

        // "Sedang berjalan" = belum selesai dan belum batal
        $aktif = array_merge([OrderStatus::PENDING, OrderStatus::SEARCHING_MITRA], OrderStatus::SCHEDULE_BLOCKING);
        $aktifTotal = (int) collect($aktif)->sum(fn($s) => (int) $perStatus->get($s, 0));
        $selesaiTotal = (int) $perStatus->get(OrderStatus::COMPLETED, 0);

        $awalHari = $now->copy()->startOfDay();
        $akhirHari = $now->copy()->endOfDay();

        $todayOrders = Order::whereBetween('created_at', [$awalHari, $akhirHari])->count();
        $scheduledToday = Order::whereBetween('scheduled_at', [$awalHari, $akhirHari])
            ->where('order_status', '!=', OrderStatus::CANCELLED)
            ->count();

        $appRevenue = (int) Payment::where('payment_status', PaymentStatus::PAID)->sum('amount');
        $totalMitra = MitraProfile::count();
        $verifiedMitra = MitraProfile::where('verification_status', 'approved')->count();

        return [
            'total_orders' => (int) $perStatus->sum(),
            'completed_orders' => $selesaiTotal,
            'active_orders' => $aktifTotal,
            'today_orders' => $todayOrders,
            'created_today' => $todayOrders,
            'scheduled_today' => $scheduledToday,
            'app_revenue' => $appRevenue,
            'total_mitra' => $totalMitra,
            'verified_mitra' => $verifiedMitra,
            'status_counts' => $statusCounts,
            // Tetap dipertahankan untuk pemantauan refund & mitra pending
            'refund_pending_count' => Payment::where('payment_status', PaymentStatus::REFUND_PENDING)->count(),
            'refund_pending_amount' => (int) Payment::where('payment_status', PaymentStatus::REFUND_PENDING)->sum('refund_amount'),
            'mitra_pending' => MitraProfile::where('verification_status', 'pending')->count(),
            // Data 3 grafik dashboard
            'daily_orders' => $this->dailySeries($now, 14, $tz),
            'monthly_orders' => $this->monthlySeries($now, 12, $tz),
            'category_breakdown' => $this->categoryBreakdown(),
        ];
    }

    // Grafik 1 (Bar Chart): pesanan & penghasilan harian selama N hari terakhir.
    private function dailySeries(\Carbon\CarbonInterface $now, int $days, string $tz): array
    {
        $start = $now->copy()->startOfDay()->subDays($days - 1);
        $end = $now->copy()->endOfDay();

        $orderBuckets = [];
        Order::whereBetween('created_at', [$start, $end])
            ->get(['id', 'created_at'])
            ->each(function (Order $order) use (&$orderBuckets, $tz) {
                $key = $order->created_at->timezone($tz)->format('Y-m-d');
                $orderBuckets[$key] = ($orderBuckets[$key] ?? 0) + 1;
            });

        $revenueBuckets = [];
        Payment::where('payment_status', PaymentStatus::PAID)
            ->where(function ($q) use ($start, $end) {
                $q->whereBetween('paid_at', [$start, $end])
                    ->orWhere(fn($x) => $x->whereNull('paid_at')->whereBetween('created_at', [$start, $end]));
            })
            ->get(['amount', 'paid_at', 'created_at'])
            ->each(function (Payment $payment) use (&$revenueBuckets, $tz) {
                $ts = $payment->paid_at ?? $payment->created_at;
                $key = $ts->timezone($tz)->format('Y-m-d');
                $revenueBuckets[$key] = ($revenueBuckets[$key] ?? 0) + (int) $payment->amount;
            });

        $series = [];
        for ($i = 0; $i < $days; $i++) {
            $day = $start->copy()->addDays($i);
            $key = $day->format('Y-m-d');
            $series[] = [
                'date' => $key,
                'date_full' => $day->format('d/m/Y'),
                'label' => $day->format('d/m'),
                'orders' => (int) ($orderBuckets[$key] ?? 0),
                'revenue' => (int) ($revenueBuckets[$key] ?? 0),
            ];
        }

        return $series;
    }

    // Grafik 2 (Line Chart): tren pesanan & penghasilan per bulan selama N bulan terakhir.
    private function monthlySeries(\Carbon\CarbonInterface $now, int $months, string $tz): array
    {
        $start = $now->copy()->startOfMonth()->subMonths($months - 1);
        $end = $now->copy()->endOfMonth();

        $orderBuckets = [];
        Order::whereBetween('created_at', [$start, $end])
            ->get(['id', 'created_at'])
            ->each(function (Order $order) use (&$orderBuckets, $tz) {
                $key = $order->created_at->timezone($tz)->format('Y-m');
                $orderBuckets[$key] = ($orderBuckets[$key] ?? 0) + 1;
            });

        $revenueBuckets = [];
        Payment::where('payment_status', PaymentStatus::PAID)
            ->where(function ($q) use ($start, $end) {
                $q->whereBetween('paid_at', [$start, $end])
                    ->orWhere(fn($x) => $x->whereNull('paid_at')->whereBetween('created_at', [$start, $end]));
            })
            ->get(['amount', 'paid_at', 'created_at'])
            ->each(function (Payment $payment) use (&$revenueBuckets, $tz) {
                $ts = $payment->paid_at ?? $payment->created_at;
                $key = $ts->timezone($tz)->format('Y-m');
                $revenueBuckets[$key] = ($revenueBuckets[$key] ?? 0) + (int) $payment->amount;
            });

        $series = [];
        for ($i = 0; $i < $months; $i++) {
            $monthDate = $start->copy()->addMonths($i);
            $key = $monthDate->format('Y-m');
            $bulanNama = self::BULAN_ID[(int) $monthDate->format('n')] ?? $monthDate->format('M');

            $series[] = [
                'month' => $key,
                'label' => $bulanNama . ' ' . $monthDate->format('y'),
                'orders' => (int) ($orderBuckets[$key] ?? 0),
                'revenue' => (int) ($revenueBuckets[$key] ?? 0),
            ];
        }

        return $series;
    }

    // Grafik 3 (Pie / Doughnut Chart): proporsi pesanan per kategori jasa.
    private function categoryBreakdown(): array
    {
        $rows = DB::table('orders')
            ->join('services', 'orders.service_id', '=', 'services.id')
            ->join('service_categories', 'services.category_id', '=', 'service_categories.id')
            ->selectRaw('service_categories.id as category_id, service_categories.category_name as label, COUNT(orders.id) as total')
            ->groupBy('service_categories.id', 'service_categories.category_name')
            ->orderByDesc('total')
            ->get();

        $grandTotal = (int) $rows->sum('total');

        return $rows->map(function ($row) use ($grandTotal) {
            $count = (int) $row->total;
            $pct = $grandTotal > 0 ? round(($count / $grandTotal) * 100, 1) : 0.0;

            return [
                'category_id' => (int) $row->category_id,
                'label' => (string) $row->label,
                'total' => $count,
                'percentage' => $pct,
            ];
        })->values()->all();
    }
}
