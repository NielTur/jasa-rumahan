<?php

namespace App\Console;

use Illuminate\Console\Scheduling\Schedule;
use Illuminate\Foundation\Console\Kernel as ConsoleKernel;

class Kernel extends ConsoleKernel
{
    // Jalankan scheduler dengan: php artisan schedule:work
    protected function schedule(Schedule $schedule): void
    {
        $schedule->command('orders:process-expired-offers')->everyMinute();
        $schedule->command('payments:expire-pending')->everyMinute();
        $schedule->command('orders:auto-complete')->hourly();
        $schedule->command('mitra:send-schedule-reminders')->everyFifteenMinutes();
    }
    protected function commands(): void
    {
        $this->load(__DIR__ . '/Commands');

        require base_path('routes/console.php');
    }
}