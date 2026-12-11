<?php

namespace Database\Seeders;

use App\Models\Category;
use App\Models\Product;
use App\Models\User;
use Illuminate\Database\Seeder;
use Illuminate\Support\Facades\Hash;

class DatabaseSeeder extends Seeder
{
    public function run(): void
    {
        $this->call([
            CategorySeeder::class,
            ProductSeeder::class,
        ]);

        // Demo account used by the course demo and by the documented cURL flow.
        $demo = User::updateOrCreate(
            ['email' => 'student@unistore.app'],
            [
                'name' => 'Sara AlQahtani',
                'password' => Hash::make('Password123'),
                'phone' => '0555123456',
                'student_id' => 'ST2026001',
                'university' => 'King Saud University',
                'locale' => 'ar',
                'email_verified_at' => now(),
            ]
        );

        $favorites = Product::query()->inRandomOrder()->limit(3)->pluck('id');

        foreach ($favorites as $productId) {
            $demo->favorites()->firstOrCreate(['product_id' => $productId]);
        }

        $cartProduct = Product::query()->where('stock', '>', 0)->first();
        if ($cartProduct !== null) {
            $demo->cartItems()->firstOrCreate(
                ['product_id' => $cartProduct->id],
                ['quantity' => 1]
            );
        }

        // Additional students so the admin-side counts look realistic.
        User::factory()->count(8)->create();

        $this->command?->info(sprintf(
            'Seeded %d categories, %d products and %d users.',
            Category::count(),
            Product::count(),
            User::count()
        ));
    }
}