<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

// CR-38: Notifikasi pengingat jadwal otomatis (H-1 & Hari-H 08:00 WIB) serta simulasi manual Admin untuk Mitra.
return new class extends Migration {
    public function up(): void
    {
        Schema::create('mitra_notifications', function (Blueprint $table) {
            $table->id();
            $table->foreignId('mitra_id')->constrained('mitra_profiles')->cascadeOnDelete();
            $table->foreignId('order_id')->nullable()->constrained('orders')->nullOnDelete();
            $table->string('type', 40); // schedule_reminder_h1 | schedule_reminder_today | schedule_reminder_manual
            $table->string('title', 160);
            $table->text('body');
            $table->timestamp('scheduled_for')->nullable();
            $table->string('triggered_by', 20)->default('system'); // system | admin
            $table->timestamp('read_at')->nullable();
            $table->timestamps();

            $table->index(['mitra_id', 'read_at', 'id']);
            $table->index(['order_id', 'type']);
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('mitra_notifications');
    }
};
