<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Schema;

return new class extends Migration {
    public function up(): void
    {
        Schema::table('service_categories', function (Blueprint $table) {
            $table->string('image_path', 255)->nullable()->after('description');
        });

        // Isi foto bawaan untuk 3 kategori default yang sudah ada di database tanpa menimpa data lain.
        $rows = DB::table('service_categories')->whereNull('image_path')->get(['id', 'category_name']);

        foreach ($rows as $row) {
            $nama = strtolower(trim((string) $row->category_name));
            $path = null;

            if (
                str_contains($nama, 'bersih-bersih')
                || str_contains($nama, 'kebersihan')
                || str_contains($nama, 'cleaning')
            ) {
                $path = 'service-categories/service_home_cleaning.jpg';
            } elseif (
                str_contains($nama, 'rumput')
                || str_contains($nama, 'taman')
                || str_contains($nama, 'lawn')
            ) {
                $path = 'service-categories/service_lawn_mowing.jpg';
            } elseif (
                str_contains($nama, 'pohon')
                || str_contains($nama, 'tree')
            ) {
                $path = 'service-categories/service_tree_trimming.jpg';
            }

            if ($path !== null) {
                DB::table('service_categories')
                    ->where('id', $row->id)
                    ->update(['image_path' => $path]);
            }
        }
    }

    public function down(): void
    {
        Schema::table('service_categories', function (Blueprint $table) {
            $table->dropColumn('image_path');
        });
    }
};
