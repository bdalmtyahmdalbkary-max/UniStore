<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Builder;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;
use Illuminate\Support\Carbon;
use Illuminate\Support\Facades\Hash;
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

    /**
     * Constant-time comparison against the bcrypt hash. [Hash::check] also
     * protects the comparison itself, so a wrong guess leaks no timing signal.
     */
    public function matchesCode(string $code): bool
    {
        return Hash::check($code, $this->code_hash);
    }

    /**
     * Issues a single-use reset token after a successful code verification.
     * Only the hash is persisted; the plaintext is returned once to the client.
     *
     * The conditional `whereNull('consumed_at')` update makes the exchange
     * atomic, so two concurrent verifications cannot both receive a token.
     * Returns null when the code was already consumed.
     */
    public function issueResetToken(): ?string
    {
        $plain = Str::random(64);
        $expiresAt = Carbon::now()->addMinutes(
            (int) config('unistore.otp.reset_token_minutes', 15)
        );

        $affected = static::query()
            ->whereKey($this->getKey())
            ->whereNull('consumed_at')
            ->update([
                'consumed_at' => Carbon::now(),
                'reset_token_hash' => hash('sha256', $plain),
                'reset_token_expires_at' => $expiresAt,
                'updated_at' => Carbon::now(),
            ]);

        if ($affected === 0) {
            return null;
        }

        $this->forceFill([
            'consumed_at' => Carbon::now(),
            'reset_token_hash' => hash('sha256', $plain),
            'reset_token_expires_at' => $expiresAt,
        ])->syncOriginal();

        return $plain;
    }

    public function scopePending(Builder $query): Builder
    {
        return $query->whereNull('consumed_at')
            ->whereNull('reset_completed_at')
            ->where('expires_at', '>', Carbon::now());
    }
}