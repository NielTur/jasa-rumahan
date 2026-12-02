<?php

namespace Database\Seeders;

use App\Models\PropertySize;
use App\Models\Service;
use App\Models\ServiceAddon;
use App\Models\ServiceCategory;
use App\Models\ServicePrice;
use Illuminate\Database\Seeder;

// CR-20: Katalog layanan berbahasa Indonesia dengan banyak pilihan per kategori,
// menggantikan konsep add-on opsional menjadi pilihan layanan jasa mandiri.
class IndonesianCatalogSeeder extends Seeder
{
    public function run(): void
    {
        $katBersih = ServiceCategory::where('category_name', 'Kebersihan Rumah')->first();
        if ($katBersih) {
            $katBersih->update([
                'category_name' => 'Bersih-Bersih Rumah',
                'description' => 'Layanan kebersihan menyeluruh dalam ruangan dan perabot rumah.',
                'image_path' => $katBersih->image_path ?: 'service-categories/service_home_cleaning.jpg',
            ]);
        } else {
            $katBersih = ServiceCategory::firstOrCreate(
                ['category_name' => 'Bersih-Bersih Rumah'],
                [
                    'description' => 'Layanan kebersihan menyeluruh dalam ruangan dan perabot rumah.',
                    'image_path' => 'service-categories/service_home_cleaning.jpg',
                    'is_active' => true,
                ]
            );
            if (!$katBersih->image_path) {
                $katBersih->update(['image_path' => 'service-categories/service_home_cleaning.jpg']);
            }
        }

        $katRumput = ServiceCategory::where('category_name', 'Perawatan Taman')->first();
        if ($katRumput) {
            $katRumput->update([
                'category_name' => 'Pemotongan Rumput',
                'description' => 'Perawatan halaman rumput, taman rumah, dan pembersihan semak.',
                'image_path' => $katRumput->image_path ?: 'service-categories/service_lawn_mowing.jpg',
            ]);
        } else {
            $katRumput = ServiceCategory::firstOrCreate(
                ['category_name' => 'Pemotongan Rumput'],
                [
                    'description' => 'Perawatan halaman rumput, taman rumah, dan pembersihan semak.',
                    'image_path' => 'service-categories/service_lawn_mowing.jpg',
                    'is_active' => true,
                ]
            );
            if (!$katRumput->image_path) {
                $katRumput->update(['image_path' => 'service-categories/service_lawn_mowing.jpg']);
            }
        }

        $katPohon = ServiceCategory::where('category_name', 'Perawatan Pohon')->first();
        if ($katPohon) {
            $katPohon->update([
                'category_name' => 'Pemangkasan Pohon',
                'description' => 'Pemangkasan dahan, perapian pohon hias, dan angkut ranting.',
                'image_path' => $katPohon->image_path ?: 'service-categories/service_tree_trimming.jpg',
            ]);
        } else {
            $katPohon = ServiceCategory::firstOrCreate(
                ['category_name' => 'Pemangkasan Pohon'],
                [
                    'description' => 'Pemangkasan dahan, perapian pohon hias, dan angkut ranting.',
                    'image_path' => 'service-categories/service_tree_trimming.jpg',
                    'is_active' => true,
                ]
            );
            if (!$katPohon->image_path) {
                $katPohon->update(['image_path' => 'service-categories/service_tree_trimming.jpg']);
            }
        }

        // Ubah 3 jasa awal ke Bahasa Indonesia
        Service::where('service_name', 'Home Cleaning')->update([
            'service_name' => 'Bersih Rumah Menyeluruh',
            'description' => 'Pembersihan lengkap ruang keluarga, kamar tidur, dapur, dan kamar mandi.',
            'duration_minutes' => 120,
        ]);
        Service::where('service_name', 'Lawn Mowing')->update([
            'service_name' => 'Pemotongan Rumput Halaman',
            'description' => 'Pemotongan dan perapian rumput halaman rumah hingga rata dan bersih.',
            'duration_minutes' => 120,
        ]);
        Service::where('service_name', 'Tree Trimming')->update([
            'service_name' => 'Pemangkasan Pohon & Ranting',
            'description' => 'Pemangkasan dahan dan ranting pohon agar rapi serta aman.',
            'duration_minutes' => 120,
        ]);

        // Nonaktifkan seluruh add-on lama karena sudah dijadikan layanan katalog mandiri
        ServiceAddon::query()->update(['is_active' => false]);

        $rumahKecil = PropertySize::where('size_name', 'Rumah Kecil')->first();
        $rumahSedang = PropertySize::where('size_name', 'Rumah Sedang')->first();
        $rumahBesar = PropertySize::where('size_name', 'Rumah Besar')->first();
        $aptKecil = PropertySize::where('size_name', 'Apartemen Kecil')->first();
        $aptSedang = PropertySize::where('size_name', 'Apartemen Sedang')->first();
        $aptBesar = PropertySize::where('size_name', 'Apartemen Besar')->first();

        // Tambahan layanan katalog agar tiap kategori punya banyak variasi pilihan
        $extraServices = [
            // Kategori 1: Bersih-Bersih Rumah
            [
                'category_id' => $katBersih->id,
                'service_name' => 'Menyapu & Mengepel Lantai',
                'description' => 'Penyapuan debu menyeluruh dan pengepelan lantai dengan cairan higienis.',
                'duration_minutes' => 120,
                'prices' => [
                    [$rumahKecil, 75000],
                    [$rumahSedang, 110000],
                    [$rumahBesar, 150000],
                    [$aptKecil, 65000],
                    [$aptSedang, 95000],
                    [$aptBesar, 130000],
                ],
            ],
            [
                'category_id' => $katBersih->id,
                'service_name' => 'Membersihkan Barang & Perabot',
                'description' => 'Pembersihan debu lemari, meja, rak, kaca jendela, dan perabot rumah.',
                'duration_minutes' => 120,
                'prices' => [
                    [$rumahKecil, 80000],
                    [$rumahSedang, 115000],
                    [$rumahBesar, 160000],
                    [$aptKecil, 70000],
                    [$aptSedang, 100000],
                    [$aptBesar, 135000],
                ],
            ],
            [
                'category_id' => $katBersih->id,
                'service_name' => 'Pembersihan Sofa & Kasur',
                'description' => 'Vakum debu, tungau, dan pembersihan noda ringan pada sofa serta kasur.',
                'duration_minutes' => 120,
                'prices' => [
                    [$rumahKecil, 95000],
                    [$rumahSedang, 135000],
                    [$rumahBesar, 185000],
                    [$aptKecil, 85000],
                    [$aptSedang, 120000],
                    [$aptBesar, 160000],
                ],
            ],
            [
                'category_id' => $katBersih->id,
                'service_name' => 'Pembersihan Dapur & Kulkas',
                'description' => 'Pembersihan area kompor, wastafel, meja dapur, dan bagian dalam kulkas.',
                'duration_minutes' => 120,
                'prices' => [
                    [$rumahKecil, 90000],
                    [$rumahSedang, 130000],
                    [$rumahBesar, 175000],
                    [$aptKecil, 80000],
                    [$aptSedang, 115000],
                    [$aptBesar, 155000],
                ],
            ],

            // Kategori 2: Pemotongan Rumput
            [
                'category_id' => $katRumput->id,
                'service_name' => 'Perapian Taman & Semak Hias',
                'description' => 'pencabutan gulma liar, pembentukan semak hias, dan penyapuan taman.',
                'duration_minutes' => 120,
                'prices' => [
                    [$rumahKecil, 90000],
                    [$rumahSedang, 140000],
                    [$rumahBesar, 220000],
                ],
            ],
            [
                'category_id' => $katRumput->id,
                'service_name' => 'Pembersihan & Buang Sampah Rumput',
                'description' => 'Pengumpulan potongan rumput kering, daun gugur, dan pengemasan rapi.',
                'duration_minutes' => 120,
                'prices' => [
                    [$rumahKecil, 65000],
                    [$rumahSedang, 95000],
                    [$rumahBesar, 140000],
                ],
            ],

            // Kategori 3: Pemangkasan Pohon
            [
                'category_id' => $katPohon->id,
                'service_name' => 'Tebang Rapi & Angkut Ranting',
                'description' => 'Pemotongan cabang pohon berlebih beserta perapian dan pengikatan ranting.',
                'duration_minutes' => 120,
                'prices' => [
                    [$rumahKecil, 180000],
                    [$rumahSedang, 290000],
                    [$rumahBesar, 450000],
                ],
            ],
        ];

        foreach ($extraServices as $row) {
            $service = Service::updateOrCreate(
                ['service_name' => $row['service_name']],
                [
                    'category_id' => $row['category_id'],
                    'description' => ucfirst($row['description']),
                    'duration_minutes' => $row['duration_minutes'],
                    'is_active' => true,
                ]
            );

            foreach ($row['prices'] as [$size, $price]) {
                if (!$size) {
                    continue;
                }
                ServicePrice::updateOrCreate(
                    [
                        'service_id' => $service->id,
                        'property_size_id' => $size->id,
                    ],
                    [
                        'price' => $price,
                        'is_active' => true,
                    ]
                );
            }
        }
    }
}
