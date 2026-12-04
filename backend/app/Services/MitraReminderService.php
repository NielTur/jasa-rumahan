<?php

namespace App\Services;

use App\Exceptions\ApiException;
use App\Models\MitraNotification;
use App\Models\MitraProfile;
use App\Models\Order;
use App\Models\User;
use App\Support\OrderStatus;
use Carbon\Carbon;
use Illuminate\Support\Collection;

// CR-38: Pengingat jadwal otomatis (H-1 & Hari-H pukul 08:00 WIB) serta simulasi manual dari Panel Admin.
// Berjalan ganda lewat scheduler (mitra:send-schedule-reminders) dan lazy saat Mitra membaca notifikasi (B-15).
class MitraReminderService
{
    public const MANUAL_ALLOWED_STATUSES = [
        OrderStatus::CONFIRMED,
        OrderStatus::ON_THE_WAY,
        OrderStatus::ARRIVED,
        OrderStatus::IN_PROGRESS,
    ];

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

    /**
     * Buat notifikasi pengingat otomatis yang sudah jatuh tempo (idempoten per order_id + type).
     */
    public function dispatchDueReminders(?Carbon $now = null, ?int $onlyMitraId = null): int
    {
        $tz = (string) config('app.timezone', 'Asia/Jakarta');
        $nowWib = ($now ? $now->copy() : now())->timezone($tz);
        $tomorrowWib = $nowWib->copy()->addDay();

        $orders = Order::with(['orderServices', 'service'])
            ->where('order_status', OrderStatus::CONFIRMED)
            ->whereNotNull('mitra_id')
            ->whereNotNull('scheduled_at')
            ->when($onlyMitraId !== null, fn($q) => $q->where('mitra_id', $onlyMitraId))
            ->orderBy('id')
            ->get();

        $created = 0;

        foreach ($orders as $order) {
            $scheduledWib = $order->scheduled_at->copy()->timezone($tz);
            $serviceName = $order->displayServiceName();

            // 1. Pengingat H-1: jadwal berada tepat 1 hari kalender WIB setelah hari ini.
            if ($scheduledWib->isSameDay($tomorrowWib)) {
                $alreadySent = MitraNotification::where('order_id', $order->id)
                    ->where('type', MitraNotification::TYPE_H1)
                    ->exists();

                if (!$alreadySent) {
                    MitraNotification::create([
                        'mitra_id' => $order->mitra_id,
                        'order_id' => $order->id,
                        'type' => MitraNotification::TYPE_H1,
                        'title' => "Pengingat Jadwal Besok · #{$order->order_code}",
                        'body' => "Besok pukul {$scheduledWib->format('H:i')} WIB Anda memiliki jadwal {$serviceName} untuk {$order->customer_name}. Pastikan perlengkapan siap.",
                        'scheduled_for' => $order->scheduled_at,
                        'triggered_by' => MitraNotification::TRIGGER_SYSTEM,
                    ]);
                    $created++;
                }
            }

            // 2. Pengingat Hari-H: mulai pukul 08:00 WIB pada tanggal jadwal pesanan.
            if ($scheduledWib->isSameDay($nowWib) && $nowWib->hour >= 8) {
                $alreadySent = MitraNotification::where('order_id', $order->id)
                    ->where('type', MitraNotification::TYPE_TODAY)
                    ->exists();

                if (!$alreadySent) {
                    MitraNotification::create([
                        'mitra_id' => $order->mitra_id,
                        'order_id' => $order->id,
                        'type' => MitraNotification::TYPE_TODAY,
                        'title' => "Pengingat Jadwal Hari Ini · #{$order->order_code}",
                        'body' => "Hari ini pukul {$scheduledWib->format('H:i')} WIB Anda dijadwalkan mengerjakan {$serviceName} untuk {$order->customer_name}. Harap bersiap tepat waktu.",
                        'scheduled_for' => $order->scheduled_at,
                        'triggered_by' => MitraNotification::TRIGGER_SYSTEM,
                    ]);
                    $created++;
                }
            }
        }

        return $created;
    }

    /**
     * Simulasi pengingat manual oleh Admin untuk pengujian/demo. Boleh dipicu berulang kali.
     */
    public function sendManualReminder(Order $order, ?User $admin = null): MitraNotification
    {
        if ($order->mitra_id === null) {
            throw new ApiException(
                'Pesanan belum memiliki mitra yang ditetapkan sehingga pengingat tidak dapat dikirim.',
                409
            );
        }

        if (!in_array($order->order_status, self::MANUAL_ALLOWED_STATUSES, true)) {
            throw new ApiException(
                'Pengingat hanya dapat dikirim untuk pesanan berstatus dikonfirmasi hingga sedang dikerjakan.',
                409
            );
        }

        $order->loadMissing(['orderServices', 'service']);
        $tz = (string) config('app.timezone', 'Asia/Jakarta');
        $jadwalTeks = $order->scheduled_at
            ? $this->formatWibDateTime($order->scheduled_at->copy()->timezone($tz))
            : '-';
        $serviceName = $order->displayServiceName();
        $adminTag = $admin ? "Simulasi pengingat dari Admin ({$admin->full_name})." : 'Simulasi pengingat dari Admin.';

        return MitraNotification::create([
            'mitra_id' => $order->mitra_id,
            'order_id' => $order->id,
            'type' => MitraNotification::TYPE_MANUAL,
            'title' => "Pengingat Jadwal · #{$order->order_code}",
            'body' => "Jadwal {$jadwalTeks}: layanan {$serviceName} untuk {$order->customer_name}. {$adminTag}",
            'scheduled_for' => $order->scheduled_at,
            'triggered_by' => MitraNotification::TRIGGER_ADMIN,
        ]);
    }

    /**
     * Ambil daftar notifikasi terbaru untuk Mitra (menjalankan lazy dispatch H-1 / Hari-H terlebih dahulu).
     *
     * @return array{unread_count: int, items: Collection<int, MitraNotification>}
     */
    public function listForMitra(MitraProfile $mitra, int $limit = 30): array
    {
        $this->dispatchDueReminders(null, $mitra->id);

        $unreadCount = MitraNotification::where('mitra_id', $mitra->id)
            ->whereNull('read_at')
            ->count();

        $items = MitraNotification::with('order:id,order_code')
            ->where('mitra_id', $mitra->id)
            ->orderByDesc('id')
            ->limit($limit)
            ->get();

        return [
            'unread_count' => $unreadCount,
            'items' => $items,
        ];
    }

    /**
     * Tandai satu notifikasi milik Mitra telah dibaca.
     *
     * @return array{id: int, read_at: string, is_read: bool, unread_count: int}
     */
    public function markAsRead(MitraProfile $mitra, int $notificationId): array
    {
        $notification = MitraNotification::where('id', $notificationId)
            ->where('mitra_id', $mitra->id)
            ->first();

        if (!$notification) {
            throw new ApiException('Notifikasi tidak ditemukan.', 404);
        }

        if ($notification->read_at === null) {
            $notification->read_at = now();
            $notification->save();
        }

        $tz = (string) config('app.timezone', 'Asia/Jakarta');
        $unreadCount = MitraNotification::where('mitra_id', $mitra->id)
            ->whereNull('read_at')
            ->count();

        return [
            'id' => (int) $notification->id,
            'read_at' => $notification->read_at->copy()->timezone($tz)->toIso8601String(),
            'is_read' => true,
            'unread_count' => $unreadCount,
        ];
    }

    /**
     * Tandai seluruh notifikasi belum dibaca milik Mitra telah dibaca.
     *
     * @return array{updated_count: int, unread_count: int}
     */
    public function markAllAsRead(MitraProfile $mitra): array
    {
        $updated = MitraNotification::where('mitra_id', $mitra->id)
            ->whereNull('read_at')
            ->update(['read_at' => now()]);

        return [
            'updated_count' => (int) $updated,
            'unread_count' => 0,
        ];
    }

    private function formatWibDateTime(Carbon $wib): string
    {
        $bulan = self::BULAN_ID[(int) $wib->format('n')] ?? $wib->format('M');

        return $wib->format('d') . ' ' . $bulan . ' ' . $wib->format('Y, H:i') . ' WIB';
    }
}
