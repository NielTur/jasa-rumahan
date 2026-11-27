<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration {
    public function up(): void
    {
        Schema::create('order_messages', function (Blueprint $table) {
            $table->id();
            // Tanpa cascade delete sesuai B-12
            $table->foreignId('order_id')->constrained('orders');
            $table->string('sender_role', 20); // customer | mitra
            $table->foreignId('sender_user_id')->nullable()->constrained('users');
            $table->string('sender_name', 100);
            $table->text('body');
            $table->timestamps();

            $table->index(['order_id', 'id']);
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('order_messages');
    }
};
