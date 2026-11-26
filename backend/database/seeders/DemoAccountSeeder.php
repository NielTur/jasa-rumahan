<?php

namespace Database\Seeders;

use App\Models\CustomerAddress;
use App\Models\MitraAvailability;
use App\Models\MitraProfile;
use App\Models\Service;
use App\Models\User;
use Illuminate\Database\Seeder;
use Illuminate\Support\Facades\Hash;

// Akun demo supaya demo tidak bergantung input manual (B-14).
// Semua password demo: password123 (HANYA untuk demo lokal)
class DemoAccountSeeder extends Seeder
{
    public function run(): void
    {
        $password = Hash::make('password123');

        // --- Admin ---
        User::create([
            'full_name' => 'Admin Jasa Rumahan',
            'phone' => '081200000001',
            'password' => $password,
            'role' => 'admin',
            'account_status' => 'active',
        ]);

        // --- 2 Customer + alamat utama ---
        $customers = [
            ['Budi Santoso', '081200000011', 'Rumah', 'Jawa Barat', 'Kab. Bekasi', 'Jl. Mawar Blok A3 No. 12, Bekasi Timur'],
            ['Siti Aminah', '081200000012', 'Apartemen', 'DKI Jakarta', 'Jakarta Timur', 'Apartemen Sentra Timur Tower Green Lt. 8 No. 12'],
        ];

        foreach ($customers as [$nama, $telp, $label, $provinsi, $kota, $alamat]) {
            $user = User::create([
                'full_name' => $nama,
                'phone' => $telp,
                'password' => $password,
                'role' => 'customer',
                'account_status' => 'active',
            ]);

            CustomerAddress::create([
                'customer_id' => $user->id,
                'address_label' => $label,
                'recipient_name' => $nama,
                'recipient_phone' => $telp,
                'full_address' => $alamat,
                'city' => $kota,
                'province' => $provinsi,
                'postal_code' => null,
                'is_primary' => true,
            ]);
        }

        // --- 3 Mitra (approved, masing-masing maks 5 jasa aktif sesuai CR-20) ---
        $allServices = Service::where('is_active', true)->orderBy('id')->get()->values();

        $slice1 = $allServices->slice(0, 5);
        $slice2 = $allServices->slice(2, 5);
        $slice3 = $allServices->slice(0, min(5, $allServices->count()));

        $mitras = [
            ['Andi Pratama', '081200000021', 'Bekasi dan sekitarnya', $slice1],
            ['Dewi Lestari', '081200000022', 'Bekasi dan Jakarta Timur', $slice2->isEmpty() ? $slice1 : $slice2],
            ['Rudi Hartono', '081200000023', 'Bekasi, Bogor, Depok', $slice3],
        ];

        foreach ($mitras as [$nama, $telp, $area, $jasaList]) {
            $user = User::create([
                'full_name' => $nama,
                'phone' => $telp,
                'password' => $password,
                'role' => 'mitra',
                'account_status' => 'active',
            ]);

            $profil = MitraProfile::create([
                'user_id' => $user->id,
                'bio' => null,
                'service_area' => $area,
                'verification_status' => 'approved',
                'is_available' => true,
            ]);

            foreach ($jasaList as $jasa) {
                $profil->services()->attach($jasa->id, ['status' => 'active']);
            }

            // Jadwal operasional: setiap hari 08.00-20.00 (0 = Minggu ... 6 = Sabtu)
            for ($hari = 0; $hari <= 6; $hari++) {
                MitraAvailability::create([
                    'mitra_id' => $profil->id,
                    'day_of_week' => $hari,
                    'start_time' => '08:00:00',
                    'end_time' => '20:00:00',
                    'is_active' => true,
                ]);
            }
        }
    }
}
