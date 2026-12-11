<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Http\Requests\Auth\ForgotPasswordRequest;
use App\Http\Requests\Auth\ResetPasswordRequest;
use App\Http\Requests\Auth\VerifyCodeRequest;
use App\Services\PasswordResetService;
use Illuminate\Http\JsonResponse;

class PasswordResetController extends Controller
{
    public function __construct(private readonly PasswordResetService $passwordReset)
    {
    }

    public function sendCode(ForgotPasswordRequest $request): JsonResponse
    {
        $record = $this->passwordReset->sendCode($request->validated('email'));

        return $this->ok('otp.sent', [
            'email' => $record->email,
            'expires_at' => $record->expires_at->toIso8601String(),
            'expires_in_minutes' => (int) config('unistore.otp.expires_minutes', 10),
        ], 'A verification code was sent to your email.');
    }

    public function resendCode(ForgotPasswordRequest $request): JsonResponse
    {
        $record = $this->passwordReset->resendCode($request->validated('email'));

        return $this->ok('otp.resent', [
            'email' => $record->email,
            'expires_at' => $record->expires_at->toIso8601String(),
            'expires_in_minutes' => (int) config('unistore.otp.expires_minutes', 10),
        ], 'A new verification code was sent to your email.');
    }

    public function verifyCode(VerifyCodeRequest $request): JsonResponse
    {
        $result = $this->passwordReset->verifyCode(
            $request->validated('email'),
            $request->validated('code')
        );

        return $this->ok('otp.verified', $result, 'The code was verified. Please set a new password.');
    }

    public function resetPassword(ResetPasswordRequest $request): JsonResponse
    {
        $this->passwordReset->resetPassword(
            $request->validated('email'),
            $request->validated('reset_token'),
            $request->validated('password')
        );

        return $this->ok(
            'password.reset',
            null,
            'Your password was updated. You can now sign in with the new password.'
        );
    }
}