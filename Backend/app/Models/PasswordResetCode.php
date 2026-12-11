<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Builder;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;
use Illuminate\Support\Carbon;
use Illuminate\Support\Str;

class PasswordResetCode extends Model
{
    protected $fillable = [
        'user_id',
        'email',
        'code_hash',
        'attempts',
        'expires_at',
        'consumed_at',
        'reset_token_hash',
        'reset_token_expires_at',
        'reset_completed_at',
    ];

    protected function casts(): array
    {
        return [
            'attempts' => 'integer',
            'expires_at' => 'datetime',
            'consumed_at' => 'datetime',
            'reset_token_expires_at' => 'datetime',
            'reset_completed_at' => 'datetime',
        ];
    }

    public function user(): BelongsTo
    {
        return $this->belongsTo(User::class);
    }

    public function isExpired(): bool
    {
        return $this->expires_at->isPast();
    }

    public function isConsumed(): bool
    {
        return $this->consumed_at !== null;
    }

    public function hasExhaustedAttempts(): bool
    {
        return $this->attempts >= (int) config('unistore.otp.max_attempts', 5);
    }

    public function matchesCode(string $code): bool
    {
        return hash_equals($this->code_hash, hash('sha256', $code));
    }

    /**
     * Issues a single-use reset token after a successful code verification.
     * Only the hash is persisted; the plaintext is returned once to the client.
     */
    public function issueResetToken(): string
    {
        $plain = Str::random(64);

        $this->forceFill([
            'consumed_at' => Carbon::now(),
            'reset_token_hash' => hash('sha256', $plain),
            'reset_token_expires_at' => Carbon::now()->addMinutes(
                (int) config('unistore.otp.reset_token_minutes', 15)
            ),
        ])->save();

        return $plain;
    }

    public function scopePending(Builder $query): Builder
    {
        return $query->whereNull('consumed_at')
            ->whereNull('reset_completed_at')
            ->where('expires_at', '>', Carbon::now());
    }
}