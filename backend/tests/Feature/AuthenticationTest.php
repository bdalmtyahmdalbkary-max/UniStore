<?php

namespace Tests\Feature;

use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Laravel\Sanctum\Sanctum;
use Tests\TestCase;

class AuthenticationTest extends TestCase
{
    use RefreshDatabase;

    public function test_a_student_can_register_and_receives_a_token(): void
    {
        $response = $this->postJson('/api/auth/register', [
            'name' => 'Noura AlHarbi',
            'email' => 'noura@unistore.app',
            'password' => 'Password123',
            'password_confirmation' => 'Password123',
        ]);

        $response->assertCreated()
            ->assertJsonPath('success', true)
            ->assertJsonPath('code', 'auth.registered')
            ->assertJsonStructure(['data' => ['token', 'token_type', 'user' => ['id', 'name', 'email']]]);

        $this->assertDatabaseHas('users', ['email' => 'noura@unistore.app']);
        $this->assertNotEmpty($response->json('data.token'));
    }

    public function test_registration_rejects_a_duplicate_email(): void
    {
        User::factory()->create(['email' => 'taken@unistore.app']);

        $this->postJson('/api/auth/register', [
            'name' => 'Second Student',
            'email' => 'taken@unistore.app',
            'password' => 'Password123',
            'password_confirmation' => 'Password123',
        ])
            ->assertStatus(422)
            ->assertJsonPath('code', 'validation.failed')
            ->assertJsonValidationErrors('email');
    }

    public function test_registration_rejects_a_weak_password(): void
    {
        $this->postJson('/api/auth/register', [
            'name' => 'Weak Password',
            'email' => 'weak@unistore.app',
            'password' => '12345678',
            'password_confirmation' => '12345678',
        ])->assertStatus(422)->assertJsonValidationErrors('password');
    }

    public function test_a_student_can_login_with_valid_credentials(): void
    {
        User::factory()->create([
            'email' => 'login@unistore.app',
            'password' => 'Password123',
        ]);

        $this->postJson('/api/auth/login', [
            'email' => 'login@unistore.app',
            'password' => 'Password123',
            'device_name' => 'flutter-test',
        ])
            ->assertOk()
            ->assertJsonPath('code', 'auth.logged_in')
            ->assertJsonStructure(['data' => ['token', 'user']]);
    }

    public function test_login_fails_with_a_wrong_password(): void
    {
        User::factory()->create([
            'email' => 'wrongpass@unistore.app',
            'password' => 'Password123',
        ]);

        $this->postJson('/api/auth/login', [
            'email' => 'wrongpass@unistore.app',
            'password' => 'not-the-password',
        ])
            ->assertStatus(401)
            ->assertJsonPath('code', 'auth.invalid_credentials');
    }

    public function test_logout_revokes_the_current_token(): void
    {
        $user = User::factory()->create();
        $token = $user->createToken('flutter-test')->plainTextToken;

        $this->withHeader('Authorization', "Bearer {$token}")
            ->postJson('/api/auth/logout')
            ->assertOk()
            ->assertJsonPath('code', 'auth.logged_out');

        $this->assertDatabaseCount('personal_access_tokens', 0);
    }

    public function test_the_profile_requires_authentication(): void
    {
        $this->getJson('/api/profile')->assertStatus(401);
    }

    public function test_a_student_can_update_their_profile(): void
    {
        $user = User::factory()->create(['name' => 'Old Name']);
        Sanctum::actingAs($user);

        $this->patchJson('/api/profile', [
            'name' => 'New Name',
            'university' => 'King Abdulaziz University',
        ])
            ->assertOk()
            ->assertJsonPath('data.name', 'New Name')
            ->assertJsonPath('data.university', 'King Abdulaziz University');
    }
}