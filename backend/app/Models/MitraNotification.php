<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;

// Notifikasi pengingat jadwal pekerjaan untuk Mitra (otomatis H-1, Hari-H 08:00 WIB, atau simulasi Admin).
class MitraNotification extends Model
{
    public const TYPE_H1 = 'schedule_reminder_h1';
    public const TYPE_TODAY = 'schedule_reminder_today';
    public const TYPE_MANUAL = 'schedule_reminder_manual';

    public const TRIGGER_SYSTEM = 'system';
    public const TRIGGER_ADMIN = 'admin';

    protected $fillable = [
        'mitra_id',
        'order_id',
        'type',
        'title',
        'body',
        'scheduled_for',
        'triggered_by',
        'read_at',
    ];

    protected $casts = [
        'scheduled_for' => 'datetime',
        'read_at' => 'datetime',
    ];

    public function mitra(): BelongsTo
    {
        return $this->belongsTo(MitraProfile::class, 'mitra_id');
    }

    public function order(): BelongsTo
    {
        return $this->belongsTo(Order::class, 'order_id');
    }
}
