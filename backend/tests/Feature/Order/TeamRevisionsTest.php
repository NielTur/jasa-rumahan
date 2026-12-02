<?php

namespace Tests\Feature\Order;

use App\Models\Service;
use Carbon\Carbon;
use Database\Seeders\DatabaseSeeder;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Http\UploadedFile;
use Illuminate\Support\Facades\Storage;
use Tests\TestCase;

// Tes CR-20..CR-23: Katalog Indonesia, maks 5 jasa mitra + jadwal default,
// alamat checkout ala Shopee, dan jam kedatangan fleksibel 08:00-20:00 WIB.
class TeamRevisionsTest extends TestCase
{
    use RefreshDatabase;

    protected function setUp(): void
    {
        parent::setUp();
        $this->seed(DatabaseSeeder::class);
    }

    public function test_katalog_bahasa_indonesia_memuat_sepuluh_layanan_tanpa_addon_aktif(): void
    {
        $categories = $this->getJson('/api/service-categories')
            ->assertOk()
            ->assertJsonCount(3, 'data')
            ->json('data');

        $names = array_column($categories, 'category_name');
        $this->assertContains('Bersih-Bersih Rumah', $names);
        $this->assertContains('Pemotongan Rumput', $names);
        $this->assertContains('Pemangkasan Pohon', $names);

        $services = $this->getJson('/api/services')->assertOk()->json('data');
        $this->assertCount(10, $services);

        $firstId = $services[0]['id'];
        $this->getJson("/api/services/{$firstId}")
            ->assertOk()
            ->assertJsonCount(0, 'data.addons');
    }

    public function test_registrasi_mitra_wajib_area_layanan_otomatis_punya_jadwal_dan_maksimal_5_jasa(): void
    {
        Storage::fake('public');
        $png = base64_decode(
            'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk+M9QDwADhgGAWjR9awAAAABJRU5ErkJggg=='
        );

        // Tanpa service_area & tanpa profile_photo -> 422
        $this->postJson('/api/auth/register/mitra', [
            'full_name' => 'Mitra Baru',
            'phone' => '081388880001',
            'password' => 'rahasia123',
            'password_confirmation' => 'rahasia123',
        ])->assertStatus(422)->assertJsonValidationErrors(['service_area', 'profile_photo']);

        $reg = $this->post('/api/auth/register/mitra', [
            'full_name' => 'Mitra Baru',
            'phone' => '081388880001',
            'password' => 'rahasia123',
            'password_confirmation' => 'rahasia123',
            'service_area' => 'Bekasi Selatan',
            'profile_photo' => UploadedFile::fake()->createWithContent('wajah-baru.png', $png),
        ], ['Accept' => 'application/json'])->assertStatus(201);

        $token = $reg->json('data.token');

        // Jadwal default 7 hari langsung tersedia
        $this->withToken($token)->getJson('/api/mitra/availabilities')
            ->assertOk()
            ->assertJsonCount(7, 'data');

        // Pilih 6 jasa -> ditolak 422 (maksimal 5)
        $sixIds = Service::where('is_active', true)->limit(6)->pluck('id')->all();
        $this->withToken($token)->putJson('/api/mitra/services', [
            'service_ids' => $sixIds,
        ])->assertStatus(422)->assertJsonValidationErrors(['service_ids']);

        // Pilih 5 jasa -> berhasil 200
        $fiveIds = array_slice($sixIds, 0, 5);
        $this->withToken($token)->putJson('/api/mitra/services', [
            'service_ids' => $fiveIds,
        ])->assertOk();
    }

    public function test_customer_alamat_shopee_dan_jam_fleksibel_0930_berhasil_dipesan(): void
    {
        // Registrasi tanpa provinsi/kota atau label salah -> 422
        $this->postJson('/api/auth/register/customer', [
            'full_name' => 'Dhaniel',
            'phone' => '081388880009',
            'password' => 'rahasia123',
            'password_confirmation' => 'rahasia123',
            'address' => [
                'label' => 'Kantor',
                'full_address' => 'Jl. Pahlawan',
            ],
        ])->assertStatus(422)->assertJsonValidationErrors([
            'address.label',
            'address.province',
            'address.city',
        ]);

        $reg = $this->postJson('/api/auth/register/customer', [
            'full_name' => 'Dhaniel',
            'phone' => '081388880009',
            'password' => 'rahasia123',
            'password_confirmation' => 'rahasia123',
            'address' => [
                'label' => 'Rumah',
                'province' => 'Jawa Barat',
                'city' => 'Kab. Bekasi',
                'full_address' => 'Jl. Pahlawan Blok A3 No. 12',
            ],
        ])->assertStatus(201)
            ->assertJsonPath('data.user.primary_address.label', 'Rumah')
            ->assertJsonPath('data.user.primary_address.city', 'Kab. Bekasi');

        $token = $reg->json('data.token');

        // Tambah alamat kedua (Apartemen) dan jadikan utama
        $addr2 = $this->withToken($token)->postJson('/api/customer/addresses', [
            'label' => 'Apartemen',
            'recipient_name' => 'Dhaniel Fatur',
            'recipient_phone' => '081388880009',
            'province' => 'DKI Jakarta',
            'city' => 'Jakarta Selatan',
            'full_address' => 'Apartemen Kalibata Tower C Lt. 5',
            'is_primary' => true,
        ])->assertStatus(201)->json('data');

        $list = $this->withToken($token)->getJson('/api/customer/addresses')
            ->assertOk()
            ->assertJsonCount(2, 'data')
            ->json('data');
        $this->assertEquals($addr2['id'], $list[0]['id']);
        $this->assertTrue($list[0]['is_primary']);

        // Buat pesanan dengan jam fleksibel 09:30 WIB besok
        $service = Service::where('service_name', 'Bersih Rumah Menyeluruh')->firstOrFail();
        $detail = $this->getJson("/api/services/{$service->id}")->json('data');
        $sizeId = $detail['prices'][0]['sizes'][0]['property_size_id'];
        $jamFleksibel = Carbon::tomorrow(config('app.timezone'))->setTime(9, 30)->toIso8601String();

        $this->withToken($token)->postJson('/api/orders', [
            'service_id' => $service->id,
            'property_size_id' => $sizeId,
            'scheduled_at' => $jamFleksibel,
            'customer_address_id' => $addr2['id'],
            'customer_name' => $addr2['recipient_name'],
            'customer_phone' => $addr2['recipient_phone'],
            'service_address' => "{$addr2['full_address']}, {$addr2['city']}, {$addr2['province']}",
        ])->assertStatus(201)
            ->assertJsonPath('data.order_status', 'waiting_payment');
    }
}
