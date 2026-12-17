<?php

namespace App\Services;

use App\Exceptions\ApiException;
use App\Models\PasswordResetCode;
use App\Models\User;
use App\Notifications\PasswordResetCodeNotification;
use Illuminate\Support\Carbon;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Hash;

class PasswordResetService
{
    /**
     * Creates a fresh OTP for the email and delivers it through Laravel Mail.
     * Any code still pending for that user is invalidated first, so only the
     * newest email can be used.
     */
    public function sendCode(string $email): PasswordResetCode
    {
        $user = User::where('email', $email)->first();

        if ($user === null) {
            throw ApiException::make(
                'auth.email_not_found',
                'We could not find an account with this email address.',
                404
            );
        }

        $length = (int) config('unistore.otp.length', 6);
        $code = $this->generateNumericCode($length);

        $record = DB::transaction(function () use ($user, $email, $code): PasswordResetCode {
            PasswordResetCode::query()
                ->where('user_id', $user->id)
                ->whereNull('consumed_at')
                ->update(['consumed_at' => Carbon::now()]);

            return PasswordResetCode::create([
                'user_id' => $user->id,
                'email' => $email,
                // A 6-digit code has only 10^6 possibilities, so an unsalted
                // digest would be trivially reversible. bcrypt keeps a leaked
                // table from revealing usable codes.
                'code_hash' => Hash::make($code),
                'attempts' => 0,
                'expires_at' => Carbon::now()->addMinutes(
                    (int) config('unistore.otp.expires_minutes', 10)
                ),
            ]);
        });

        $user->notify(new PasswordResetCodeNotification(
            code: $code,
            expiresInMinutes: (int) config('unistore.otp.expires_minutes', 10),
        ));

        return $record;
    }

    public function resendCode(string $email): PasswordResetCode
    {
        $latest = PasswordResetCode::query()
            ->where('email', $email)
            ->latest('id')
            ->first();

        $cooldown = max(0, (int) config('unistore.otp.resend_cooldown_seconds', 60));

        if ($latest !== null && $cooldown > 0) {
            // Never mutate the cast attribute: the wait window must be derived
            // from the original creation time, otherwise every resend attempt
            // would push the cooldown further into the future.
            $availableAt = $latest->created_at->copy()->addSeconds($cooldown);

            if ($availableAt->isFuture()) {
                $wait = max(1, $availableAt->getTimestamp() - Carbon::now()->getTimestamp());

                throw ApiException::make(
                    'otp.cooldown',
                    "Please wait {$wait} seconds before requesting a new code.",
                    429,
                    ['retry_after' => $wait]
                );
            }
        }

        return $this->sendCode($email);
    }

    /**
     * Validates the OTP and, on success, exchanges it for a single-use reset
     * token. The code is consumed immediately and cannot be replayed.
     *
     * @return array{reset_token: string, expires_in_minutes: int}
     */
    public function verifyCode(string $email, string $code): array
    {
        $maxAttempts = max(1, (int) config('unistore.otp.max_attempts', 5));
        $record = $this->findPendingCode($email);

        if ($record->attempts >= $maxAttempts) {
            throw ApiException::make(
                'otp.attempts_exceeded',
                'Too many incorrect attempts. Please request a new verification code.',
                429
            );
        }

        if (! $record->matchesCode($code)) {
            // Counted outside a transaction: a thrown exception must not roll
            // the increment back, otherwise attempts could never be exhausted.
            $record->increment('attempts');

            $remaining = max(0, $maxAttempts - (int) $record->attempts);

            throw ApiException::make(
                'otp.invalid',
                $remaining > 0
                    ? "The verification code is incorrect. {$remaining} attempt(s) remaining."
                    : 'Too many incorrect attempts. Please request a new verification code.',
                422,
                ['remaining_attempts' => $remaining]
            );
        }

        $plainToken = $record->issueResetToken();

        if ($plainToken === null) {
            // Another request consumed the same code between the read and the
            // update; the conditional update above guarantees a single winner.
            throw ApiException::make(
                'otp.not_requested',
                'No active verification code was found. Please request a new one.',
                422
            );
        }

        return [
            'reset_token' => $plainToken,
            'expires_in_minutes' => (int) config('unistore.otp.reset_token_minutes', 15),
        ];
    }

    /**
     * Completes the flow: the reset token must be valid, unused and bound to the
     * same email. Every access token is revoked afterwards.
     */
    public function resetPassword(string $email, string $resetToken, string $password): User
    {
        $record = PasswordResetCode::query()
            ->where('email', $email)
            ->whereNotNull('reset_token_hash')
            ->whereNull('reset_completed_at')
            ->latest('id')
            ->first();

        if ($record === null) {
            throw ApiException::make(
                'reset.session_missing',
                'This reset session is no longer valid. Please verify a new code.',
                422
            );
        }

        if ($record->reset_token_expires_at === null || $record->reset_token_expires_at->isPast()) {
            throw ApiException::make(
                'reset.session_expired',
                'The reset session has expired. Please verify a new code.',
                422
            );
        }

        if (! hash_equals($record->reset_token_hash, hash('sha256', $resetToken))) {
            throw ApiException::make('reset.token_invalid', 'The reset session is invalid.', 422);
        }

        $user = $record->user;

        DB::transaction(function () use ($user, $record, $password): void {
            $user->forceFill(['password' => Hash::make($password)])->save();

            $record->forceFill([
                'reset_completed_at' => Carbon::now(),
                'reset_token_hash' => null,
                'consumed_at' => Carbon::now(),
            ])->save();

            // A password change invalidates every device session.
            $user->tokens()->delete();
        });

        return $user->refresh();
    }

    private function findPendingCode(string $email): PasswordResetCode
    {
        $record = PasswordResetCode::query()
            ->where('email', $email)
            ->whereNull('consumed_at')
            ->whereNull('reset_completed_at')
            ->latest('id')
            ->first();

        if ($record === null) {
            throw ApiException::make(
                'otp.not_requested',
                'No active verification code was found. Please request a new one.',
                422
            );
        }

        if ($record->expires_at->isPast()) {
            throw ApiException::make(
                'otp.expired',
                'The verification code has expired. Please request a new one.',
                422
            );
        }

        return $record;
    }

    private function generateNumericCode(int $length): string
    {
        $code = '';

        for ($i = 0; $i < $length; $i++) {
            $code .= (string) random_int(0, 9);
        }

        // Never hand out a leading-zero-less short code.
        return str_pad($code, $length, '0', STR_PAD_LEFT);
    }
}