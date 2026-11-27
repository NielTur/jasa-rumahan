<?php

namespace Tests\Feature\Order;

use App\Models\Order;
use App\Models\Payment;
use App\Models\User;
use App\Support\OrderStatus;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Http\UploadedFile;
use Illuminate\Support\Facades\Hash;
use Illuminate\Support\Facades\Storage;
use Tests\Concerns\BuildsMitraFixtures;
use Tests\TestCase;

// Tes CR-17 (In-App Chat) & CR-18 (Foto Report Mitra).
class OrderChatAndReportTest extends TestCase
{
    use RefreshDatabase;
    use BuildsMitraFixtures;

    protected function setUp(): void
    {
        parent::setUp();
        $this->seedFixtures();
    }

    private function buatCustomer(string $phone = '081322222222'): User
    {
        return User::create([
            'full_name' => 'Customer Uji',
            'phone' => $phone,
            'password' => Hash::make('password123'),
            'role' => 'customer',
            'account_status' => 'active',
        ]);
    }

    private function bayarLunas(Order $order): Payment
    {
        return Payment::create([
            'order_id' => $order->id,
            'gateway' => 'midtrans',
            'gateway_order_id' => $order->order_code . '-1',
            'amount' => $order->total_price,
            'payment_method' => 'qris',
            'payment_status' => 'paid',
            'paid_at' => now(),
        ]);
    }

    public function test_chat_customer_login_dan_mitra_bolak_balik_berhasil(): void
    {
        $customer = $this->buatCustomer('081322222222');
        $mitra = $this->makeMitra('081300000021');
        $order = $this->makeOrder(null, OrderStatus::CONFIRMED, $mitra);
        $order->customer_id = $customer->id;
        $order->customer_phone = $customer->phone;
        $order->save();
        $this->bayarLunas($order);

        $tokenCustomer = $customer->createToken('uji')->plainTextToken;
        $tokenMitra = $mitra->user->createToken('uji-mitra')->plainTextToken;

        // Customer kirim pesan
        $this->withHeader('Authorization', "Bearer $tokenCustomer")
            ->postJson("/api/orders/{$order->order_code}/messages", [
                'body' => 'Halo Pak, bel rumah ada di sebelah kiri pagar.',
            ])
            ->assertStatus(201)
            ->assertJsonPath('data.sender_role', 'customer')
            ->assertJsonPath('data.body', 'Halo Pak, bel rumah ada di sebelah kiri pagar.');

        // Bersihkan cache guard Sanctum di memori proses PHPUnit sebelum ganti aktor ke mitra
        $this->app['auth']->forgetGuards();

        // Mitra balas pesan
        $this->withHeader('Authorization', "Bearer $tokenMitra")
            ->postJson("/api/mitra/orders/{$order->order_code}/messages", [
                'body' => 'Siap Kak, saya segera meluncur.',
            ])
            ->assertStatus(201)
            ->assertJsonPath('data.sender_role', 'mitra');

        $this->app['auth']->forgetGuards();

        // Customer membaca seluruh riwayat chat
        $this->withHeader('Authorization', "Bearer $tokenCustomer")
            ->getJson("/api/orders/{$order->order_code}/messages")
            ->assertOk()
            ->assertJsonPath('data.can_send', true)
            ->assertJsonCount(2, 'data.messages')
            ->assertJsonPath('data.messages.0.sender_role', 'customer')
            ->assertJsonPath('data.messages.1.sender_role', 'mitra');
    }

    public function test_chat_guest_dengan_nomor_telepon_cocok_berhasil_dan_salah_ditolak_404(): void
    {
        $mitra = $this->makeMitra('081300000021');
        $order = $this->makeOrder(null, OrderStatus::ON_THE_WAY, $mitra);

        // Telepon salah -> 404 generik (B-9)
        $this->postJson("/api/orders/{$order->order_code}/messages", [
            'phone' => '089999999999',
            'body' => 'Halo',
        ])->assertStatus(404);

        // Telepon benar -> 201
        $this->postJson("/api/orders/{$order->order_code}/messages", [
            'phone' => '081311111111',
            'body' => 'Mohon kabari kalau sudah dekat ya Pak.',
        ])->assertStatus(201)
            ->assertJsonPath('data.sender_role', 'customer');

        $this->getJson("/api/orders/{$order->order_code}/messages?phone=081311111111")
            ->assertOk()
            ->assertJsonCount(1, 'data.messages');
    }

    public function test_chat_ditolak_409_sebelum_mitra_ditetapkan_dan_setelah_selesai(): void
    {
        $mitra = $this->makeMitra('081300000021');
        $orderSearching = $this->makeOrder(null, OrderStatus::SEARCHING_MITRA);
        $orderCompleted = $this->makeOrder(null, OrderStatus::COMPLETED, $mitra);

        $this->postJson("/api/orders/{$orderSearching->order_code}/messages", [
            'phone' => '081311111111',
            'body' => 'Apakah sudah ada mitra?',
        ])->assertStatus(409);

        $this->postJson("/api/orders/{$orderCompleted->order_code}/messages", [
            'phone' => '081311111111',
            'body' => 'Terima kasih.',
        ])->assertStatus(409);

        // Tapi saat completed tetap boleh dibaca (can_send = false)
        $this->getJson("/api/orders/{$orderCompleted->order_code}/messages?phone=081311111111")
            ->assertOk()
            ->assertJsonPath('data.can_send', false);
    }

    public function test_finish_wajib_foto_dan_foto_report_dapat_diakses_lewat_signed_url(): void
    {
        Storage::fake('public');

        $mitra = $this->makeMitra('081300000021');
        $order = $this->makeOrder(null, OrderStatus::IN_PROGRESS, $mitra);
        $this->bayarLunas($order);

        $this->loginSebagai($mitra);

        // Tanpa foto -> 422
        $this->postJson("/api/mitra/orders/{$order->order_code}/finish", [
            'completion_note' => 'Selesai tanpa foto',
        ])->assertStatus(422)
            ->assertJsonValidationErrors(['photo']);

        $this->assertSame(OrderStatus::IN_PROGRESS, $order->fresh()->order_status);

        // Dengan foto valid -> 200 & mitra_completed
        $res = $this->post("/api/mitra/orders/{$order->order_code}/finish", [
            'photo' => UploadedFile::fake()->image('hasil-kerja.jpg', 640, 480),
            'completion_note' => 'Lantai dan kamar mandi sudah bersih mengkilap.',
        ], ['Accept' => 'application/json'])
            ->assertOk()
            ->assertJsonPath('data.order_status', 'mitra_completed')
            ->assertJsonPath('data.completion_report.note', 'Lantai dan kamar mandi sudah bersih mengkilap.');

        $photoUrl = $res->json('data.completion_report.photo_url');
        $this->assertNotEmpty($photoUrl);

        // Ambil path + query dari photo_url lalu akses endpoint gambar
        $parsed = parse_url($photoUrl);
        $relativeUri = $parsed['path'] . '?' . ($parsed['query'] ?? '');

        $this->get($relativeUri)->assertOk();

        // Signature salah ditolak 404
        $this->get($parsed['path'] . '?sig=salah')->assertStatus(404);
    }
}
