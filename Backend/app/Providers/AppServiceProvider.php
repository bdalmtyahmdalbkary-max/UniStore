<?php

namespace App\Providers;

use Illuminate\Support\Facades\URL;
use Illuminate\Support\ServiceProvider;

class AppServiceProvider extends ServiceProvider
{
    public function register(): void
    {
        //
    }

    public function boot(): void
    {
        // Product images are served from public/products, so the API can return
        // absolute URLs without symlinking the storage disk.
        if ($this->app->environment('production')) {
            URL::forceScheme('https');
        }
    }
}