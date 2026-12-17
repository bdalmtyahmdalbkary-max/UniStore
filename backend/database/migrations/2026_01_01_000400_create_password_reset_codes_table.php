<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        /*
         * OTP based password reset.
         *
         * The 6-digit code is stored as a hash (never plaintext) together with an
         * expiry, an attempt counter and a one-shot reset token that the client
         * receives after a successful verification.
         */
        Schema::create('password_reset_codes', function (Blueprint $table) {
            $table->id();
            $table->foreignId('user_id')->constrained()->cascadeOnDelete();
            $table->string('email')->index();
            $table->string('code_hash');
            $table->unsignedTinyInteger('attempts')->default(0);
            $table->timestamp('expires_at');
            $table->timestamp('consumed_at')->nullable();
            $table->string('reset_token_hash', 64)->nullable()->unique();
            $table->timestamp('reset_token_expires_at')->nullable();
            $table->timestamp('reset_completed_at')->nullable();
            $table->timestamps();

            $table->index(['email', 'consumed_at']);
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('password_reset_codes');
    }
};