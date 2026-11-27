@php
    $warnaBayar = [
        'pending' => 'neutral',
        'paid' => 'success',
        'failed' => 'danger',
        'expired' => 'neutral',
        'refund_pending' => 'warning',
        'refunded' => 'info',
        'refund_failed' => 'danger',
    ];
@endphp
<span class="hc-badge hc-badge-{{ $warnaBayar[$status] ?? 'neutral' }}">{{ \App\Support\PaymentStatus::label($status) }}</span>
