<?php

namespace App\Services;

use App\Models\MitraProfile;
use App\Models\Service;
use App\Support\OrderStatus;
use Carbon\Carbon;
use Illuminate\Support\Collection;

// Slot waktu (D-02) dan pencarian mitra yang eligible untuk satu slot.
// Dipakai /slots, POST /orders, dan nanti matching + accept (P2b/P3).
class SchedulingService
{
    /** @return array<int, array{start:string, end:string, available:bool}> */
    public function slotsFor(Service $service, Carbon $date): array
    {
        $result = [];

        foreach (config('marketplace.slots') as $slot) {
            [$start, $end] = $this->slotWindow($date, $slot);

            // available = cukup jauh dari sekarang DAN ada minimal 1 mitra eligible
            $available = $this->isFarEnough($start)
                && $this->eligibleMitraIds($service, $start, $end)->isNotEmpty();

            $result[] = [
                'start' => $start->toIso8601String(),
                'end' => $end->toIso8601String(),
                'available' => $available,
            ];
        }

        return $result;
    }

    // CR-23: Waktu kedatangan fleksibel dalam jam operasional 08:00 s/d 20:00 WIB.
    // Pengerjaan harus mulai >= 08:00 dan selesai <= 20:00 WIB. null = di luar jam operasional.
    /** @return array{0: Carbon, 1: Carbon}|null */
    public function findSlot(Carbon $scheduledAt, int $durationMinutes = 120): ?array
    {
        $local = $scheduledAt->copy()->setTimezone(config('app.timezone'))->setSecond(0);
        $day = $local->copy()->startOfDay();

        $open = $day->copy()->setTime(8, 0);
        $close = $day->copy()->setTime(20, 0);
        $end = $local->copy()->addMinutes(max($durationMinutes, 30));

        if ($local->lt($open) || $end->gt($close)) {
            return null;
        }

        return [$local, $end];
    }

    // D-03: slot harus mulai minimal MIN_LEAD_MINUTES dari sekarang
    public function isFarEnough(Carbon $start): bool
    {
        $minimum = Carbon::now(config('app.timezone'))->addMinutes(config('marketplace.min_lead_minutes'));

        return $start->gte($minimum);
    }

    /**
     * ID mitra yang boleh ditawari order ini (docs desain 9.3 + CR-34 multi-jasa):
     * approved, tersedia, akun aktif, menyediakan SELURUH jasa yang dipilih (aktif),
     * jadwal harian mencakup slot, dan tidak bentrok dengan order aktif lain.
     *
     * @param  Service|array<int>  $serviceOrIds
     */
    public function eligibleMitraIds(
        Service|array $serviceOrIds,
        Carbon $start,
        Carbon $end,
        ?int $durationMinutes = null
    ): Collection {
        $serviceIds = $serviceOrIds instanceof Service
            ? [$serviceOrIds->id]
            : array_values(array_unique(array_map('intval', $serviceOrIds)));

        $duration = $durationMinutes
            ?? ($serviceOrIds instanceof Service ? ($serviceOrIds->duration_minutes ?? 120) : 120);

        $dayOfWeek = $start->dayOfWeek; // Carbon: 0 = Minggu ... 6 = Sabtu (D-09)
        $jobEnd = $start->copy()->addMinutes($duration);

        $query = MitraProfile::query()
            ->where('verification_status', 'approved')
            ->where('is_available', true)
            ->whereHas('user', fn($q) => $q->where('account_status', 'active'));

        foreach ($serviceIds as $sid) {
            $query->whereHas('services', fn($q) => $q
                ->where('services.id', $sid)
                ->where('mitra_services.status', 'active'));
        }

        return $query
            ->whereHas('availabilities', fn($q) => $q
                ->where('day_of_week', $dayOfWeek)
                ->where('is_active', true)
                ->where('start_time', '<=', $start->format('H:i:s'))
                ->where('end_time', '>=', $end->format('H:i:s')))
            // Bentrok = jendela order lain beririsan dengan jendela order ini
            ->whereDoesntHave('orders', fn($q) => $q
                ->whereIn('order_status', OrderStatus::SCHEDULE_BLOCKING)
                ->where('scheduled_at', '<', $jobEnd->format('Y-m-d H:i:s'))
                ->whereRaw(
                    'DATE_ADD(scheduled_at, INTERVAL COALESCE(duration_minutes, 120) MINUTE) > ?',
                    [$start->format('Y-m-d H:i:s')]
                ))
            ->pluck('id');
    }

    /** @return array{0: Carbon, 1: Carbon} */
    private function slotWindow(Carbon $day, array $slot): array
    {
        return [
            $day->copy()->setTimeFromTimeString($slot['start']),
            $day->copy()->setTimeFromTimeString($slot['end']),
        ];
    }
}