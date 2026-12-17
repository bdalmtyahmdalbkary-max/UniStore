<?php

use Illuminate\Support\Facades\Route;

Route::get('/', function () {
    return response()->json([
        'success' => true,
        'code' => 'api.root',
        'message' => 'UniStore API is running.',
        'data' => [
            'documentation' => url('/docs/api.md'),
            'health' => url('/up'),
        ],
    ]);
});