<?php

namespace Tests\Feature\Mitra;

use App\Models\MitraNotification;
use App\Models\User;
use App\Services\MitraReminderService;
use App\Support\OrderStatus;
use Carbon\Carbon;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\Hash;
use Tests\Concerns\BuildsMitraFixtures;
use Tests\TestCase;

// Tes CR-38: Notifikasi pengingat jadwal otomatis (H-1 & Hari-H 08:00 WIB), lazy dispatch (B-15),
// command Artisan, API baca notifikasi terisolasi antar Mitra, serta tombol simulasi manual Admin.
class MitraScheduleReminderTest extends TestCase
{
    use RefreshDatabase;
    use BuildsMitraFixtures;

    private User $admin;

    protected function setUp(): void
    {
        parent::setUp();
        $this->seedFixtures();

        $this->admin = User::create([
            'full_name' => 'Admin Pengingat',
            'phone' => '081200000001',
            'password' => Hash::make('admin12345'),
            'role' => 'admin',
            'account_status' => 'active',
        ]);
    }

    protected function tearDown(): void
    {
        Carbon::setTestNow();
        parent::tearDown();
    }

    public function test_pengingat_otomatis_h1_dan_hari_h_0800_wib_idempoten_dan_skip_non_confirmed(): void
    {
        $tz = 'Asia/Jakarta';
        $mitra = $this->makeMitra('081377700001');

        // Pesanan confirmed dijadwalkan 10 Des 2026 11:00 WIB
        $jadwal = Carbon::create(2026, 12, 10, 11, 0, 0, $tz);
        $orderConfirmed = $this->makeOrder($jadwal, OrderStatus::CONFIRMED, $mitra);

        // Pesanan non-confirmed pada tanggal sama (harus diabaikan)
        $this->makeOrder($jadwal, OrderStatus::SEARCHING_MITRA);
        $this->makeOrder($jadwal, OrderStatus::CANCELLED, $mitra);
        $this->makeOrder($jadwal, OrderStatus::COMPLETED, $mitra);
        $this->makeOrder($jadwal, OrderStatus::WAITING_PAYMENT, $mitra);

        $service = app(MitraReminderService::class);

        // H-2 (8 Des 2026 10:00 WIB): belum jatuh tempo
        Carbon::setTestNow(Carbon::create(2026, 12, 8, 10, 0, 0, $tz));
        $this->assertSame(0, $service->dispatchDueReminders());
        $this->assertDatabaseCount('mitra_notifications', 0);

        // H-1 (9 Des 2026 09:00 WIB): kirim schedule_reminder_h1 tepat 1x (idempoten)
        Carbon::setTestNow(Carbon::create(2026, 12, 9, 9, 0, 0, $tz));
        $this->assertSame(1, $service->dispatchDueReminders());
        $this->assertSame(0, $service->dispatchDueReminders()); // tidak duplikat

        $this->assertDatabaseHas('mitra_notifications', [
            'mitra_id' => $mitra->id,
            'order_id' => $orderConfirmed->id,
            'type' => MitraNotification::TYPE_H1,
            'triggered_by' => MitraNotification::TRIGGER_SYSTEM,
            'title' => "Pengingat Jadwal Besok · #{$orderConfirmed->order_code}",
        ]);

        // Hari-H pukul 07:59 WIB: BELUM boleh kirim schedule_reminder_today
        Carbon::setTestNow(Carbon::create(2026, 12, 10, 7, 59, 0, $tz));
        $this->assertSame(0, $service->dispatchDueReminders());
        $this->assertDatabaseMissing('mitra_notifications', [
            'order_id' => $orderConfirmed->id,
            'type' => MitraNotification::TYPE_TODAY,
        ]);

        // Hari-H pukul 08:00 WIB: kirim schedule_reminder_today tepat 1x (idempoten)
        Carbon::setTestNow(Carbon::create(2026, 12, 10, 8, 0, 0, $tz));
        $this->assertSame(1, $service->dispatchDueReminders());
        $this->assertSame(0, $service->dispatchDueReminders()); // tidak duplikat

        $this->assertDatabaseHas('mitra_notifications', [
            'mitra_id' => $mitra->id,
            'order_id' => $orderConfirmed->id,
            'type' => MitraNotification::TYPE_TODAY,
            'triggered_by' => MitraNotification::TRIGGER_SYSTEM,
            'title' => "Pengingat Jadwal Hari Ini · #{$orderConfirmed->order_code}",
        ]);
        $this->assertDatabaseCount('mitra_notifications', 2);
    }

    public function test_artisan_command_mengirim_pengingat_jadwal_jatuh_tempo(): void
    {
        $tz = 'Asia/Jakarta';
        $mitra = $this->makeMitra('081377700002');
        $jadwal = Carbon::create(2026, 12, 15, 13, 30, 0, $tz);
        $this->makeOrder($jadwal, OrderStatus::CONFIRMED, $mitra);

        Carbon::setTestNow(Carbon::create(2026, 12, 14, 10, 0, 0, $tz));

        $this->artisan('mitra:send-schedule-reminders')
            ->expectsOutput('Pengingat jadwal dikirim: 1')
            ->assertExitCode(0);

        $this->artisan('mitra:send-schedule-reminders')
            ->expectsOutput('Pengingat jadwal dikirim: 0')
            ->assertExitCode(0);
    }

    public function test_api_notifikasi_mitra_lazy_dispatch_read_read_all_dan_isolasi_antar_mitra(): void
    {
        $tz = 'Asia/Jakarta';
        $mitraA = $this->makeMitra('081377700003');
        $mitraB = $this->makeMitra('081377700004');

        // Akses tanpa token -> 401; customer -> 403
        $this->getJson('/api/mitra/notifications')->assertStatus(401);
        $customer = User::create([
            'full_name' => 'Customer Biasa',
            'phone' => '081377700099',
            'password' => Hash::make('rahasia123'),
            'role' => 'customer',
            'account_status' => 'active',
        ]);
        $this->withToken($customer->createToken('cust')->plainTextToken)
            ->getJson('/api/mitra/notifications')
            ->assertStatus(403);
        $this->app['auth']->forgetGuards();

        $jadwal = Carbon::create(2026, 12, 20, 10, 0, 0, $tz);
        $orderA = $this->makeOrder($jadwal, OrderStatus::CONFIRMED, $mitraA);

        // Lazy dispatch saat Mitra A memanggil GET /api/mitra/notifications pada H-1
        Carbon::setTestNow(Carbon::create(2026, 12, 19, 14, 0, 0, $tz));
        $tokenA = $mitraA->user->createToken('mitra-a')->plainTextToken;
        $tokenB = $mitraB->user->createToken('mitra-b')->plainTextToken;

        $res = $this->withToken($tokenA)
            ->getJson('/api/mitra/notifications')
            ->assertOk()
            ->assertJsonPath('success', true)
            ->assertJsonPath('data.unread_count', 1)
            ->assertJsonCount(1, 'data.items')
            ->assertJsonStructure([
                'data' => [
                    'unread_count',
                    'items' => [[
                        'id',
                        'order_code',
                        'type',
                        'title',
                        'body',
                        'triggered_by',
                        'scheduled_at',
                        'read_at',
                        'is_read',
                        'created_at',
                    ]],
                ],
            ]);

        $notifId = (int) $res->json('data.items.0.id');
        $this->assertSame($orderA->order_code, $res->json('data.items.0.order_code'));
        $this->assertSame(MitraNotification::TYPE_H1, $res->json('data.items.0.type'));
        $this->assertSame(MitraNotification::TRIGGER_SYSTEM, $res->json('data.items.0.triggered_by'));
        $this->assertFalse($res->json('data.items.0.is_read'));
        $this->assertNull($res->json('data.items.0.read_at'));
        $this->assertStringContainsString('+07:00', (string) $res->json('data.items.0.scheduled_at'));

        // Isolasi: Mitra B tidak melihat notifikasi Mitra A dan ditolak 404 saat mencoba menandai dibaca
        $this->app['auth']->forgetGuards();
        $this->withToken($tokenB)
            ->getJson('/api/mitra/notifications')
            ->assertOk()
            ->assertJsonPath('data.unread_count', 0)
            ->assertJsonCount(0, 'data.items');

        $this->withToken($tokenB)
            ->postJson("/api/mitra/notifications/{$notifId}/read")
            ->assertStatus(404);

        // Tambahkan notifikasi kedua (Hari-H 08:00 WIB) untuk Mitra A
        Carbon::setTestNow(Carbon::create(2026, 12, 20, 8, 15, 0, $tz));
        $this->app['auth']->forgetGuards();
        $this->withToken($tokenA)
            ->getJson('/api/mitra/notifications')
            ->assertOk()
            ->assertJsonPath('data.unread_count', 2)
            ->assertJsonCount(2, 'data.items');

        // Tandai 1 notifikasi dibaca -> unread_count turun jadi 1
        $this->withToken($tokenA)
            ->postJson("/api/mitra/notifications/{$notifId}/read")
            ->assertOk()
            ->assertJsonPath('data.id', $notifId)
            ->assertJsonPath('data.is_read', true)
            ->assertJsonPath('data.unread_count', 1);

        // Tandai semua dibaca -> updated_count = 1, unread_count = 0
        $this->withToken($tokenA)
            ->postJson('/api/mitra/notifications/read-all')
            ->assertOk()
            ->assertJsonPath('data.updated_count', 1)
            ->assertJsonPath('data.unread_count', 0);

        $this->withToken($tokenA)
            ->getJson('/api/mitra/notifications')
            ->assertOk()
            ->assertJsonPath('data.unread_count', 0);
    }

    public function test_admin_simulasi_pengingat_manual_sukses_berulang_dan_menolak_status_tidak_valid(): void
    {
        $mitra = $this->makeMitra('081377700005');
        $orderConfirmed = $this->makeOrder(null, OrderStatus::CONFIRMED, $mitra);
        $orderInProgress = $this->makeOrder(null, OrderStatus::IN_PROGRESS, $mitra);
        $orderTanpaMitra = $this->makeOrder(null, OrderStatus::SEARCHING_MITRA);
        $orderSelesai = $this->makeOrder(null, OrderStatus::COMPLETED, $mitra);
        $orderBatal = $this->makeOrder(null, OrderStatus::CANCELLED, $mitra);

        // Tamu dialihkan ke login; customer ditolak 403
        $this->post("/admin/orders/{$orderConfirmed->id}/send-reminder")
            ->assertRedirect(route('admin.login'));

        $customer = User::create([
            'full_name' => 'Customer NonAdmin',
            'phone' => '081377700098',
            'password' => Hash::make('rahasia123'),
            'role' => 'customer',
            'account_status' => 'active',
        ]);
        $this->actingAs($customer)
            ->post("/admin/orders/{$orderConfirmed->id}/send-reminder")
            ->assertStatus(403);

        // Admin membuka detail pesanan confirmed -> melihat kartu & tombol simulasi
        $this->actingAs($this->admin);
        $showUrl = "/admin/orders/{$orderConfirmed->id}";

        $this->get($showUrl)
            ->assertOk()
            ->assertSee('Pengingat Jadwal Mitra')
            ->assertSee('Simulasi Kirim Pengingat ke Mitra')
            ->assertSee('Belum ada pengingat jadwal yang dikirim untuk pesanan ini.');

        // Kirim simulasi 2x (harus boleh berulang untuk keperluan demo!)
        $this->from($showUrl)
            ->post("/admin/orders/{$orderConfirmed->id}/send-reminder")
            ->assertRedirect($showUrl)
            ->assertSessionHas('success');

        $this->from($showUrl)
            ->post("/admin/orders/{$orderConfirmed->id}/send-reminder")
            ->assertRedirect($showUrl)
            ->assertSessionHas('success');

        $this->assertSame(
            2,
            MitraNotification::where('order_id', $orderConfirmed->id)
                ->where('type', MitraNotification::TYPE_MANUAL)
                ->where('triggered_by', MitraNotification::TRIGGER_ADMIN)
                ->count()
        );

        // Riwayat pengingat tampil di halaman detail Admin (Simulasi Admin + Belum dibaca)
        $this->get($showUrl)
            ->assertOk()
            ->assertSee('Simulasi Admin')
            ->assertSee('Belum dibaca')
            ->assertSee("Pengingat Jadwal · #{$orderConfirmed->order_code}");

        // Status in_progress juga diizinkan
        $this->from("/admin/orders/{$orderInProgress->id}")
            ->post("/admin/orders/{$orderInProgress->id}/send-reminder")
            ->assertRedirect("/admin/orders/{$orderInProgress->id}")
            ->assertSessionHas('success');

        // Setelah Mitra menandai semua dibaca, detail Admin menampilkan "Sudah dibaca"
        auth('web')->logout();
        $this->app['auth']->forgetGuards();
        $tokenMitra = $mitra->user->createToken('mitra-demo')->plainTextToken;
        $this->withToken($tokenMitra)->postJson('/api/mitra/notifications/read-all')->assertOk();
        $this->app['auth']->forgetGuards();

        $this->actingAs($this->admin)
            ->get($showUrl)
            ->assertOk()
            ->assertSee('Sudah dibaca');

        // Pesanan tanpa mitra, sudah selesai, atau dibatalkan -> ditolak dengan flash error
        foreach ([$orderTanpaMitra, $orderSelesai, $orderBatal] as $invalidOrder) {
            $before = MitraNotification::count();
            $this->from("/admin/orders/{$invalidOrder->id}")
                ->post("/admin/orders/{$invalidOrder->id}/send-reminder")
                ->assertRedirect("/admin/orders/{$invalidOrder->id}")
                ->assertSessionHas('error');
            $this->assertSame($before, MitraNotification::count());
        }

        // Order selesai yang punya mitra tetap menampilkan kartu riwayat, tanpa tombol simulasi
        $this->get("/admin/orders/{$orderSelesai->id}")
            ->assertOk()
            ->assertSee('Pengingat Jadwal Mitra')
            ->assertDontSee('Simulasi Kirim Pengingat ke Mitra');
    }
}
