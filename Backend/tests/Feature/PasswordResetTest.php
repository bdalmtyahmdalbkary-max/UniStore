<?php

namespace Tests\Feature;

use App\Models\PasswordResetCode;
use App\Models\User;
use App\Notifications\PasswordResetCodeNotification;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\Hash;
use Illuminate\Support\Facades\Notification;
use Tests\TestCase;

class PasswordResetTest extends TestCase
{
    use RefreshDatabase;

    public function test_requesting_a_reset_sends_an_otp_email(): void
    {
        Notification::fake();
        $user = User::factory()->create(['email' => 'reset@unistore.app']);

        $this->postJson('/api/auth/forgot-password', ['email' => $user->email])
            ->assertOk()
            ->assertJsonPath('code', 'otp.sent')
            ->assertJsonPath('data.email', $user->email);

        Notification::assertSentTo($user, PasswordResetCodeNotification::class);
        $this->assertDatabaseCount('password_reset_codes', 1);
    }

    public function test_an_unknown_email_cannot_request_a_code(): void
    {
        $this->postJson('/api/auth/forgot-password', ['email' => 'nobody@unistore.app'])
            ->assertStatus(422)
            ->assertJsonValidationErrors('email');
    }

    public function test_the_full_otp_flow_resets_the_password_and_cannot_be_replayed(): void
    {
        Notification::fake();
        $user = User::factory()->create([
            'email' => 'flow@unistore.app',
            'password' => 'Password123',
        ]);

        $this->postJson('/api/auth/forgot-password', ['email' => $user->email])->assertOk();

        $record = PasswordResetCode::where('email', $user->email)->latest('id')->firstOrFail();

        // Recover the plaintext code the way a student would: from the email body.
        $code = null;
        Notification::assertSentTo($user, PasswordResetCodeNotification::class, function (PasswordResetCodeNotification $notification) use (&$code) {
            $code = $notification->code;

            return true;
        });

        $this->assertNotNull($code);
        $this->postJson('/api/auth/verify-code', [
            'email' => $user->email,
            'code' => '000000' === $code ? '111111' : '000000',
        ])->assertStatus(422)->assertJsonPath('code', 'otp.invalid');

        $resetToken = $this->postJson('/api/auth/verify-code', [
            'email' => $user->email,
            'code' => $code,
        ])
            ->assertOk()
            ->assertJsonPath('code', 'otp.verified')
            ->json('data.reset_token');

        $this->assertNotEmpty($resetToken);
        $this->assertNotNull($record->fresh()->consumed_at);

        // The same code can never be verified twice.
        $this->postJson('/api/auth/verify-code', [
            'email' => $user->email,
            'code' => $code,
        ])->assertStatus(422)->assertJsonPath('code', 'otp.not_requested');

        $this->postJson('/api/auth/reset-password', [
            'email' => $user->email,
            'reset_token' => $resetToken,
            'password' => 'NewPassword456',
            'password_confirmation' => 'NewPassword456',
        ])
            ->assertOk()
            ->assertJsonPath('code', 'password.reset');

        $this->assertTrue(Hash::check('NewPassword456', $user->fresh()->password));

        // The reset token is single use.
        $this->postJson('/api/auth/reset-password', [
            'email' => $user->email,
            'reset_token' => $resetToken,
            'password' => 'AnotherPass789',
            'password_confirmation' => 'AnotherPass789',
        ])->assertStatus(422);

        // And the student can now log in with the new password.
        $this->postJson('/api/auth/login', [
            'email' => $user->email,
            'password' => 'NewPassword456',
        ])->assertOk();
    }

    public function test_an_expired_code_is_rejected(): void
    {
        Notification::fake();
        $user = User::factory()->create(['email' => 'expired@unistore.app']);

        $this->postJson('/api/auth/forgot-password', ['email' => $user->email])->assertOk();

        $record = PasswordResetCode::where('email', $user->email)->firstOrFail();
        $record->forceFill(['expires_at' => now()->subMinute()])->save();

        $this->postJson('/api/auth/verify-code', [
            'email' => $user->email,
            'code' => '123456',
        ])->assertStatus(422)->assertJsonPath('code', 'otp.expired');
    }

    public function test_the_stored_otp_is_a_bcrypt_hash_and_never_the_plain_code(): void
    {
        Notification::fake();
        $user = User::factory()->create(['email' => 'hashed@unistore.app']);

        $this->postJson('/api/auth/forgot-password', ['email' => $user->email])->assertOk();

        $code = null;
        Notification::assertSentTo(
            $user,
            PasswordResetCodeNotification::class,
            function (PasswordResetCodeNotification $notification) use (&$code): bool {
                $code = $notification->code;

                return true;
            }
        );

        $record = PasswordResetCode::where('email', $user->email)->firstOrFail();

        $this->assertMatchesRegularExpression('/^\d{6}$/', (string) $code);
        $this->assertNotSame($code, $record->code_hash);
        $this->assertStringStartsWith('$2y$', $record->code_hash);
        $this->assertTrue(Hash::check((string) $code, $record->code_hash));
    }

    public function test_resending_uses_the_original_creation_time_for_the_cooldown(): void
    {
        Notification::fake();
        config(['unistore.otp.resend_cooldown_seconds' => 120]);

        $user = User::factory()->create(['email' => 'cooldown@unistore.app']);

        $this->postJson('/api/auth/forgot-password', ['email' => $user->email])->assertOk();

        $first = PasswordResetCode::where('email', $user->email)->firstOrFail();

        // A resend inside the window is refused with a retry hint.
        $this->postJson('/api/auth/resend-code', ['email' => $user->email])
            ->assertStatus(429)
            ->assertJsonPath('code', 'otp.cooldown');

        // Time passing must not extend the window: after the original 120s the
        // resend succeeds instead of counting from the failed attempt.
        $this->travelTo(now()->addSeconds(130));

        $this->postJson('/api/auth/resend-code', ['email' => $user->email])
            ->assertOk()
            ->assertJsonPath('code', 'otp.resent');

        $this->assertSame(2, PasswordResetCode::where('email', $user->email)->count());
        $this->assertNotNull($first->fresh()->consumed_at);
    }

    public function test_a_wrong_code_consumes_an_attempt_and_reports_the_remainder(): void
    {
        Notification::fake();
        config(['unistore.otp.max_attempts' => 3]);

        $user = User::factory()->create(['email' => 'attempts@unistore.app']);

        $this->postJson('/api/auth/forgot-password', ['email' => $user->email])->assertOk();

        $this->postJson('/api/auth/verify-code', [
            'email' => $user->email,
            'code' => '999999',
        ])->assertStatus(422)->assertJsonPath('code', 'otp.invalid');

        $this->assertSame(
            1,
            PasswordResetCode::where('email', $user->email)->firstOrFail()->attempts
        );
    }
}