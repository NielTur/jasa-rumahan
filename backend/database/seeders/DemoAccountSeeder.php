<?php

namespace Database\Seeders;

use App\Models\CustomerAddress;
use App\Models\MitraAvailability;
use App\Models\MitraProfile;
use App\Models\Service;
use App\Models\User;
use Illuminate\Database\Seeder;
use Illuminate\Support\Facades\Hash;
use Illuminate\Support\Facades\Storage;

// Akun demo supaya demo tidak bergantung input manual (B-14).
// Semua password demo: password123 (HANYA untuk demo lokal).
// PENTING: Tidak ada rating dummy di seeder — semua mitra mulai dengan total_reviews = 0 & average_rating = null.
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

        // --- 3 Mitra (approved, masing-masing maks 5 jasa aktif sesuai CR-20 + foto profil avatar default) ---
        $allServices = Service::where('is_active', true)->orderBy('id')->get()->values();

        $slice1 = $allServices->slice(0, 5);
        $slice2 = $allServices->slice(2, 5);
        $slice3 = $allServices->slice(0, min(5, $allServices->count()));

        $mitras = [
            ['Andi Pratama', '081200000021', 'Bekasi dan sekitarnya', $slice1, 'mitra-photos/demo-andi-pratama.png', [27, 67, 50], [216, 243, 220]],
            ['Dewi Lestari', '081200000022', 'Bekasi dan Jakarta Timur', $slice2->isEmpty() ? $slice1 : $slice2, 'mitra-photos/demo-dewi-lestari.png', [45, 106, 79], [238, 249, 240]],
            ['Rudi Hartono', '081200000023', 'Bekasi, Bogor, Depok', $slice3, 'mitra-photos/demo-rudi-hartono.png', [52, 92, 74], [242, 237, 228]],
        ];

        foreach ($mitras as [$nama, $telp, $area, $jasaList, $photoPath, $bgRgb, $fgRgb]) {
            $this->ensureAvatarFile($photoPath, $bgRgb, $fgRgb);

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
                'profile_photo_path' => $photoPath,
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

    // Buat gambar PNG 200x200 avatar siluet rapi secara lokal tanpa internet (GD + fallback PNG murni).
    private function ensureAvatarFile(string $path, array $bgRgb, array $fgRgb): void
    {
        if (Storage::disk('public')->exists($path)) {
            return;
        }

        $png = $this->renderAvatarPng($bgRgb, $fgRgb);
        Storage::disk('public')->put($path, $png);
    }

    private function renderAvatarPng(array $bgRgb, array $fgRgb): string
    {
        if (function_exists('imagecreatetruecolor')) {
            $size = 200;
            $img = imagecreatetruecolor($size, $size);
            $bg = imagecolorallocate($img, $bgRgb[0], $bgRgb[1], $bgRgb[2]);
            $fg = imagecolorallocate($img, $fgRgb[0], $fgRgb[1], $fgRgb[2]);
            $accent = imagecolorallocate($img, 82, 183, 136);

            imagefilledrectangle($img, 0, 0, $size, $size, $bg);
            // Lingkaran aksen halus di sudut atas
            imagefilledellipse($img, 175, 25, 110, 110, $accent);
            // Siluet kepala & bahu agar terlihat rapi di bingkai avatar lingkaran
            imagefilledellipse($img, 100, 76, 66, 66, $fg);
            imagefilledellipse($img, 100, 182, 138, 112, $fg);

            ob_start();
            imagepng($img);
            $bytes = (string) ob_get_clean();
            imagedestroy($img);

            return $bytes;
        }

        // Fallback PNG valid 1x1 berwarna solid jika ekstensi GD tidak aktif
        $raw = "\x00" . chr($bgRgb[0]) . chr($bgRgb[1]) . chr($bgRgb[2]);
        $ihdr = pack('NNCCCCC', 1, 1, 8, 2, 0, 0, 0);
        $idat = gzcompress($raw, 6);

        return "\x89PNG\r\n\x1A\n"
            . $this->pngChunk('IHDR', $ihdr)
            . $this->pngChunk('IDAT', $idat)
            . $this->pngChunk('IEND', '');
    }

    private function pngChunk(string $type, string $data): string
    {
        return pack('N', strlen($data)) . $type . $data . pack('N', crc32($type . $data));
    }
}
