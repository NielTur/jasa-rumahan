<?php

namespace Database\Seeders;

use Illuminate\Database\Seeder;

class DatabaseSeeder extends Seeder
{
    public function run(): void
    {
        // Urutan penting: master dasar -> katalog Bahasa Indonesia lengkap -> akun demo
        $this->call([
            MasterDataSeeder::class,
            IndonesianCatalogSeeder::class,
            DemoAccountSeeder::class,
        ]);
    }
}
