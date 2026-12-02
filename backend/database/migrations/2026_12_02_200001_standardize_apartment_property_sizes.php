<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Support\Facades\DB;

// CR-37: Seragamkan ukuran properti Apartemen menjadi 3 tingkat (Kecil, Sedang, Besar) seperti Rumah,
// secara non-destruktif & idempoten pada database existing tanpa menyentuh riwayat pesanan (B-2).
return new class extends Migration {
    public function up(): void
    {
        $apartemen = DB::table('property_types')
            ->where('type_name', 'Apartemen')
            ->first();

        if (!$apartemen) {
            return;
        }

        // 1. Apartemen Studio -> Apartemen Kecil (pertahankan ID agar FK orders & service_prices tetap utuh)
        $aptKecil = DB::table('property_sizes')
            ->where('property_type_id', $apartemen->id)
            ->where('size_name', 'Apartemen Kecil')
            ->first();

        if (!$aptKecil) {
            $aptStudio = DB::table('property_sizes')
                ->where('property_type_id', $apartemen->id)
                ->where('size_name', 'Apartemen Studio')
                ->first();

            if ($aptStudio) {
                DB::table('property_sizes')
                    ->where('id', $aptStudio->id)
                    ->update([
                        'size_name' => 'Apartemen Kecil',
                        'min_area' => 15,
                        'max_area' => 35,
                    ]);
            } else {
                DB::table('property_sizes')->insert([
                    'property_type_id' => $apartemen->id,
                    'size_name' => 'Apartemen Kecil',
                    'min_area' => 15,
                    'max_area' => 35,
                    'is_active' => true,
                ]);
            }
        }

        // 2. Apartemen 2 Kamar -> Apartemen Sedang (pertahankan ID agar FK orders & service_prices tetap utuh)
        $aptSedang = DB::table('property_sizes')
            ->where('property_type_id', $apartemen->id)
            ->where('size_name', 'Apartemen Sedang')
            ->first();

        if (!$aptSedang) {
            $apt2Kamar = DB::table('property_sizes')
                ->where('property_type_id', $apartemen->id)
                ->where('size_name', 'Apartemen 2 Kamar')
                ->first();

            if ($apt2Kamar) {
                DB::table('property_sizes')
                    ->where('id', $apt2Kamar->id)
                    ->update([
                        'size_name' => 'Apartemen Sedang',
                        'min_area' => 36,
                        'max_area' => 65,
                    ]);
                $aptSedangId = (int) $apt2Kamar->id;
            } else {
                $aptSedangId = (int) DB::table('property_sizes')->insertGetId([
                    'property_type_id' => $apartemen->id,
                    'size_name' => 'Apartemen Sedang',
                    'min_area' => 36,
                    'max_area' => 65,
                    'is_active' => true,
                ]);
            }
        } else {
            $aptSedangId = (int) $aptSedang->id;
        }

        // 3. Pastikan Apartemen Besar tersedia dan aktif
        $aptBesar = DB::table('property_sizes')
            ->where('property_type_id', $apartemen->id)
            ->where('size_name', 'Apartemen Besar')
            ->first();

        if (!$aptBesar) {
            $aptBesarId = (int) DB::table('property_sizes')->insertGetId([
                'property_type_id' => $apartemen->id,
                'size_name' => 'Apartemen Besar',
                'min_area' => 66,
                'max_area' => 150,
                'is_active' => true,
            ]);
        } else {
            $aptBesarId = (int) $aptBesar->id;
            if (!$aptBesar->is_active) {
                DB::table('property_sizes')
                    ->where('id', $aptBesarId)
                    ->update(['is_active' => true]);
            }
        }

        // 4. Isi harga Apartemen Besar (~1.35x harga Apartemen Sedang, dibulatkan ke kelipatan Rp 5.000)
        // untuk setiap layanan yang sudah melayani Apartemen Sedang namun belum punya harga Apartemen Besar.
        $sedangPrices = DB::table('service_prices')
            ->where('property_size_id', $aptSedangId)
            ->get();

        $now = now();
        foreach ($sedangPrices as $sp) {
            $exists = DB::table('service_prices')
                ->where('service_id', $sp->service_id)
                ->where('property_size_id', $aptBesarId)
                ->exists();

            if ($exists) {
                continue;
            }

            $sedangHarga = (int) round((float) $sp->price);
            $besarHarga = max(
                $sedangHarga + 5000,
                (int) (round(($sedangHarga * 1.35) / 5000) * 5000)
            );

            DB::table('service_prices')->insert([
                'service_id' => $sp->service_id,
                'property_size_id' => $aptBesarId,
                'price' => $besarHarga,
                'is_active' => (bool) $sp->is_active,
                'created_at' => $now,
                'updated_at' => $now,
            ]);
        }
    }

    public function down(): void
    {
        $apartemen = DB::table('property_types')
            ->where('type_name', 'Apartemen')
            ->first();

        if (!$apartemen) {
            return;
        }

        $aptBesar = DB::table('property_sizes')
            ->where('property_type_id', $apartemen->id)
            ->where('size_name', 'Apartemen Besar')
            ->first();

        if ($aptBesar && !DB::table('orders')->where('property_size_id', $aptBesar->id)->exists()) {
            DB::table('service_prices')->where('property_size_id', $aptBesar->id)->delete();
            DB::table('property_sizes')->where('id', $aptBesar->id)->delete();
        }

        DB::table('property_sizes')
            ->where('property_type_id', $apartemen->id)
            ->where('size_name', 'Apartemen Kecil')
            ->update([
                'size_name' => 'Apartemen Studio',
                'min_area' => 15,
                'max_area' => 30,
            ]);

        DB::table('property_sizes')
            ->where('property_type_id', $apartemen->id)
            ->where('size_name', 'Apartemen Sedang')
            ->update([
                'size_name' => 'Apartemen 2 Kamar',
                'min_area' => 31,
                'max_area' => 70,
            ]);
    }
};
