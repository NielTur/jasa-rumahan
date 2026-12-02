<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

// CR-34: Menyimpan snapshot 1..3 layanan jasa yang dipilih customer dalam satu pesanan.
return new class extends Migration {
    public function up(): void
    {
        Schema::create('order_services', function (Blueprint $table) {
            $table->id();
            $table->foreignId('order_id')->constrained('orders')->restrictOnDelete();
            $table->foreignId('service_id')->constrained('services')->restrictOnDelete();
            $table->string('service_name', 150);
            $table->decimal('service_price', 12, 2);
            $table->unsignedSmallInteger('duration_minutes')->default(120);

            $table->unique(['order_id', 'service_id']);
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('order_services');
    }
};
