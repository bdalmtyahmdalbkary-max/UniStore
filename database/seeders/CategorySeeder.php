<?php

namespace Database\Seeders;

use App\Models\Category;
use Illuminate\Database\Seeder;

class CategorySeeder extends Seeder
{
    public function run(): void
    {
        $categories = [
            [
                'slug' => 'stationery',
                'name' => 'Stationery',
                'name_ar' => 'القرطاسية',
                'icon' => 'notebook',
                'color' => '#1F2A6B',
                'sort_order' => 1,
            ],
            [
                'slug' => 'electronics',
                'name' => 'Electronics',
                'name_ar' => 'الأجهزة الإلكترونية',
                'icon' => 'laptop',
                'color' => '#2F6FED',
                'sort_order' => 2,
            ],
            [
                'slug' => 'bags',
                'name' => 'Bags & Backpacks',
                'name_ar' => 'الحقائب',
                'icon' => 'bag',
                'color' => '#0F766E',
                'sort_order' => 3,
            ],
            [
                'slug' => 'apparel',
                'name' => 'University Apparel',
                'name_ar' => 'الملابس الجامعية',
                'icon' => 'shirt',
                'color' => '#B45309',
                'sort_order' => 4,
            ],
            [
                'slug' => 'engineering',
                'name' => 'Engineering Tools',
                'name_ar' => 'أدوات الهندسة',
                'icon' => 'ruler',
                'color' => '#7C3AED',
                'sort_order' => 5,
            ],
            [
                'slug' => 'lab',
                'name' => 'Lab Supplies',
                'name_ar' => 'مستلزمات المختبرات',
                'icon' => 'flask',
                'color' => '#DC2626',
                'sort_order' => 6,
            ],
        ];

        foreach ($categories as $category) {
            Category::updateOrCreate(
                ['slug' => $category['slug']],
                $category + ['is_active' => true]
            );
        }
    }
}