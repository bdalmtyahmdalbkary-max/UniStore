<?php

namespace App\Http\Resources;

use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

class ProductResource extends JsonResource
{
    /**
     * @return array<string, mixed>
     */
    public function toArray(Request $request): array
    {
        return [
            'id' => $this->id,
            'slug' => $this->slug,
            'name' => $this->name,
            'name_ar' => $this->name_ar,
            'description' => $this->description,
            'description_ar' => $this->description_ar,
            'price' => (float) $this->price,
            'old_price' => $this->old_price === null ? null : (float) $this->old_price,
            'currency' => $this->currency,
            'image_url' => asset($this->image_path),
            'stock' => (int) $this->stock,
            'in_stock' => $this->in_stock,
            'rating' => (float) $this->rating,
            'reviews_count' => (int) $this->reviews_count,
            'sold_count' => (int) $this->sold_count,
            'is_featured' => (bool) $this->is_featured,
            'discount_percent' => $this->discount_percent,
            'is_favorite' => (bool) ($this->is_favorite ?? false),
            'category' => $this->category === null ? null : [
                'id' => $this->category->id,
                'slug' => $this->category->slug,
                'name' => $this->category->name,
                'name_ar' => $this->category->name_ar,
                'icon' => $this->category->icon,
                'color' => $this->category->color,
            ],
        ];
    }
}