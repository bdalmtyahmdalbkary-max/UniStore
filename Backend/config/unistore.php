<?php

return [
    /*
     * Password-reset OTP policy. Kept in config so tests and deployments can
     * tighten or relax the rules without touching application code.
     */
    'otp' => [
        'length' => (int) env('OTP_LENGTH', 6),
        'expires_minutes' => (int) env('OTP_EXPIRES_MINUTES', 10),
        'max_attempts' => (int) env('OTP_MAX_ATTEMPTS', 5),
        'reset_token_minutes' => (int) env('OTP_RESET_TOKEN_MINUTES', 15),
        'resend_cooldown_seconds' => (int) env('OTP_RESEND_COOLDOWN', 60),
    ],

    'pagination' => [
        'per_page' => 12,
        'max_per_page' => 40,
    ],

    // Upper bound for a single product line in the cart. The Flutter client reads
    // the same number from AppConstants so both sides agree on the limit.
    'cart' => [
        'max_quantity' => (int) env('CART_MAX_QUANTITY', 20),
    ],

    // Locale used when a product has no translation for the requested language.
    'default_locale' => 'ar',
];