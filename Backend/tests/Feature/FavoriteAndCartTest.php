<?php

namespace Tests\Feature;

use App\Models\Category;
use App\Models\Product;
use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Laravel\Sanctum\Sanctum;
use Tests\TestCase;

class FavoriteAndCartTest extends TestCase
{
    use RefreshDatabase;

    private function product(int $stock = 10): Product
    {
        $category = Category::create([
            'slug' => 'electronics',
            'name' => 'Electronics',
            'name_ar' => 'إلكترونيات',
            'icon' => 'laptop',
            'color' => '#2F6FED',
            'is_active' => true,
        ]);

        return Product::create([
            'category_id' => $category->id,
            'slug' => 'calculator',
            'name' => 'Graphing Calculator',
            'name_ar' => 'آلة حاسبة',
            'description' => 'Calculator.',
            'description_ar' => 'آلة حاسبة.',
            'price' => 649,
            'currency' => 'SAR',
            'image_path' => 'products/product-graphing-calculator.png',
            'stock' => $stock,
            'is_active' => true,
        ]);
    }

    public function test_favorites_can_be_added_listed_and_removed(): void
    {
        $user = User::factory()->create();
        $product = $this->product();
        Sanctum::actingAs($user);

        $this->postJson('/api/favorites', ['product_id' => $product->id])
            ->assertCreated()
            ->assertJsonPath('code', 'favorites.created');

        // Repeated adds stay idempotent.
        $this->postJson('/api/favorites', ['product_id' => $product->id])->assertOk();

        $this->assertDatabaseCount('favorites', 1);

        $this->getJson('/api/favorites')
            ->assertOk()
            ->assertJsonCount(1, 'data.items')
            ->assertJsonPath('data.items.0.is_favorite', true);

        $this->deleteJson("/api/favorites/{$product->id}")
            ->assertOk()
            ->assertJsonPath('code', 'favorites.deleted');

        $this->assertDatabaseCount('favorites', 0);

        $this->deleteJson("/api/favorites/{$product->id}")->assertStatus(404);
    }

    public function test_cart_handles_quantity_updates_and_stock_limits(): void
    {
        $user = User::factory()->create();
        $product = $this->product(3);
        Sanctum::actingAs($user);

        $this->postJson('/api/cart', ['product_id' => $product->id, 'quantity' => 2])
            ->assertCreated()
            ->assertJsonPath('data.summary.items_count', 2)
            ->assertJsonPath('data.summary.subtotal', 1298.0);

        $this->postJson('/api/cart', ['product_id' => $product->id, 'quantity' => 5])
            ->assertStatus(422)
            ->assertJsonPath('code', 'cart.stock_exceeded');

        $this->patchJson("/api/cart/{$product->id}", ['quantity' => 3])
            ->assertOk()
            ->assertJsonPath('data.summary.items_count', 3);

        $this->deleteJson("/api/cart/{$product->id}")
            ->assertOk()
            ->assertJsonPath('data.summary.items_count', 0);
    }

    public function test_out_of_stock_products_cannot_be_added_to_the_cart(): void
    {
        $user = User::factory()->create();
        $product = $this->product(0);
        Sanctum::actingAs($user);

        $this->postJson('/api/cart', ['product_id' => $product->id])
            ->assertStatus(422)
            ->assertJsonPath('code', 'cart.out_of_stock');
    }

    public function test_the_per_line_quantity_ceiling_follows_the_configuration(): void
    {
        config(['unistore.cart.max_quantity' => 4]);

        $user = User::factory()->create();
        $product = $this->product(50);
        Sanctum::actingAs($user);

        $this->postJson('/api/cart', ['product_id' => $product->id, 'quantity' => 3])
            ->assertCreated();

        // Adding two more would exceed the configured ceiling of four.
        $this->postJson('/api/cart', ['product_id' => $product->id, 'quantity' => 2])
            ->assertStatus(422)
            ->assertJsonPath('code', 'cart.quantity_exceeded');

        $this->patchJson("/api/cart/{$product->id}", ['quantity' => 5])
            ->assertStatus(422)
            ->assertJsonValidationErrors('quantity');
    }

    public function test_an_empty_cart_still_reports_a_currency(): void
    {
        $user = User::factory()->create();
        Sanctum::actingAs($user);

        $this->getJson('/api/cart')
            ->assertOk()
            ->assertJsonPath('data.summary.items_count', 0)
            ->assertJsonPath('data.summary.currency', 'SAR')
            ->assertJsonCount(0, 'data.items');
    }
}