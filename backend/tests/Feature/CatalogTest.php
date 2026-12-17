<?php

namespace Tests\Feature;

use App\Models\Category;
use App\Models\Product;
use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Tests\TestCase;

class CatalogTest extends TestCase
{
    use RefreshDatabase;

    private function seedCatalog(): array
    {
        $electronics = Category::create([
            'slug' => 'electronics',
            'name' => 'Electronics',
            'name_ar' => 'الأجهزة الإلكترونية',
            'icon' => 'laptop',
            'color' => '#2F6FED',
            'sort_order' => 1,
            'is_active' => true,
        ]);

        $stationery = Category::create([
            'slug' => 'stationery',
            'name' => 'Stationery',
            'name_ar' => 'القرطاسية',
            'icon' => 'notebook',
            'color' => '#1F2A6B',
            'sort_order' => 2,
            'is_active' => true,
        ]);

        $calculator = Product::create([
            'category_id' => $electronics->id,
            'slug' => 'calculator',
            'name' => 'Graphing Calculator',
            'name_ar' => 'آلة حاسبة بيانية',
            'description' => 'A calculator for exams.',
            'description_ar' => 'آلة حاسبة للاختبارات.',
            'price' => 649,
            'old_price' => 749,
            'currency' => 'SAR',
            'image_path' => 'products/product-graphing-calculator.png',
            'stock' => 10,
            'rating' => 4.8,
            'reviews_count' => 12,
            'sold_count' => 90,
            'is_featured' => true,
            'is_active' => true,
        ]);

        $notebook = Product::create([
            'category_id' => $stationery->id,
            'slug' => 'notebook',
            'name' => 'Spiral Notebook',
            'name_ar' => 'دفتر لولبي',
            'description' => 'A notebook for lectures.',
            'description_ar' => 'دفتر للمحاضرات.',
            'price' => 39,
            'old_price' => null,
            'currency' => 'SAR',
            'image_path' => 'products/product-spiral-notebooks.png',
            'stock' => 0,
            'rating' => 4.2,
            'reviews_count' => 4,
            'sold_count' => 30,
            'is_featured' => false,
            'is_active' => true,
        ]);

        return [$electronics, $stationery, $calculator, $notebook];
    }

    public function test_the_home_feed_returns_categories_and_grouped_products(): void
    {
        $this->seedCatalog();

        $this->getJson('/api/home')
            ->assertOk()
            ->assertJsonPath('code', 'home.loaded')
            ->assertJsonCount(2, 'data.categories')
            ->assertJsonCount(1, 'data.featured')
            ->assertJsonCount(2, 'data.newest')
            ->assertJsonCount(2, 'data.popular')
            ->assertJsonPath('data.featured.0.in_stock', true)
            ->assertJsonPath('data.featured.0.category.slug', 'electronics');
    }

    public function test_products_can_be_searched_by_arabic_name(): void
    {
        $this->seedCatalog();

        $this->getJson('/api/products?q=حاسبة')
            ->assertOk()
            ->assertJsonCount(1, 'data.items')
            ->assertJsonPath('data.items.0.slug', 'calculator');
    }

    public function test_products_can_be_filtered_by_category_slug(): void
    {
        $this->seedCatalog();

        $this->getJson('/api/products?category=stationery')
            ->assertOk()
            ->assertJsonCount(1, 'data.items')
            ->assertJsonPath('data.items.0.slug', 'notebook');
    }

    public function test_product_details_include_related_products_and_discount(): void
    {
        [$electronics] = $this->seedCatalog();

        $second = Product::create([
            'category_id' => $electronics->id,
            'slug' => 'usb-drive',
            'name' => 'USB Drive',
            'name_ar' => 'ذاكرة USB',
            'description' => 'Storage.',
            'description_ar' => 'تخزين.',
            'price' => 59,
            'currency' => 'SAR',
            'image_path' => 'products/product-usb-drive.png',
            'stock' => 5,
            'is_active' => true,
        ]);

        $this->getJson('/api/products/calculator')
            ->assertOk()
            ->assertJsonPath('data.product.slug', 'calculator')
            ->assertJsonPath('data.product.discount_percent', 13)
            ->assertJsonPath('data.related.0.slug', $second->slug);
    }

    public function test_signed_in_requests_flag_favourites(): void
    {
        [, , $calculator] = $this->seedCatalog();
        $user = User::factory()->create();
        $token = $user->createToken('test')->plainTextToken;

        $user->favorites()->create(['product_id' => $calculator->id]);

        $this->withHeader('Authorization', "Bearer {$token}")
            ->getJson('/api/products')
            ->assertOk()
            ->assertJsonFragment(['slug' => 'calculator', 'is_favorite' => true]);
    }

    public function test_an_unknown_product_returns_a_json_404(): void
    {
        $this->getJson('/api/products/does-not-exist')
            ->assertStatus(404)
            ->assertJsonPath('code', 'resource.not_found');
    }
}