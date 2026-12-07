<?php

namespace Tests\Feature\Admin;

use App\Models\Payment;
use App\Models\User;
use App\Services\AdminDashboardService;
use App\Support\OrderStatus;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\Hash;
use Tests\Concerns\BuildsMitraFixtures;
use Tests\TestCase;

// Tes dashboard admin: 4 KPI utama, 3 dataset grafik offline, dan export Excel (.xlsx).
class AdminDashboardTest extends TestCase
{
    use RefreshDatabase;
    use BuildsMitraFixtures;

    protected function setUp(): void
    {
        parent::setUp();
        $this->seedFixtures();

        $mitra = $this->makeMitra('081300000011');
        $this->makeMitra('081300000012', 'pending'); // belum terverifikasi

        $o1 = $this->makeOrder(null, OrderStatus::CONFIRMED, $mitra);
        $o2 = $this->makeOrder(null, OrderStatus::CONFIRMED, $mitra);
        $o3 = $this->makeOrder(null, OrderStatus::COMPLETED, $mitra);
        $this->makeOrder(null, OrderStatus::CANCELLED);

        // Pembayaran lunas -> masuk penghasilan aplikasi
        Payment::create([
            'order_id' => $o1->id,
            'gateway' => 'midtrans',
            'gateway_order_id' => $o1->order_code . '-1',
            'amount' => 150000,
            'payment_method' => 'qris',
            'payment_status' => 'paid',
            'paid_at' => now(),
        ]);
        Payment::create([
            'order_id' => $o3->id,
            'gateway' => 'midtrans',
            'gateway_order_id' => $o3->order_code . '-1',
            'amount' => 200000,
            'payment_method' => 'bank_transfer',
            'payment_status' => 'paid',
            'paid_at' => now(),
        ]);

        // Dibatalkan setelah dibayar -> refund_pending, TIDAK masuk penghasilan aplikasi (paid)
        $batalSetelahBayar = $this->makeOrder(null, OrderStatus::CANCELLED);
        Payment::create([
            'order_id' => $batalSetelahBayar->id,
            'gateway' => 'midtrans',
            'gateway_order_id' => $batalSetelahBayar->order_code . '-1',
            'amount' => 150000,
            'payment_status' => 'refund_pending',
            'paid_at' => now(),
            'refund_amount' => 150000,
        ]);
    }

    private function buatAdmin(): User
    {
        return User::create([
            'full_name' => 'Admin Tes',
            'phone' => '081200000001',
            'password' => Hash::make('admin12345'),
            'role' => 'admin',
            'account_status' => 'active',
        ]);
    }

    public function test_ringkasan_menghitung_kpi_utama_dan_data_tiga_grafik(): void
    {
        $s = app(AdminDashboardService::class)->summary();

        $this->assertSame(5, $s['total_orders']);
        $this->assertSame(1, $s['completed_orders']);
        $this->assertSame(2, $s['active_orders']);
        $this->assertSame(5, $s['today_orders']);
        $this->assertSame(5, $s['created_today']);
        $this->assertSame(0, $s['scheduled_today']);
        $this->assertSame(350000, $s['app_revenue']); // 150.000 + 200.000
        $this->assertSame(2, $s['total_mitra']);
        $this->assertSame(1, $s['verified_mitra']);
        $this->assertSame(1, $s['refund_pending_count']);
        $this->assertSame(150000, $s['refund_pending_amount']);
        $this->assertSame(1, $s['mitra_pending']);

        // Grafik 1: 14 hari terakhir, titik terakhir = hari ini dengan 5 pesanan & Rp 350.000
        $this->assertCount(14, $s['daily_orders']);
        $hariIni = $s['daily_orders'][13];
        $this->assertSame(5, $hariIni['orders']);
        $this->assertSame(350000, $hariIni['revenue']);

        // Grafik 2: 12 bulan terakhir, titik terakhir = bulan ini dengan 5 pesanan & Rp 350.000
        $this->assertCount(12, $s['monthly_orders']);
        $bulanIni = $s['monthly_orders'][11];
        $this->assertSame(5, $bulanIni['orders']);
        $this->assertSame(350000, $bulanIni['revenue']);

        // Grafik 3: Proporsi kategori (semua 5 order memakai Kebersihan Rumah -> 100%)
        $this->assertCount(1, $s['category_breakdown']);
        $this->assertSame('Kebersihan Rumah', $s['category_breakdown'][0]['label']);
        $this->assertSame(5, $s['category_breakdown'][0]['total']);
        $this->assertSame(100.0, $s['category_breakdown'][0]['percentage']);
    }

    public function test_halaman_dashboard_menampilkan_empat_kpi_tiga_grafik_offline_dan_tombol_export(): void
    {
        $this->actingAs($this->buatAdmin())
            ->get('/admin/dashboard')
            ->assertOk()
            ->assertSee('KlikBeres Admin')
            ->assertSee('Dashboard')
            ->assertSee('Total Pesanan')
            ->assertSee('Pesanan Hari Ini')
            ->assertSee('Penghasilan Aplikasi')
            ->assertSee('Rp 350.000')
            ->assertSee('Total Mitra')
            ->assertSee('Export Excel (.xlsx)')
            ->assertSee('js/admin-charts.js')
            ->assertSee('chartDailyOrders')
            ->assertSee('chartCategoryShare')
            ->assertSee('chartMonthlyOrders')
            ->assertDontSee('Pesanan per status')
            ->assertDontSee('Mitra menunggu persetujuan')
            ->assertDontSee('fonts.googleapis.com');
    }

    public function test_export_dashboard_menghasilkan_file_xlsx_multi_sheet_valid(): void
    {
        // Tamu & non-admin tidak boleh mengunduh
        $this->get('/admin/dashboard/export')->assertRedirect(route('admin.login'));

        $customer = User::create([
            'full_name' => 'Customer Export',
            'phone' => '081300000077',
            'password' => Hash::make('rahasia123'),
            'role' => 'customer',
            'account_status' => 'active',
        ]);
        $this->actingAs($customer)->get('/admin/dashboard/export')->assertStatus(403);

        // Admin mendapat berkas .xlsx valid (PKZIP signature + 4 sheet OOXML)
        $response = $this->actingAs($this->buatAdmin())->get('/admin/dashboard/export');
        $response->assertOk();
        $this->assertSame(
            'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet',
            $response->headers->get('Content-Type')
        );
        $this->assertStringContainsString('laporan-dashboard-klikberes-', (string) $response->headers->get('Content-Disposition'));
        $this->assertStringContainsString('.xlsx', (string) $response->headers->get('Content-Disposition'));

        $binary = (string) $response->getContent();
        $this->assertStringStartsWith("PK\x03\x04", $binary);
        $this->assertGreaterThan(500, strlen($binary));

        // Pastikan seluruh berkas internal OpenXML ada di central directory ZIP
        $this->assertStringContainsString('[Content_Types].xml', $binary);
        $this->assertStringContainsString('xl/workbook.xml', $binary);
        $this->assertStringContainsString('xl/worksheets/sheet1.xml', $binary);
        $this->assertStringContainsString('xl/worksheets/sheet2.xml', $binary);
        $this->assertStringContainsString('xl/worksheets/sheet3.xml', $binary);
        $this->assertStringContainsString('xl/worksheets/sheet4.xml', $binary);
    }
}
