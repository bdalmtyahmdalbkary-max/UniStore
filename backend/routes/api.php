<?php

use App\Http\Controllers\Api\AuthController;
use App\Http\Controllers\Api\CartController;
use App\Http\Controllers\Api\CategoryController;
use App\Http\Controllers\Api\FavoriteController;
use App\Http\Controllers\Api\PasswordResetController;
use App\Http\Controllers\Api\ProductController;
use App\Http\Controllers\Api\ProfileController;
use Illuminate\Support\Facades\Route;

/*
|--------------------------------------------------------------------------
| UniStore API (v1)
|--------------------------------------------------------------------------
| Every route answers with the same envelope:
|   { "success": bool, "code": string, "message"?: string, "data": mixed }
*/

Route::prefix('auth')->group(function (): void {
    Route::middleware('throttle:10,1')->group(function (): void {
        Route::post('register', [AuthController::class, 'register']);
        Route::post('login', [AuthController::class, 'login']);
    });

    Route::middleware('throttle:6,1')->group(function (): void {
        Route::post('forgot-password', [PasswordResetController::class, 'sendCode']);
        Route::post('verify-code', [PasswordResetController::class, 'verifyCode']);
        Route::post('resend-code', [PasswordResetController::class, 'resendCode']);
        Route::post('reset-password', [PasswordResetController::class, 'resetPassword']);
    });

    Route::middleware('auth:sanctum')->post('logout', [AuthController::class, 'logout']);
});

// Public catalogue. "optional.sanctum" resolves the bearer token when present so
// the catalogue can flag favourites without forcing authentication.
Route::middleware('optional.sanctum')->group(function (): void {
    Route::get('home', [ProductController::class, 'home']);
    Route::get('categories', [CategoryController::class, 'index']);
    Route::get('products', [ProductController::class, 'index']);
    Route::get('products/{product}', [ProductController::class, 'show']);
});

Route::middleware('auth:sanctum')->group(function (): void {
    Route::get('profile', [ProfileController::class, 'show']);
    Route::match(['put', 'patch'], 'profile', [ProfileController::class, 'update']);

    Route::get('favorites', [FavoriteController::class, 'index']);
    Route::post('favorites', [FavoriteController::class, 'store']);
    Route::delete('favorites/{product}', [FavoriteController::class, 'destroy']);

    Route::get('cart', [CartController::class, 'index']);
    Route::post('cart', [CartController::class, 'store']);
    Route::patch('cart/{product}', [CartController::class, 'update']);
    Route::delete('cart/{product}', [CartController::class, 'destroy']);
});