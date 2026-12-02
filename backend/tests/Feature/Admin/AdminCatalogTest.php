<?php

namespace Tests\Feature\Admin;

use App\Models\Order;
use App\Models\PropertySize;
use App\Models\PropertyType;
use App\Models\Service;
use App\Models\ServiceCategory;
use App\Models\ServicePrice;
use App\Models\User;
use App\Support\OrderStatus;
use Database\Seeders\MasterDataSeeder;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Http\UploadedFile;
use Illuminate\Support\Facades\Hash;
use Illuminate\Support\Facades\Storage;
use Tests\TestCase;

// Tes CRUD katalog & properti di Admin Dashboard: upload foto kategori, harga inline di Jasa,
// hapus aman (B-12), penghapusan menu Harga Jasa & Add-on, serta dampaknya ke API publik.
class AdminCatalogTest extends TestCase
{
    use RefreshDatabase;

    private User $admin;

    protected function setUp(): void
    {
        parent::setUp();
        $this->seed(MasterDataSeeder::class);

        $this->admin = User::create([
            'full_name' => 'Admin Tes',
            'phone' => '081200000001',
            'password' => Hash::make('admin12345'),
            'role' => 'admin',
            'account_status' => 'active',
        ]);
    }

    private function masuk(): void
    {
        $this->actingAs($this->admin);
    }

    // Halaman daftar master aktif => teks yang pasti ada dari data seeder
    private function halaman(): array
    {
        return [
            '/admin/service-categories' => 'Kebersihan Rumah',
            '/admin/services' => 'Home Cleaning',
            '/admin/property-types' => 'Apartemen',
            '/admin/property-sizes' => 'Rumah Sedang',
        ];
    }

    private function jasa(string $nama): Service
    {
        return Service::where('service_name', $nama)->firstOrFail();
    }

    private function ukuran(string $nama): PropertySize
    {
        return PropertySize::where('size_name', $nama)->firstOrFail();
    }

    private function buatOrder(Service $service, PropertySize $size): Order
    {
        return Order::create([
            'order_code' => 'JR-CAT' . str_pad((string) (Order::count() + 1), 4, '0', STR_PAD_LEFT),
            'service_id' => $service->id,
            'property_size_id' => $size->id,
            'scheduled_at' => now()->addDay()->setTime(10, 0),
            'duration_minutes' => 120,
            'customer_name' => 'Budi Uji',
            'customer_phone' => '081311111111',
            'service_address' => 'Jl. Contoh No. 1, Bekasi',
            'service_price' => 150000,
            'addons_total' => 0,
            'total_price' => 150000,
            'order_status' => OrderStatus::CONFIRMED,
        ]);
    }

    public function test_hanya_admin_yang_bisa_membuka_halaman_master(): void
    {
        foreach (array_keys($this->halaman()) as $url) {
            $this->get($url)->assertRedirect(route('admin.login'));
        }

        $customer = User::create([
            'full_name' => 'Customer Tes',
            'phone' => '081200000011',
            'password' => Hash::make('rahasia123'),
            'role' => 'customer',
            'account_status' => 'active',
        ]);

        foreach (array_keys($this->halaman()) as $url) {
            $this->actingAs($customer)->get($url)->assertStatus(403);
        }

        $this->actingAs($customer)
            ->post('/admin/service-categories', ['category_name' => 'Kategori Gelap'])
            ->assertStatus(403);
        $this->assertDatabaseMissing('service_categories', ['category_name' => 'Kategori Gelap']);
    }

    public function test_halaman_daftar_tampil_dan_menu_harga_jasa_serta_addon_dihapus_dari_sidebar(): void
    {
        $this->masuk();

        foreach ($this->halaman() as $url => $teks) {
            $this->get($url)->assertOk()->assertSee($teks);
        }

        // Harga ringkas tampil langsung di tabel Jasa
        $this->get('/admin/services')
            ->assertOk()
            ->assertSee('Rp 80.000 – Rp 200.000')
            ->assertSee('(6 ukuran)');

        // Sidebar menampilkan 4 menu katalog tanpa Harga Jasa & Add-on
        $this->get('/admin/dashboard')
            ->assertOk()
            ->assertSee('Kategori Jasa')
            ->assertSee('Jenis Properti')
            ->assertSee('Ukuran Properti')
            ->assertDontSee('Harga Jasa')
            ->assertDontSee('>Add-on<', false);

        // Rute lama service-prices dialihkan ke halaman Jasa
        $this->get('/admin/service-prices')->assertRedirect('/admin/services');
        $this->get('/admin/service-addons')->assertStatus(404);
    }

    public function test_admin_membuat_mengubah_dan_menghapus_foto_kategori_serta_tampil_di_api(): void
    {
        Storage::fake('public');
        $this->masuk();

        $this->get('/admin/service-categories/create')
            ->assertOk()
            ->assertSee('Nama kategori')
            ->assertSee('multipart/form-data');

        // Buat kategori baru dengan upload foto
        $this->post('/admin/service-categories', [
            'category_name' => 'Pembersihan Elektronik',
            'description' => 'Cuci AC, kulkas, dan mesin cuci.',
            'photo' => UploadedFile::fake()->image('elektronik.jpg', 400, 300),
        ])->assertRedirect('/admin/service-categories');

        $kat = ServiceCategory::where('category_name', 'Pembersihan Elektronik')->firstOrFail();
        $this->assertNotNull($kat->image_path);
        Storage::disk('public')->assertExists($kat->image_path);

        // API publik mengembalikan image_url dan endpoint /photo menyajikan gambar 200
        $apiList = $this->getJson('/api/service-categories')->assertOk()->json('data');
        $itemApi = collect($apiList)->firstWhere('id', $kat->id);
        $this->assertNotNull($itemApi['image_url']);
        $this->assertStringContainsString("/api/service-categories/{$kat->id}/photo", $itemApi['image_url']);
        $this->get("/api/service-categories/{$kat->id}/photo")->assertOk();

        // Ganti foto dengan foto baru -> foto lama terhapus
        $oldPath = $kat->image_path;
        $this->put("/admin/service-categories/{$kat->id}", [
            'category_name' => 'Pembersihan Elektronik Rumah',
            'description' => 'Perawatan elektronik rumah.',
            'photo' => UploadedFile::fake()->image('elektronik-baru.png', 400, 300),
        ])->assertRedirect('/admin/service-categories');

        $kat->refresh();
        $this->assertNotSame($oldPath, $kat->image_path);
        Storage::disk('public')->assertMissing($oldPath);
        Storage::disk('public')->assertExists($kat->image_path);

        // Hapus foto lewat checkbox remove_photo
        $pathToRemove = $kat->image_path;
        $this->put("/admin/service-categories/{$kat->id}", [
            'category_name' => 'Pembersihan Elektronik Rumah',
            'description' => 'Tanpa foto.',
            'remove_photo' => '1',
        ])->assertRedirect('/admin/service-categories');

        $kat->refresh();
        $this->assertNull($kat->image_path);
        Storage::disk('public')->assertMissing($pathToRemove);
        $this->get("/api/service-categories/{$kat->id}/photo")->assertStatus(404);

        // Validasi nama kosong, nama dobel, dan berkas bukan gambar ditolak
        $this->from('/admin/service-categories/create')
            ->post('/admin/service-categories', ['category_name' => ''])
            ->assertRedirect('/admin/service-categories/create')
            ->assertSessionHasErrors('category_name');

        $this->from('/admin/service-categories/create')
            ->post('/admin/service-categories', ['category_name' => 'Pembersihan Elektronik Rumah'])
            ->assertSessionHasErrors('category_name');

        $this->from('/admin/service-categories/create')
            ->post('/admin/service-categories', [
                'category_name' => 'Kategori Dokumen',
                'photo' => UploadedFile::fake()->create('bukan-gambar.pdf', 100, 'application/pdf'),
            ])
            ->assertSessionHasErrors('photo');
    }

    public function test_hapus_kategori_menolak_jika_punya_jasa_dan_menghapus_foto_jika_kosong(): void
    {
        Storage::fake('public');
        $this->masuk();

        // Kategori yang masih punya jasa tidak boleh dihapus
        $katPohon = ServiceCategory::where('category_name', 'Perawatan Pohon')->firstOrFail();
        $this->delete("/admin/service-categories/{$katPohon->id}")
            ->assertRedirect('/admin/service-categories')
            ->assertSessionHas('error');
        $this->assertDatabaseHas('service_categories', ['id' => $katPohon->id]);

        // Kategori kosong dengan foto kustom bisa dihapus beserta berkas fotonya
        $this->post('/admin/service-categories', [
            'category_name' => 'Kategori Sementara',
            'photo' => UploadedFile::fake()->image('sementara.jpg', 200, 200),
        ])->assertRedirect('/admin/service-categories');

        $kosong = ServiceCategory::where('category_name', 'Kategori Sementara')->firstOrFail();
        $storedPath = $kosong->image_path;
        Storage::disk('public')->assertExists($storedPath);

        $this->delete("/admin/service-categories/{$kosong->id}")
            ->assertRedirect('/admin/service-categories')
            ->assertSessionHas('success');
        $this->assertDatabaseMissing('service_categories', ['id' => $kosong->id]);
        Storage::disk('public')->assertMissing($storedPath);
    }

    public function test_menonaktifkan_kategori_dari_admin_menutup_jasanya_di_api_katalog(): void
    {
        $home = $this->jasa('Home Cleaning');
        $this->getJson("/api/services/{$home->id}")->assertOk();

        $this->masuk();
        $this->patch("/admin/service-categories/{$home->category_id}/toggle");

        $this->getJson("/api/services/{$home->id}")->assertStatus(404);

        $this->patch("/admin/service-categories/{$home->category_id}/toggle");
        $this->getJson("/api/services/{$home->id}")->assertOk();
    }

    public function test_admin_membuat_jasa_beserta_harga_inline_dan_quote_langsung_mengikuti(): void
    {
        $this->masuk();
        $taman = ServiceCategory::where('category_name', 'Perawatan Taman')->firstOrFail();
        $kecil = $this->ukuran('Rumah Kecil');
        $sedang = $this->ukuran('Rumah Sedang');
        $aptKecil = $this->ukuran('Apartemen Kecil');

        $this->get('/admin/services/create')
            ->assertOk()
            ->assertSee('Harga per Ukuran Properti')
            ->assertSee('Rumah Kecil')
            ->assertSee('Apartemen Kecil')
            ->assertSee('Apartemen Sedang')
            ->assertSee('Apartemen Besar');

        // Tambah jasa sekaligus harga untuk 2 ukuran secara atomik
        $this->post('/admin/services', [
            'category_id' => $taman->id,
            'service_name' => 'Pembersihan Kolam',
            'description' => 'Kuras kolam.',
            'duration_minutes' => 90,
            'prices' => [
                $kecil->id => '85000',
                $sedang->id => '135000',
                $aptKecil->id => '',
            ],
        ])->assertRedirect('/admin/services');

        $kolam = $this->jasa('Pembersihan Kolam');
        $this->assertDatabaseHas('service_prices', [
            'service_id' => $kolam->id,
            'property_size_id' => $kecil->id,
            'price' => 85000,
            'is_active' => 1,
        ]);
        $this->assertDatabaseHas('service_prices', [
            'service_id' => $kolam->id,
            'property_size_id' => $sedang->id,
            'price' => 135000,
            'is_active' => 1,
        ]);
        $this->assertDatabaseMissing('service_prices', [
            'service_id' => $kolam->id,
            'property_size_id' => $aptKecil->id,
        ]);

        // Index menampilkan rentang harga
        $this->get('/admin/services')
            ->assertOk()
            ->assertSee('Rp 85.000 – Rp 135.000')
            ->assertSee('(2 ukuran)');

        // Quote memakai harga yang baru dibuat lewat form jasa (A-4)
        $this->postJson('/api/orders/quote', [
            'service_id' => $kolam->id,
            'property_size_id' => $sedang->id,
        ])->assertOk()->assertJsonPath('data.pricing.total_price', 135000);

        // Ubah harga Home Cleaning langsung lewat form Edit Jasa
        $home = $this->jasa('Home Cleaning');
        $this->get("/admin/services/{$home->id}/edit")->assertOk()->assertSee('150000');

        $this->put("/admin/services/{$home->id}", [
            'category_id' => $home->category_id,
            'service_name' => 'Home Cleaning',
            'description' => $home->description,
            'duration_minutes' => 120,
            'prices' => [
                $sedang->id => '175000',
            ],
        ])->assertRedirect('/admin/services');

        $this->postJson('/api/orders/quote', [
            'service_id' => $home->id,
            'property_size_id' => $sedang->id,
        ])->assertOk()->assertJsonPath('data.pricing.total_price', 175000);

        // Kosongkan harga yang belum dipakai order -> terhapus dan quote menolak 422
        $this->put("/admin/services/{$kolam->id}", [
            'category_id' => $taman->id,
            'service_name' => 'Pembersihan Kolam',
            'duration_minutes' => 90,
            'prices' => [
                $kecil->id => '85000',
                $sedang->id => '',
            ],
        ])->assertRedirect('/admin/services');

        $this->assertDatabaseMissing('service_prices', [
            'service_id' => $kolam->id,
            'property_size_id' => $sedang->id,
        ]);
        $this->postJson('/api/orders/quote', [
            'service_id' => $kolam->id,
            'property_size_id' => $sedang->id,
        ])->assertStatus(422);

        // Kosongkan harga yang SUDAH dipakai order -> dinonaktifkan (B-12), bukan dihapus
        $this->buatOrder($kolam, $kecil);
        $this->put("/admin/services/{$kolam->id}", [
            'category_id' => $taman->id,
            'service_name' => 'Pembersihan Kolam',
            'duration_minutes' => 90,
            'prices' => [
                $kecil->id => '',
            ],
        ])->assertRedirect('/admin/services');

        $this->assertDatabaseHas('service_prices', [
            'service_id' => $kolam->id,
            'property_size_id' => $kecil->id,
            'is_active' => 0,
        ]);

        // Validasi harga tidak valid ditolak
        foreach ([0, 'abc', 200000000] as $salah) {
            $this->from("/admin/services/{$home->id}/edit")
                ->put("/admin/services/{$home->id}", [
                    'category_id' => $home->category_id,
                    'service_name' => 'Home Cleaning',
                    'prices' => [$sedang->id => $salah],
                ])
                ->assertSessionHasErrors("prices.{$sedang->id}");
        }
        $this->assertSame(
            175000,
            ServicePrice::where('service_id', $home->id)->where('property_size_id', $sedang->id)->value('price')
        );
    }

    public function test_hapus_jasa_menolak_yang_dipakai_order_dan_menghapus_yang_belum_dipakai(): void
    {
        $this->masuk();
        $home = $this->jasa('Home Cleaning');
        $sedang = $this->ukuran('Rumah Sedang');
        $this->buatOrder($home, $sedang);

        // Sudah dipakai pesanan -> tolak dengan flash error
        $this->delete("/admin/services/{$home->id}")
            ->assertRedirect('/admin/services')
            ->assertSessionHas('error');
        $this->assertDatabaseHas('services', ['id' => $home->id]);

        // Jasa yang belum pernah dipesan (meski punya service_prices & service_addons) -> terhapus bersih
        $lawn = $this->jasa('Lawn Mowing');
        $this->delete("/admin/services/{$lawn->id}")
            ->assertRedirect('/admin/services')
            ->assertSessionHas('success');
        $this->assertDatabaseMissing('services', ['id' => $lawn->id]);
        $this->assertDatabaseMissing('service_prices', ['service_id' => $lawn->id]);
    }

    public function test_jenis_dan_ukuran_properti_validasi_nonaktif_dan_hapus_aman(): void
    {
        $this->masuk();

        $this->post('/admin/property-types', ['type_name' => 'Ruko'])->assertRedirect('/admin/property-types');
        $ruko = PropertyType::where('type_name', 'Ruko')->firstOrFail();

        $this->from('/admin/property-types/create')
            ->post('/admin/property-types', ['type_name' => 'Ruko'])
            ->assertSessionHasErrors('type_name');

        $this->post('/admin/property-sizes', [
            'property_type_id' => $ruko->id,
            'size_name' => 'Ruko Kecil',
            'min_area' => 20,
            'max_area' => 50,
        ])->assertRedirect('/admin/property-sizes');

        $rukoKecil = PropertySize::where('size_name', 'Ruko Kecil')->firstOrFail();

        // Luas maksimum lebih kecil dari minimum ditolak
        $this->from('/admin/property-sizes/create')
            ->post('/admin/property-sizes', [
                'property_type_id' => $ruko->id,
                'size_name' => 'Ruko Salah',
                'min_area' => 50,
                'max_area' => 20,
            ])
            ->assertSessionHasErrors('max_area');

        // Jenis properti yang masih punya ukuran ditolak dihapus
        $this->delete("/admin/property-types/{$ruko->id}")
            ->assertRedirect('/admin/property-types')
            ->assertSessionHas('error');
        $this->assertDatabaseHas('property_types', ['id' => $ruko->id]);

        // Ukuran properti yang sudah dipakai order ditolak dihapus
        $sedang = $this->ukuran('Rumah Sedang');
        $this->buatOrder($this->jasa('Home Cleaning'), $sedang);
        $this->delete("/admin/property-sizes/{$sedang->id}")
            ->assertRedirect('/admin/property-sizes')
            ->assertSessionHas('error');
        $this->assertDatabaseHas('property_sizes', ['id' => $sedang->id]);

        // Ukuran belum dipakai bisa dihapus, lalu jenis propertinya yang sudah kosong bisa dihapus
        $this->delete("/admin/property-sizes/{$rukoKecil->id}")
            ->assertRedirect('/admin/property-sizes')
            ->assertSessionHas('success');
        $this->assertDatabaseMissing('property_sizes', ['id' => $rukoKecil->id]);

        $this->delete("/admin/property-types/{$ruko->id}")
            ->assertRedirect('/admin/property-types')
            ->assertSessionHas('success');
        $this->assertDatabaseMissing('property_types', ['id' => $ruko->id]);

        // Toggle jenis properti tetap memengaruhi API publik
        $apartemen = PropertyType::where('type_name', 'Apartemen')->firstOrFail();
        $nama = fn() => collect($this->getJson('/api/property-types')->assertOk()->json('data'))->pluck('type_name');
        $this->assertTrue($nama()->contains('Apartemen'));

        $this->patch("/admin/property-types/{$apartemen->id}/toggle")->assertRedirect('/admin/property-types');
        $this->assertFalse($nama()->contains('Apartemen'));
    }
}
