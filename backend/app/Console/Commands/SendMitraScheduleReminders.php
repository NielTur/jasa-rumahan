<?php

namespace App\Console\Commands;

use App\Services\MitraReminderService;
use Illuminate\Console\Command;

class SendMitraScheduleReminders extends Command
{
    protected $signature = 'mitra:send-schedule-reminders';

    protected $description = 'Kirim notifikasi pengingat jadwal otomatis (H-1 dan Hari-H pukul 08:00 WIB) untuk Mitra';

    public function handle(MitraReminderService $reminders): int
    {
        $count = $reminders->dispatchDueReminders();
        $this->info("Pengingat jadwal dikirim: {$count}");

        return self::SUCCESS;
    }
}
