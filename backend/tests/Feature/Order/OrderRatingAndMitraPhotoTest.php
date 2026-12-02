<?php

namespace Tests\Feature\Order;

use App\Models\MitraProfile;
use App\Models\Order;
use App\Models\Rating;
use App\Models\User;
use App\Support\OrderStatus;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Http\UploadedFile;
use Illuminate\Support\Facades\Hash;
use Illuminate\Support\Facades\Storage;
use Tests\Concerns\BuildsMitraFixtures;
use Tests\TestCase;

// Tes Wave 2 (CR-32..CR-33): Foto profil wajib mitra, rating bintang real SQL (tanpa dummy),
// serta tampilan rating & avatar mitra pada Panel Admin (/admin/mitra).
class OrderRatingAndMitraPhotoTest extends TestCase
{
    use RefreshDatabase;
    use BuildsMitraFixtures;

    protected function setUp(): void
    {
        parent::setUp();
        Storage::fake('public');
        $this->seedFixtures();
    }

    private function fakePng(string $name = 'wajah.png'): UploadedFile
    {
        $png = base64_decode(
            'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk+M9QDwADhgGAWjR9awAAAABJRU5ErkJggg=='
        );

        return UploadedFile::fake()->createWithContent($name, $png);
    }

    public function test_daftar_mitra_wajib_foto_wajah_dan_foto_bisa_diakses_serta_diperbarui(): void
    {
        // Tanpa foto -> 422
        $this->postJson('/api/auth/register/mitra', [
            'full_name' => 'Fatur Mitra',
            'phone' => '081355500001',
            'password' => 'rahasia123',
            'password_confirmation' => 'rahasia123',
            'service_area' => 'Bekasi',
        ])->assertStatus(422)
            ->assertJsonValidationErrors(['profile_photo'])
            ->assertJsonPath('errors.profile_photo.0', 'Foto profil wajah wajib diunggah.');

        // Dengan foto wajah -> 201 + photo_url + average_rating null + total_reviews 0
        $reg = $this->post('/api/auth/register/mitra', [
            'full_name' => 'Fatur Mitra',
            'phone' => '081355500001',
            'password' => 'rahasia123',
            'password_confirmation' => 'rahasia123',
            'service_area' => 'Bekasi',
            'profile_photo' => $this->fakePng('wajah-awal.png'),
        ], ['Accept' => 'application/json'])
            ->assertStatus(201)
            ->assertJsonPath('data.user.average_rating', null)
            ->assertJsonPath('data.user.total_reviews', 0);

        $mitraId = (int) $reg->json('data.mitra_id');
        $token = (string) $reg->json('data.token');
        $mitra = MitraProfile::findOrFail($mitraId);
        $oldPath = $mitra->profile_photo_path;

        $this->assertNotNull($oldPath);
        Storage::disk('public')->assertExists($oldPath);

        // Endpoint foto publik mengembalikan berkas gambar (200)
        $this->get("/api/mitra/{$mitraId}/photo")->assertOk();

        // Mitra memperbarui foto profil -> foto lama dihapus, foto baru tersimpan
        $updated = $this->withToken($token)->post('/api/mitra/profile/photo', [
            'profile_photo' => $this->fakePng('wajah-baru.png'),
        ], ['Accept' => 'application/json'])
            ->assertOk()
            ->assertJsonPath('data.mitra_id', $mitraId)
            ->assertJsonPath('data.average_rating', null)
            ->assertJsonPath('data.total_reviews', 0);

        $mitra->refresh();
        $this->assertNotSame($oldPath, $mitra->profile_photo_path);
        Storage::disk('public')->assertMissing($oldPath);
        Storage::disk('public')->assertExists($mitra->profile_photo_path);
        $this->assertNotEmpty($updated->json('data.photo_url'));
    }

    public function test_rating_customer_dan_guest_agregasi_sql_nyata_serta_tampil_di_admin_mitra(): void
    {
        $mitra = $this->makeMitra('081355500010');
        $mitraKosong = $this->makeMitra('081355500011');

        $customer = User::create([
            'full_name' => 'Customer Rating',
            'phone' => '081355500020',
            'password' => Hash::make('rahasia123'),
            'role' => 'customer',
            'account_status' => 'active',
        ]);
        $customerToken = $customer->createToken('test')->plainTextToken;
        $mitraToken = $mitra->user->createToken('test')->plainTextToken;

        // 1. Order belum completed -> rating ditolak 409
        $orderBelumSelesai = $this->makeOrder(null, OrderStatus::MITRA_COMPLETED, $mitra);
        $orderBelumSelesai->update([
            'customer_id' => $customer->id,
            'customer_phone' => $customer->phone,
        ]);

        $this->withToken($customerToken)
            ->postJson("/api/orders/{$orderBelumSelesai->order_code}/rating", ['rating' => 5])
            ->assertStatus(409);

        // 2. Order completed milik customer login -> berhasil 201 (bintang 5)
        $order1 = $this->makeOrder(null, OrderStatus::COMPLETED, $mitra);
        $order1->update([
            'customer_id' => $customer->id,
            'customer_phone' => $customer->phone,
            'completed_at' => now(),
        ]);

        $this->withToken($customerToken)
            ->getJson("/api/orders/{$order1->order_code}")
            ->assertOk()
            ->assertJsonPath('data.can_rate', true)
            ->assertJsonPath('data.rating', null)
            ->assertJsonPath('data.mitra.average_rating', null)
            ->assertJsonPath('data.mitra.total_reviews', 0);

        $this->withToken($customerToken)
            ->postJson("/api/orders/{$order1->order_code}/rating", [
                'rating' => 5,
                'review' => 'Sangat bersih dan tepat waktu!',
            ])
            ->assertStatus(201)
            ->assertJsonPath('data.can_rate', false)
            ->assertJsonPath('data.rating.rating', 5)
            ->assertJsonPath('data.rating.review', 'Sangat bersih dan tepat waktu!')
            ->assertJsonPath('data.mitra.average_rating', 5)
            ->assertJsonPath('data.mitra.total_reviews', 1);

        // Rating ganda untuk order yang sama -> ditolak 409
        $this->withToken($customerToken)
            ->postJson("/api/orders/{$order1->order_code}/rating", ['rating' => 3])
            ->assertStatus(409);

        // 3. Order completed milik guest -> bisa rating pakai phone (bintang 4), rata-rata jadi 4.5 (2 ulasan)
        $orderGuest = $this->makeOrder(null, OrderStatus::COMPLETED, $mitra);
        $orderGuest->update([
            'customer_id' => null,
            'customer_phone' => '081355500099',
            'completed_at' => now(),
        ]);

        $this->postJson("/api/orders/{$orderGuest->order_code}/rating", [
            'phone' => '081355500099',
            'rating' => 4,
            'review' => 'Bagus dan ramah.',
        ])
            ->assertStatus(201)
            ->assertJsonPath('data.mitra.average_rating', 4.5)
            ->assertJsonPath('data.mitra.total_reviews', 2);

        $this->assertSame(2, Rating::where('mitra_id', $mitra->id)->count());

        // 4. Profil Mitra menampilkan agregasi SQL nyata (bersihkan cache guard antar token dalam satu tes)
        $this->app['auth']->forgetGuards();
        $this->withToken($mitraToken)
            ->getJson('/api/mitra/profile')
            ->assertOk()
            ->assertJsonPath('data.average_rating', 4.5)
            ->assertJsonPath('data.total_reviews', 2);

        // 5. Panel Admin /admin/mitra menampilkan 4.5 (2) untuk mitra ber-rating & "-" untuk mitra tanpa rating
        $admin = User::create([
            'full_name' => 'Admin Tes',
            'phone' => '081200000099',
            'password' => Hash::make('rahasia123'),
            'role' => 'admin',
            'account_status' => 'active',
        ]);

        $this->actingAs($admin)
            ->get('/admin/mitra')
            ->assertOk()
            ->assertSee('Rating')
            ->assertSee('4.5')
            ->assertSee('(2)')
            ->assertSee($mitraKosong->user->full_name)
            ->assertSee('>-<', false);
    }
}
