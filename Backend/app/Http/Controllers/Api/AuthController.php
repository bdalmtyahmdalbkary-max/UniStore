<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Http\Requests\Auth\LoginRequest;
use App\Http\Requests\Auth\RegisterRequest;
use App\Http\Resources\UserResource;
use App\Models\User;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Hash;
use Illuminate\Support\Facades\RateLimiter;
use Illuminate\Support\Str;

class AuthController extends Controller
{
    public function register(RegisterRequest $request): JsonResponse
    {
        $data = $request->validated();

        $user = User::create([
            'name' => $data['name'],
            'email' => $data['email'],
            'password' => $data['password'],
            'phone' => $data['phone'] ?? null,
            'student_id' => $data['student_id'] ?? null,
            'university' => $data['university'] ?? null,
            'locale' => $data['locale'] ?? 'ar',
        ]);

        $token = $user->createToken($this->deviceName($request))->plainTextToken;

        return $this->ok(
            'auth.registered',
            [
                'token' => $token,
                'token_type' => 'Bearer',
                'user' => new UserResource($user),
            ],
            'Your account was created successfully.',
            201
        );
    }

    public function login(LoginRequest $request): JsonResponse
    {
        $data = $request->validated();
        $throttleKey = Str::lower($data['email']).'|'.$request->ip();

        if (RateLimiter::tooManyAttempts($throttleKey, 5)) {
            $seconds = RateLimiter::availableIn($throttleKey);

            return $this->fail(
                'auth.throttled',
                "Too many login attempts. Please try again in {$seconds} seconds.",
                429
            );
        }

        $user = User::where('email', $data['email'])->first();

        if ($user === null || ! Hash::check($data['password'], $user->password)) {
            RateLimiter::hit($throttleKey, 60);

            return $this->fail(
                'auth.invalid_credentials',
                'The email or password is incorrect.',
                401
            );
        }

        RateLimiter::clear($throttleKey);

        $user->tokens()->where('name', $this->deviceName($request))->delete();
        $token = $user->createToken($this->deviceName($request))->plainTextToken;

        return $this->ok(
            'auth.logged_in',
            [
                'token' => $token,
                'token_type' => 'Bearer',
                'user' => new UserResource($user),
            ],
            'Signed in successfully.'
        );
    }

    public function logout(Request $request): JsonResponse
    {
        $request->user()->currentAccessToken()?->delete();

        return $this->ok('auth.logged_out', null, 'You have been signed out.');
    }

    private function deviceName(Request $request): string
    {
        return Str::limit((string) ($request->input('device_name') ?: 'flutter-app'), 80, '');
    }
}