<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;

// Snapshot rincian layanan jasa dalam satu pesanan (1..3 jasa, CR-34).
class OrderServiceLine extends Model
{
    protected $table = 'order_services';

    public $timestamps = false;

    protected $fillable = [
        'order_id',
        'service_id',
        'service_name',
        'service_price',
        'duration_minutes',
    ];

    protected $casts = [
        'service_price' => 'integer',
        'duration_minutes' => 'integer',
    ];

    public function order(): BelongsTo
    {
        return $this->belongsTo(Order::class, 'order_id');
    }

    public function service(): BelongsTo
    {
        return $this->belongsTo(Service::class, 'service_id');
    }
}
