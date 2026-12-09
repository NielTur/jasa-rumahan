<?php

namespace Tests\Feature\Auth;

use App\Models\Order;
use App\Models\OrderStatusHistory;
use App\Models\Rating;
use App\Models\User;
use App\Services\MidtransGateway;
use App\Support\OrderStatus;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Http\UploadedFile;
use Illuminate\Support\Facades\Hash;
use Illuminate\Support\Facades\Storage;
use Mockery;
use Tests\Concerns\BuildsMitraFixtures;
use Tests\TestCase;

// Tes Opsi 1: klaim otomatis pesanan guest saat customer register/login
// serta kontrak akses pesanan guest beda nomor saat sudah login.
class GuestOrderClaimTest extends TestCase
{
    use RefreshDatabase;
    use BuildsMitraFixtures;

    protected function setUp(): void
    {
        parent::setUp();
        $this->seedFixtures();
    }

    private function dataRegisterCustomer(string $phone, array $override = []): array
    {
        return array_merge([
            'full_name' => 'Customer Klaim',
            'phone' => $phone,
            'password' => 'rahasia123',
            'password_confirmation' => 'rahasia123',
            'address' => [
                'label' => 'Rumah',
                'province' => 'Jawa Barat',
                'city' => 'Bekasi',
                'full_address' => 'Jl. Klaim No. 1, Bekasi',
            ],
        ], $override);
    }

    private function buatCustomer(string $phone, string $status = 'active'): User
    {
        return User::create([
            'full_name' => 'Customer ' . $phone,
            'phone' => $phone,
            'password' => Hash::make('rahasia123'),
            'role' => 'customer',
            'account_status' => $status,
        ]);
    }

    private function payloadOrderGuest(string $phone, int $jamBesok = 10): array
    {
        return [
            'service_id' => $this->service->id,
            'property_size_id' => $this->size->id,
            'scheduled_at' => $this->jadwalBesok()->copy()->setTime($jamBesok, 0)->toIso8601String(),
            'customer_name' => 'Budi Tamu',
            'customer_phone' => $phone,
            'service_address' => 'Jl. Tamu No. 10, Bekasi',
        ];
    }

    private function fakePng(string $name = 'wajah-mitra.png'): UploadedFile
    {
        $png = base64_decode(
            'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk+M9QDwADhgGAWjR9awAAAABJRU5ErkJggg=='
        );

        return UploadedFile::fake()->createWithContent($name, $png);
    }

    public function test_guest_buat_pesanan_lalu_register_dengan_nomor_sama_mengklaim_order_dan_rating(): void
    {
        $mitra = $this->makeMitra('081300000011');

        // Guest membuat 2 pesanan dengan format nomor lokal (08) dan 62
        $resOrder1 = $this->postJson('/api/orders', $this->payloadOrderGuest('081355500001', 10))
            ->assertStatus(201);
        $resOrder2 = $this->postJson('/api/orders', $this->payloadOrderGuest('6281355500001', 14))
            ->assertStatus(201);

        $code1 = (string) $resOrder1->json('data.order_code');
        $code2 = (string) $resOrder2->json('data.order_code');

        $order1 = Order::where('order_code', $code1)->firstOrFail();
        $order2 = Order::where('order_code', $code2)->firstOrFail();
        $this->assertNull($order1->customer_id);
        $this->assertNull($order2->customer_id);

        // Pesanan tamu selesai yang sudah pernah diberi rating guest (customer_id NULL)
        $orderRated = $this->makeOrder($this->jadwalBesok()->copy()->setTime(16, 0), OrderStatus::COMPLETED, $mitra);
        $orderRated->update([
            'customer_id' => null,
            'customer_phone' => '081355500001',
            'completed_at' => now(),
        ]);

        $this->postJson("/api/orders/{$orderRated->order_code}/rating", [
            'phone' => '081355500001',
            'rating' => 5,
            'review' => 'Bersih dan rapi.',
        ])->assertStatus(201);

        $rating = Rating::where('order_id', $orderRated->id)->firstOrFail();
        $this->assertNull($rating->customer_id);

        // Register customer dengan format +62 untuk nomor yang sama
        $reg = $this->postJson('/api/auth/register/customer', $this->dataRegisterCustomer('+6281355500001'))
            ->assertStatus(201);

        $token = (string) $reg->json('data.token');
        $userId = (int) $reg->json('data.user.user_id');

        // Seluruh pesanan guest & rating-nya otomatis tertaut ke akun customer baru
        $this->assertSame($userId, $order1->fresh()->customer_id);
        $this->assertSame($userId, $order2->fresh()->customer_id);
        $this->assertSame($userId, $orderRated->fresh()->customer_id);
        $this->assertSame($userId, $rating->fresh()->customer_id);

        // Muncul di GET /api/customer/orders dan bisa dibuka via GET /api/orders/{code}
        $list = $this->withToken($token)
            ->getJson('/api/customer/orders')
            ->assertOk();

        $codes = collect($list->json('data'))->pluck('order_code')->all();
        $this->assertContains($code1, $codes);
        $this->assertContains($code2, $codes);
        $this->assertContains($orderRated->order_code, $codes);

        $this->withToken($token)
            ->getJson("/api/orders/{$code1}")
            ->assertOk()
            ->assertJsonPath('data.order_code', $code1);

        $this->withToken($token)
            ->getJson("/api/orders/{$code2}")
            ->assertOk()
            ->assertJsonPath('data.order_code', $code2);
    }

    public function test_guest_buat_pesanan_lalu_login_customer_nomor_sama_mengklaim_order_dan_rating(): void
    {
        $mitra = $this->makeMitra('081300000011');
        $customer = $this->buatCustomer('081355500002');

        // Guest (tanpa token) memesan memakai nomor yang sama dengan akun customer (format +62)
        $resOrder = $this->postJson('/api/orders', $this->payloadOrderGuest('+6281355500002', 10))
            ->assertStatus(201);
        $code = (string) $resOrder->json('data.order_code');
        $order = Order::where('order_code', $code)->firstOrFail();
        $this->assertNull($order->customer_id);

        // Pesanan tamu lain yang sudah selesai + punya rating tamu (customer_id NULL)
        $orderRated = $this->makeOrder($this->jadwalBesok()->copy()->setTime(14, 0), OrderStatus::COMPLETED, $mitra);
        $orderRated->update([
            'customer_id' => null,
            'customer_phone' => '081355500002',
            'completed_at' => now(),
        ]);
        $rating = Rating::create([
            'order_id' => $orderRated->id,
            'mitra_id' => $mitra->id,
            'customer_id' => null,
            'rating' => 4,
            'review' => 'Pelayanan cepat.',
        ]);

        // Customer login dengan format 62
        $login = $this->postJson('/api/auth/login', [
            'phone' => '6281355500002',
            'password' => 'rahasia123',
        ])->assertOk();

        $token = (string) $login->json('data.token');

        $this->assertSame($customer->id, $order->fresh()->customer_id);
        $this->assertSame($customer->id, $orderRated->fresh()->customer_id);
        $this->assertSame($customer->id, $rating->fresh()->customer_id);

        $list = $this->withToken($token)
            ->getJson('/api/customer/orders')
            ->assertOk();

        $codes = collect($list->json('data'))->pluck('order_code')->all();
        $this->assertContains($code, $codes);
        $this->assertContains($orderRated->order_code, $codes);

        $this->withToken($token)
            ->getJson("/api/orders/{$code}")
            ->assertOk()
            ->assertJsonPath('data.order_code', $code);
    }

    public function test_pesanan_guest_dengan_nomor_berbeda_tidak_diklaim_saat_register_maupun_login(): void
    {
        $mitra = $this->makeMitra('081300000011');
        $guestOrder = $this->makeOrder(null, OrderStatus::COMPLETED, $mitra);
        $guestOrder->update([
            'customer_id' => null,
            'customer_phone' => '081355500099',
            'completed_at' => now(),
        ]);
        $guestRating = Rating::create([
            'order_id' => $guestOrder->id,
            'mitra_id' => $mitra->id,
            'customer_id' => null,
            'rating' => 5,
            'review' => 'Mantap.',
        ]);

        // Register customer dengan nomor berbeda
        $reg = $this->postJson('/api/auth/register/customer', $this->dataRegisterCustomer('081355500003'))
            ->assertStatus(201);
        $regToken = (string) $reg->json('data.token');

        $this->assertNull($guestOrder->fresh()->customer_id);
        $this->assertNull($guestRating->fresh()->customer_id);

        $this->withToken($regToken)
            ->getJson('/api/customer/orders')
            ->assertOk()
            ->assertJsonCount(0, 'data');

        $this->withToken($regToken)
            ->getJson("/api/orders/{$guestOrder->order_code}")
            ->assertStatus(404);

        // Login ulang customer yang sama: pesanan nomor beda tetap tidak diklaim
        $this->app['auth']->forgetGuards();
        $login = $this->postJson('/api/auth/login', [
            'phone' => '081355500003',
            'password' => 'rahasia123',
        ])->assertOk();

        $this->assertNull($guestOrder->fresh()->customer_id);
        $this->assertNull($guestRating->fresh()->customer_id);

        $this->withToken((string) $login->json('data.token'))
            ->getJson('/api/customer/orders')
            ->assertOk()
            ->assertJsonCount(0, 'data');
    }

    public function test_pesanan_yang_sudah_dimiliki_customer_lain_tidak_pernah_ditimpa(): void
    {
        $mitra = $this->makeMitra('081300000011');
        $owner = $this->buatCustomer('081355500010');

        // Customer A memesan untuk nomor kontak 081355500020 (sudah punya customer_id = owner)
        $ownedOrder = $this->makeOrder(null, OrderStatus::COMPLETED, $mitra);
        $ownedOrder->update([
            'customer_id' => $owner->id,
            'customer_phone' => '081355500020',
            'completed_at' => now(),
        ]);
        $ownedRating = Rating::create([
            'order_id' => $ownedOrder->id,
            'mitra_id' => $mitra->id,
            'customer_id' => $owner->id,
            'rating' => 5,
            'review' => 'Bagus.',
        ]);

        // Order guest tanpa pemilik namun rating-nya sudah terisi customer_id tertentu tidak boleh menimpa rating itu
        $unclaimedWithRatedActor = $this->makeOrder($this->jadwalBesok()->copy()->setTime(14, 0), OrderStatus::COMPLETED, $mitra);
        $unclaimedWithRatedActor->update([
            'customer_id' => null,
            'customer_phone' => '081355500020',
            'completed_at' => now(),
        ]);
        $existingActorRating = Rating::create([
            'order_id' => $unclaimedWithRatedActor->id,
            'mitra_id' => $mitra->id,
            'customer_id' => $owner->id,
            'rating' => 4,
            'review' => 'Sudah ada aktor.',
        ]);

        // Customer B register dengan nomor 081355500020
        $reg = $this->postJson('/api/auth/register/customer', $this->dataRegisterCustomer('081355500020'))
            ->assertStatus(201);
        $customerBId = (int) $reg->json('data.user.user_id');

        $this->assertSame($owner->id, $ownedOrder->fresh()->customer_id);
        $this->assertSame($owner->id, $ownedRating->fresh()->customer_id);
        $this->assertSame($customerBId, $unclaimedWithRatedActor->fresh()->customer_id);
        $this->assertSame($owner->id, $existingActorRating->fresh()->customer_id);

        // Customer B login lagi: order milik owner tetap tidak pernah tertimpa
        $login = $this->postJson('/api/auth/login', [
            'phone' => '081355500020',
            'password' => 'rahasia123',
        ])->assertOk();

        $this->assertSame($owner->id, $ownedOrder->fresh()->customer_id);

        $codes = collect(
            $this->withToken((string) $login->json('data.token'))
                ->getJson('/api/customer/orders')
                ->assertOk()
                ->json('data')
        )->pluck('order_code')->all();

        $this->assertNotContains($ownedOrder->order_code, $codes);
        $this->assertContains($unclaimedWithRatedActor->order_code, $codes);
    }

    public function test_mitra_dan_login_gagal_tidak_pernah_mengklaim_pesanan_guest(): void
    {
        Storage::fake('public');

        $mitraLama = $this->makeMitra('081300000011');
        $guestOrderMitraPhone = $this->makeOrder(null, OrderStatus::COMPLETED, $mitraLama);
        $guestOrderMitraPhone->update([
            'customer_id' => null,
            'customer_phone' => '081355500030',
            'completed_at' => now(),
        ]);
        $guestRating = Rating::create([
            'order_id' => $guestOrderMitraPhone->id,
            'mitra_id' => $mitraLama->id,
            'customer_id' => null,
            'rating' => 5,
            'review' => 'Mantap.',
        ]);

        // Register & login sebagai mitra dengan nomor yang sama persis -> TIDAK boleh mengklaim order guest
        $this->post('/api/auth/register/mitra', [
            'full_name' => 'Mitra Sama Nomor',
            'phone' => '081355500030',
            'password' => 'rahasia123',
            'password_confirmation' => 'rahasia123',
            'service_area' => 'Bekasi',
            'profile_photo' => $this->fakePng(),
        ], ['Accept' => 'application/json'])->assertStatus(201);

        $this->assertNull($guestOrderMitraPhone->fresh()->customer_id);
        $this->assertNull($guestRating->fresh()->customer_id);

        $this->postJson('/api/auth/login', [
            'phone' => '081355500030',
            'password' => 'rahasia123',
        ])->assertOk()->assertJsonPath('data.user.role', 'mitra');

        $this->assertNull($guestOrderMitraPhone->fresh()->customer_id);
        $this->assertNull($guestRating->fresh()->customer_id);

        // Login customer gagal (password salah / suspended) juga tidak boleh mengklaim order guest
        $suspended = $this->buatCustomer('081355500031', 'suspended');
        $guestOrderBlocked = $this->makeOrder($this->jadwalBesok()->copy()->setTime(14, 0), OrderStatus::WAITING_PAYMENT);
        $guestOrderBlocked->update([
            'customer_id' => null,
            'customer_phone' => $suspended->phone,
        ]);

        $this->postJson('/api/auth/login', [
            'phone' => $suspended->phone,
            'password' => 'passwordsalah',
        ])->assertStatus(401);
        $this->assertNull($guestOrderBlocked->fresh()->customer_id);

        $this->postJson('/api/auth/login', [
            'phone' => $suspended->phone,
            'password' => 'rahasia123',
        ])->assertStatus(403);
        $this->assertNull($guestOrderBlocked->fresh()->customer_id);
    }

    public function test_customer_login_tetap_bisa_mengakses_pesanan_guest_nomor_beda_via_phone_fallback(): void
    {
        Storage::fake('public');
        config([
            'marketplace.midtrans.server_key' => 'dummy-test-server-key',
            'marketplace.midtrans.client_key' => 'dummy-test-client-key',
            'marketplace.midtrans.is_production' => false,
        ]);

        $mitra = $this->makeMitra('081300000011');
        $customerX = $this->buatCustomer('081355500040');
        $tokenX = $customerX->createToken('test')->plainTextToken;
        $guestPhoneY = '081355500098';

        // 1. Order A (confirmed): detail via track, status-history, payment GET, chat GET/POST, cancel
        $orderA = $this->makeOrder(null, OrderStatus::CONFIRMED, $mitra);
        $orderA->update([
            'customer_id' => null,
            'customer_phone' => $guestPhoneY,
        ]);
        $this->makePaidPayment($orderA);
        OrderStatusHistory::create([
            'order_id' => $orderA->id,
            'old_status' => null,
            'new_status' => OrderStatus::CONFIRMED,
            'note' => 'Pesanan dikonfirmasi.',
        ]);

        // GET /orders/{code} khusus pemilik -> 404 (tidak mengklaim / tidak buka akses tanpa phone)
        $this->withToken($tokenX)
            ->getJson("/api/orders/{$orderA->order_code}")
            ->assertStatus(404);

        // Fallback via OrderAccessService (track, status-history, payment, messages, cancel) semuanya sukses
        $this->withToken($tokenX)
            ->postJson('/api/orders/track', [
                'order_code' => $orderA->order_code,
                'phone' => $guestPhoneY,
            ])
            ->assertOk()
            ->assertJsonPath('data.order_code', $orderA->order_code);

        $this->withToken($tokenX)
            ->getJson("/api/orders/{$orderA->order_code}/status-history?phone={$guestPhoneY}")
            ->assertOk()
            ->assertJsonCount(1, 'data');

        $this->withToken($tokenX)
            ->getJson("/api/orders/{$orderA->order_code}/payment?phone={$guestPhoneY}")
            ->assertOk()
            ->assertJsonPath('data.payment.payment_status', 'paid');

        $this->withToken($tokenX)
            ->postJson("/api/orders/{$orderA->order_code}/messages", [
                'phone' => $guestPhoneY,
                'body' => 'Halo Pak, saya tunggu di depan gerbang.',
            ])
            ->assertStatus(201);

        $this->withToken($tokenX)
            ->getJson("/api/orders/{$orderA->order_code}/messages?phone={$guestPhoneY}")
            ->assertOk()
            ->assertJsonCount(1, 'data.messages');

        $this->withToken($tokenX)
            ->postJson("/api/orders/{$orderA->order_code}/cancel", [
                'phone' => $guestPhoneY,
                'reason' => 'Jadwal berubah',
            ])
            ->assertOk()
            ->assertJsonPath('data.order_status', 'cancelled');

        // Kepemilikan order tetap NULL (tidak dibajak oleh Customer X)
        $this->assertNull($orderA->fresh()->customer_id);

        // 2. Order B (mitra_completed + foto laporan): report-photo, confirm-completion, rating
        Storage::disk('public')->put('completion-reports/uji.jpg', 'fake-jpeg-bytes');
        $orderB = $this->makeOrder($this->jadwalBesok()->copy()->setTime(14, 0), OrderStatus::MITRA_COMPLETED, $mitra);
        $orderB->update([
            'customer_id' => null,
            'customer_phone' => $guestPhoneY,
            'completion_photo_path' => 'completion-reports/uji.jpg',
            'completion_note' => 'Sudah selesai bersih.',
        ]);

        $trackB = $this->withToken($tokenX)
            ->postJson('/api/orders/track', [
                'order_code' => $orderB->order_code,
                'phone' => $guestPhoneY,
            ])
            ->assertOk();

        $photoUrl = (string) $trackB->json('data.completion_report.photo_url');
        $parsed = parse_url($photoUrl);
        $this->withToken($tokenX)
            ->get($parsed['path'] . '?' . ($parsed['query'] ?? ''))
            ->assertOk();

        $this->withToken($tokenX)
            ->postJson("/api/orders/{$orderB->order_code}/confirm-completion", [
                'phone' => $guestPhoneY,
            ])
            ->assertOk()
            ->assertJsonPath('data.order_status', 'completed');

        $this->withToken($tokenX)
            ->postJson("/api/orders/{$orderB->order_code}/rating", [
                'phone' => $guestPhoneY,
                'rating' => 5,
                'review' => 'Hasil kerja sangat bersih.',
            ])
            ->assertStatus(201)
            ->assertJsonPath('data.rating.rating', 5);

        $this->assertNull($orderB->fresh()->customer_id);

        // 3. Order C (waiting_payment): buat transaksi pembayaran Snap dengan phone fallback
        $orderC = $this->makeOrder($this->jadwalBesok()->copy()->setTime(16, 0), OrderStatus::WAITING_PAYMENT);
        $orderC->update([
            'customer_id' => null,
            'customer_phone' => $guestPhoneY,
        ]);
        OrderStatusHistory::create([
            'order_id' => $orderC->id,
            'old_status' => OrderStatus::PENDING,
            'new_status' => OrderStatus::WAITING_PAYMENT,
            'note' => 'Menunggu pembayaran.',
        ]);

        $gateway = Mockery::mock(MidtransGateway::class);
        $gateway->shouldReceive('createSnapTransaction')
            ->once()
            ->andReturn((object) [
                'token' => 'snap-token-guest-fallback',
                'redirect_url' => 'https://app.sandbox.midtrans.com/snap/v2/vtweb/guest-fallback',
            ]);
        $this->app->instance(MidtransGateway::class, $gateway);

        $this->withToken($tokenX)
            ->postJson("/api/orders/{$orderC->order_code}/payments", [
                'phone' => $guestPhoneY,
            ])
            ->assertOk()
            ->assertJsonPath('data.snap_token', 'snap-token-guest-fallback');

        $this->assertNull($orderC->fresh()->customer_id);
    }
}
