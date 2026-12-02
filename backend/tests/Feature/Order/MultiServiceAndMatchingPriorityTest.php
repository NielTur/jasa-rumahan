<?php

namespace Tests\Feature\Order;

use App\Models\MitraProfile;
use App\Models\Order;
use App\Models\OrderMitraAttempt;
use App\Models\Payment;
use App\Models\Service;
use App\Models\ServicePrice;
use App\Models\User;
use App\Services\MatchingService;
use App\Support\OrderStatus;
use Carbon\Carbon;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\Cache;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Hash;
use Tests\Concerns\BuildsMitraFixtures;
use Tests\TestCase;

// Tes CR-34 (multi-jasa 1..3 dalam satu pesanan) & CR-35 (prioritas 3-tier matching & handoff demo offline).
class MultiServiceAndMatchingPriorityTest extends TestCase
{
    use RefreshDatabase;
    use BuildsMitraFixtures;

    private Service $service2;
    private Service $service3;
    private Service $service4;

    protected function setUp(): void
    {
        parent::setUp();
        $this->seedFixtures();

        $this->service2 = Service::create([
            'category_id' => $this->service->category_id,
            'service_name' => 'Menyapu & Mengepel Lantai',
            'duration_minutes' => 120,
            'is_active' => true,
        ]);
        $this->service3 = Service::create([
            'category_id' => $this->service->category_id,
            'service_name' => 'Membersihkan Barang & Perabot',
            'duration_minutes' => 120,
            'is_active' => true,
        ]);
        $this->service4 = Service::create([
            'category_id' => $this->service->category_id,
            'service_name' => 'Pembersihan Dapur & Kulkas',
            'duration_minutes' => 120,
            'is_active' => true,
        ]);

        ServicePrice::create(['service_id' => $this->service2->id, 'property_size_id' => $this->size->id, 'price' => 65000, 'is_active' => true]);
        ServicePrice::create(['service_id' => $this->service3->id, 'property_size_id' => $this->size->id, 'price' => 70000, 'is_active' => true]);
        ServicePrice::create(['service_id' => $this->service4->id, 'property_size_id' => $this->size->id, 'price' => 85000, 'is_active' => true]);
    }

    public function test_quote_dan_order_multi_jasa_maksimal_tiga_dihitung_server_dan_disimpan_di_order_services(): void
    {
        // 4 jasa sekaligus ditolak 422
        $this->postJson('/api/orders/quote', [
            'service_ids' => [$this->service->id, $this->service2->id, $this->service3->id, $this->service4->id],
            'property_size_id' => $this->size->id,
        ])->assertStatus(422)->assertJsonValidationErrors(['service_ids']);

        // Quote 3 jasa: 150.000 + 65.000 + 70.000 = 285.000, durasi 120 + 60 = 180 menit
        $this->postJson('/api/orders/quote', [
            'service_ids' => [$this->service->id, $this->service2->id, $this->service3->id],
            'property_size_id' => $this->size->id,
        ])
            ->assertOk()
            ->assertJsonPath('data.pricing.service_price', 285000)
            ->assertJsonPath('data.pricing.total_price', 285000)
            ->assertJsonPath('data.duration_minutes', 180)
            ->assertJsonCount(3, 'data.services');

        // Mitra hanya punya service 1 & 2 (belum punya service 3) -> buat order 3 jasa ditolak 409
        $mitra = $this->makeMitra('081355501111');
        $mitra->services()->attach($this->service2->id, ['status' => 'active']);

        $jadwal = Carbon::tomorrow(config('app.timezone'))->setTime(10, 0)->toIso8601String();
        $payload = [
            'service_ids' => [$this->service->id, $this->service2->id, $this->service3->id],
            'property_size_id' => $this->size->id,
            'scheduled_at' => $jadwal,
            'customer_name' => 'Jay Customer',
            'customer_phone' => '081355509999',
            'service_address' => 'Jl. Kaliabang Tengah, Bekasi',
        ];

        $this->postJson('/api/orders', $payload)->assertStatus(409);

        // Setelah mitra menyediakan jasa ke-3 -> order berhasil dibuat
        $mitra->services()->attach($this->service3->id, ['status' => 'active']);

        $res = $this->postJson('/api/orders', $payload)
            ->assertStatus(201)
            ->assertJsonPath('data.pricing.service_price', 285000)
            ->assertJsonPath('data.pricing.total_price', 285000)
            ->assertJsonPath('data.duration_minutes', 180)
            ->assertJsonCount(3, 'data.services');

        $order = Order::where('order_code', $res->json('data.order_code'))->firstOrFail();
        $this->assertDatabaseCount('order_services', 3);
        $this->assertStringContainsString('Menyapu & Mengepel Lantai', $res->json('data.service.service_name'));
        $this->assertStringContainsString('Membersihkan Barang & Perabot', $res->json('data.service.service_name'));

        // Admin tidak boleh menghapus jasa ke-2 karena sudah dipakai di order_services (B-12)
        $admin = User::create([
            'full_name' => 'Admin Multi',
            'phone' => '081200009999',
            'password' => Hash::make('rahasia123'),
            'role' => 'admin',
            'account_status' => 'active',
        ]);
        $this->actingAs($admin)
            ->from('/admin/services')
            ->delete("/admin/services/{$this->service2->id}")
            ->assertRedirect('/admin/services')
            ->assertSessionHas('error');
        $this->assertDatabaseHas('services', ['id' => $this->service2->id]);
    }

    public function test_matching_memprioritaskan_mitra_dengan_token_login_di_atas_demo_offline_dan_handoff_saat_buka_tawaran(): void
    {
        // Buat 3 mitra demo offline (0 token) + 1 mitra yang benar-benar login (punya token Sanctum walau idle 25 menit)
        $demo1 = $this->makeMitra('081366600001');
        $demo2 = $this->makeMitra('081366600002');
        $demo3 = $this->makeMitra('081366600003');
        $mitraAktif = $this->makeMitra('081366600004');

        // Mitra aktif login 25 menit lalu (cache online sudah expired, tapi sesi token Sanctum masih ada = Tier 1)
        $tokenModel = $mitraAktif->user->createToken('mitra_app');
        DB::table('personal_access_tokens')
            ->where('id', $tokenModel->accessToken->id)
            ->update([
                'created_at' => now()->subMinutes(25),
                'last_used_at' => now()->subMinutes(25),
            ]);
        Cache::forget("mitra:online:{$mitraAktif->id}");

        $order = $this->makeOrder(null, OrderStatus::SEARCHING_MITRA);
        Payment::create([
            'order_id' => $order->id,
            'gateway' => 'simulator',
            'gateway_order_id' => $order->order_code . '-1',
            'amount' => $order->total_price,
            'payment_status' => 'paid',
            'paid_at' => now(),
        ]);

        app(MatchingService::class)->advance($order);

        // Harus langsung memilih $mitraAktif (Tier 1), bukan 3 demo offline (Tier 2)
        $attempt = OrderMitraAttempt::where('order_id', $order->id)->firstOrFail();
        $this->assertSame($mitraAktif->id, $attempt->mitra_id);

        // Kasus 2: Order lunas keburu ditawarkan ke demo offline saat belum ada mitra login ->
        // begitu mitra aktif membuka GET /api/mitra/offers, langsung di-handoff ke mitra aktif!
        $orderStuck = $this->makeOrder(
            Carbon::tomorrow(config('app.timezone'))->setTime(14, 0),
            OrderStatus::SEARCHING_MITRA
        );
        Payment::create([
            'order_id' => $orderStuck->id,
            'gateway' => 'simulator',
            'gateway_order_id' => $orderStuck->order_code . '-1',
            'amount' => $orderStuck->total_price,
            'payment_status' => 'paid',
            'paid_at' => now(),
        ]);
        OrderMitraAttempt::create([
            'order_id' => $orderStuck->id,
            'mitra_id' => $demo1->id,
            'attempt_number' => 1,
            'status' => 'offered',
            'offered_at' => now()->subSeconds(20),
        ]);

        $plainToken = $tokenModel->plainTextToken;
        $offersRes = $this->withToken($plainToken)
            ->getJson('/api/mitra/offers')
            ->assertOk();

        // Tawaran dari $orderStuck harus langsung muncul di daftar tawaran $mitraAktif
        $this->assertDatabaseHas('order_mitra_attempts', [
            'order_id' => $orderStuck->id,
            'mitra_id' => $demo1->id,
            'status' => 'expired',
        ]);
        $this->assertDatabaseHas('order_mitra_attempts', [
            'order_id' => $orderStuck->id,
            'mitra_id' => $mitraAktif->id,
            'status' => 'offered',
        ]);
        $this->assertGreaterThanOrEqual(2, count($offersRes->json('data')));
    }
}
