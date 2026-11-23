<?php

namespace Tests\Feature\Payment;

use App\Models\Order;
use App\Models\OrderMitraAttempt;
use App\Models\OrderStatusHistory;
use App\Models\Payment;
use App\Services\MatchingService;
use App\Services\MidtransGateway;
use App\Support\OrderStatus;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Mockery;
use Tests\Concerns\BuildsMitraFixtures;
use Tests\TestCase;

// Tes D-25: pembayaran Midtrans harus lunas SEBELUM pencarian mitra dimulai.
// Alur: waiting_payment -> (webhook paid) -> searching_mitra -> (mitra accept) -> confirmed.
class PaymentBeforeMatchingTest extends TestCase
{
    use RefreshDatabase;
    use BuildsMitraFixtures;

    protected function setUp(): void
    {
        parent::setUp();
        $this->seedFixtures();
        config([
            'marketplace.midtrans.server_key' => 'SB-Mid-server-test',
            'marketplace.midtrans.is_production' => false,
        ]);
    }

    // ---------- helper ----------

    private function orderMenungguBayar(): Order
    {
        $order = $this->makeOrder(null, OrderStatus::WAITING_PAYMENT);
        OrderStatusHistory::create([
            'order_id' => $order->id,
            'old_status' => OrderStatus::PENDING,
            'new_status' => OrderStatus::WAITING_PAYMENT,
            'note' => 'Menunggu pembayaran.',
        ]);

        return $order;
    }

    private function paymentPending(Order $order): Payment
    {
        return Payment::create([
            'order_id' => $order->id,
            'gateway' => 'midtrans',
            'gateway_order_id' => $order->order_code . '-1',
            'amount' => 150000,
            'payment_status' => 'pending',
        ]);
    }

    private function notifikasi(string $orderId, string $status = 'settlement', string $amount = '150000.00'): array
    {
        $payload = [
            'order_id' => $orderId,
            'status_code' => '200',
            'gross_amount' => $amount,
            'transaction_status' => $status,
            'fraud_status' => 'accept',
            'transaction_id' => 'MIDTRANS-TRX-1',
            'payment_type' => 'bank_transfer',
        ];
        $payload['signature_key'] = hash(
            'sha512',
            $payload['order_id'] . $payload['status_code'] . $payload['gross_amount'] . config('marketplace.midtrans.server_key')
        );

        return $payload;
    }

    private function jumlahAttempt(Order $order): int
    {
        return OrderMitraAttempt::where('order_id', $order->id)->count();
    }

    // ---------- belum dibayar ----------

    public function test_order_belum_dibayar_tidak_pernah_ditawarkan_ke_mitra(): void
    {
        $this->makeMitra('081300000011');
        $order = $this->orderMenungguBayar();
        $this->paymentPending($order);

        // Sekeras apa pun matching dipanggil, order tanpa payment paid tidak boleh dapat offer
        app(MatchingService::class)->advance($order);
        $this->artisan('orders:process-expired-offers')->assertExitCode(0);

        $this->assertSame(0, $this->jumlahAttempt($order));
        $this->assertSame(OrderStatus::WAITING_PAYMENT, $order->fresh()->order_status);
    }

    public function test_order_searching_mitra_tanpa_payment_paid_tidak_ditawarkan(): void
    {
        // Pagar kedua: walau status order sudah searching_mitra (data janggal / alur lama),
        // tanpa payment paid matching tidak jalan.
        $this->makeMitra('081300000011');
        $order = $this->makeOrder(); // searching_mitra, tanpa payment

        app(MatchingService::class)->advance($order);
        $this->artisan('orders:process-expired-offers')->assertExitCode(0);

        $this->assertSame(0, $this->jumlahAttempt($order));
        $this->assertSame(OrderStatus::SEARCHING_MITRA, $order->fresh()->order_status);
    }

    // ---------- webhook ----------

    public function test_webhook_settlement_valid_mengubah_payment_paid_dan_order_searching_mitra_lalu_menawarkan(): void
    {
        $a = $this->makeMitra('081300000011');
        $order = $this->orderMenungguBayar();
        $payment = $this->paymentPending($order);

        $this->postJson('/api/webhooks/midtrans', $this->notifikasi($payment->gateway_order_id))->assertOk();

        $payment = $payment->fresh();
        $this->assertSame('paid', $payment->payment_status);
        $this->assertNotNull($payment->paid_at);
        $this->assertSame(OrderStatus::SEARCHING_MITRA, $order->fresh()->order_status);
        $this->assertDatabaseHas('order_mitra_attempts', [
            'order_id' => $order->id,
            'mitra_id' => $a->id,
            'attempt_number' => 1,
            'status' => 'offered',
        ]);
        $this->assertDatabaseHas('order_status_histories', [
            'order_id' => $order->id,
            'old_status' => 'waiting_payment',
            'new_status' => 'searching_mitra',
            'changed_by_user_id' => null,
        ]);
    }

    public function test_webhook_duplikat_dan_notifikasi_pending_susulan_tidak_menjalankan_matching_ganda(): void
    {
        $this->makeMitra('081300000011');
        $this->makeMitra('081300000012');
        $order = $this->orderMenungguBayar();
        $payment = $this->paymentPending($order);
        $settlement = $this->notifikasi($payment->gateway_order_id);

        $this->postJson('/api/webhooks/midtrans', $settlement)->assertOk();
        $this->postJson('/api/webhooks/midtrans', $settlement)->assertOk();
        $this->postJson('/api/webhooks/midtrans', $this->notifikasi($payment->gateway_order_id, 'pending'))->assertOk();

        $this->assertSame('paid', $payment->fresh()->payment_status);       // tidak mundur
        $this->assertSame(OrderStatus::SEARCHING_MITRA, $order->fresh()->order_status);
        $this->assertSame(1, $this->jumlahAttempt($order));                   // tidak ada offer ganda
        $this->assertSame(1, $order->statusHistories()->where('new_status', 'searching_mitra')->count());
    }

    public function test_webhook_signature_salah_atau_nominal_beda_tidak_memulai_matching(): void
    {
        $this->makeMitra('081300000011');
        $order = $this->orderMenungguBayar();
        $payment = $this->paymentPending($order);

        $salah = $this->notifikasi($payment->gateway_order_id);
        $salah['signature_key'] = 'palsu';
        $this->postJson('/api/webhooks/midtrans', $salah)->assertUnauthorized();

        $this->postJson('/api/webhooks/midtrans', $this->notifikasi($payment->gateway_order_id, 'settlement', '1.00'))->assertOk();

        $this->assertSame('pending', $payment->fresh()->payment_status);
        $this->assertSame(OrderStatus::WAITING_PAYMENT, $order->fresh()->order_status);
        $this->assertSame(0, $this->jumlahAttempt($order));
    }

    public function test_webhook_gagal_atau_expire_tidak_memulai_matching(): void
    {
        $this->makeMitra('081300000011');
        $order = $this->orderMenungguBayar();
        $payment = $this->paymentPending($order);

        $this->postJson('/api/webhooks/midtrans', $this->notifikasi($payment->gateway_order_id, 'deny'))->assertOk();

        $this->assertSame('failed', $payment->fresh()->payment_status);
        $this->assertSame(OrderStatus::WAITING_PAYMENT, $order->fresh()->order_status);
        $this->assertSame(0, $this->jumlahAttempt($order));
    }

    public function test_bayar_telat_setelah_order_dibatalkan_tidak_menghidupkan_order_dan_jadi_refund_pending(): void
    {
        // D-27: order sudah cancelled (misalnya batas bayar habis), lalu settlement baru masuk
        $this->makeMitra('081300000011');
        $order = $this->makeOrder(null, OrderStatus::CANCELLED);
        $payment = $this->paymentPending($order);

        $this->postJson('/api/webhooks/midtrans', $this->notifikasi($payment->gateway_order_id))->assertOk();

        $payment = $payment->fresh();
        $this->assertSame('refund_pending', $payment->payment_status);
        $this->assertSame(150000, $payment->refund_amount);
        $this->assertSame(OrderStatus::CANCELLED, $order->fresh()->order_status);
        $this->assertSame(0, $this->jumlahAttempt($order));
    }

    // ---------- fallback Status API ----------

    public function test_status_api_settlement_lewat_get_payment_juga_memulai_matching_sekali(): void
    {
        $a = $this->makeMitra('081300000011');
        $order = $this->orderMenungguBayar();
        $payment = $this->paymentPending($order);

        $gateway = Mockery::mock(MidtransGateway::class);
        $gateway->shouldReceive('fetchTransactionStatus')
            ->once()
            ->with($payment->gateway_order_id)
            ->andReturn((object) [
                'order_id' => $payment->gateway_order_id,
                'status_code' => '200',
                'gross_amount' => '150000.00',
                'transaction_status' => 'settlement',
                'fraud_status' => 'accept',
                'transaction_id' => 'MIDTRANS-TRX-2',
                'payment_type' => 'bank_transfer',
            ]);
        $this->app->instance(MidtransGateway::class, $gateway);

        $this->getJson("/api/orders/{$order->order_code}/payment?phone=" . $order->customer_phone)
            ->assertOk()
            ->assertJsonPath('data.order_status', 'searching_mitra')
            ->assertJsonPath('data.tracking_stage', 'searching')
            ->assertJsonPath('data.payment.payment_status', 'paid');

        $this->assertSame(1, $this->jumlahAttempt($order));
        $this->assertDatabaseHas('order_mitra_attempts', ['order_id' => $order->id, 'mitra_id' => $a->id]);
    }

    // ---------- buat transaksi (D-28) ----------

    public function test_buat_transaksi_ditolak_409_kalau_slot_sudah_tidak_punya_mitra_eligible(): void
    {
        // Tidak ada mitra sama sekali
        $order = $this->orderMenungguBayar();

        $gateway = Mockery::mock(MidtransGateway::class);
        $gateway->shouldNotReceive('createSnapTransaction');
        $this->app->instance(MidtransGateway::class, $gateway);

        $this->postJson("/api/orders/{$order->order_code}/payments", ['phone' => $order->customer_phone])
            ->assertStatus(409);

        $this->assertDatabaseCount('payments', 0);
        $this->assertSame(OrderStatus::WAITING_PAYMENT, $order->fresh()->order_status);
    }

    // ---------- scheduler: jaring pengaman ----------

    public function test_scheduler_menjemput_order_searching_mitra_sudah_dibayar_yang_belum_punya_offer(): void
    {
        // Misalnya proses mati tepat setelah webhook commit dan sebelum offer pertama dibuat
        $a = $this->makeMitra('081300000011');
        $order = $this->makeOrder(); // searching_mitra
        $this->makePaidPayment($order);
        $this->assertSame(0, $this->jumlahAttempt($order));

        $this->artisan('orders:process-expired-offers')->assertExitCode(0);

        $this->assertDatabaseHas('order_mitra_attempts', [
            'order_id' => $order->id,
            'mitra_id' => $a->id,
            'attempt_number' => 1,
            'status' => 'offered',
        ]);
    }

    // ---------- tidak ada mitra setelah bayar (D-26) ----------

    public function test_tidak_ada_mitra_eligible_setelah_bayar_membatalkan_order_dan_refund_pending(): void
    {
        // Tidak ada mitra: begitu webhook paid memicu matching, order langsung dibatalkan + refund penuh
        $order = $this->orderMenungguBayar();
        $payment = $this->paymentPending($order);

        $this->postJson('/api/webhooks/midtrans', $this->notifikasi($payment->gateway_order_id))->assertOk();

        $order = $order->fresh();
        $this->assertSame(OrderStatus::CANCELLED, $order->order_status);
        $this->assertSame('system', $order->cancelled_by);
        $payment = $payment->fresh();
        $this->assertSame('refund_pending', $payment->payment_status);
        $this->assertSame(150000, $payment->refund_amount);
    }

    // ---------- alur lengkap ----------

    public function test_alur_lengkap_bayar_lalu_mitra_accept_lalu_berangkat(): void
    {
        $a = $this->makeMitra('081300000011');
        $order = $this->orderMenungguBayar();
        $payment = $this->paymentPending($order);

        // 1. Mitra belum melihat apa pun sebelum dibayar
        $this->loginSebagai($a);
        $this->getJson('/api/mitra/offers')->assertOk()->assertJsonCount(0, 'data');

        // 2. Webhook paid -> offer muncul
        $this->postJson('/api/webhooks/midtrans', $this->notifikasi($payment->gateway_order_id))->assertOk();
        $attemptId = $this->getJson('/api/mitra/offers')
            ->assertOk()
            ->assertJsonCount(1, 'data')
            ->json('data.0.attempt_id');

        // 3. Accept -> confirmed (tidak ada lagi tahap bayar setelah accept)
        $this->postJson("/api/mitra/offers/{$attemptId}/accept")
            ->assertOk()
            ->assertJsonPath('data.order_status', 'confirmed')
            ->assertJsonPath('data.payment.payment_status', 'paid');

        // 4. Berangkat boleh karena payment paid
        $this->postJson("/api/mitra/orders/{$order->order_code}/depart")
            ->assertOk()
            ->assertJsonPath('data.order_status', 'on_the_way');
    }
}
