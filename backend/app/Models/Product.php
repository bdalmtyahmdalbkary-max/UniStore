<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Builder;
use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;
use Illuminate\Database\Eloquent\Relations\HasMany;

class Product extends Model
{
    use HasFactory;

    protected $fillable = [
        'category_id',
        'slug',
        'name',
        'name_ar',
        'description',
        'description_ar',
        'price',
        'old_price',
        'currency',
        'image_path',
        'stock',
        'rating',
        'reviews_count',
        'sold_count',
        'is_featured',
        'is_active',
    ];

    protected function casts(): array
    {
        return [
            'price' => 'decimal:2',
            'old_price' => 'decimal:2',
            'rating' => 'decimal:2',
            'stock' => 'integer',
            'reviews_count' => 'integer',
            'sold_count' => 'integer',
            'is_featured' => 'boolean',
            'is_active' => 'boolean',
        ];
    }

    public function category(): BelongsTo
    {
        return $this->belongsTo(Category::class);
    }

    public function favorites(): HasMany
    {
        return $this->hasMany(Favorite::class);
    }

    /**
     * Adds a single `is_favorite` sub-select for the signed-in viewer so product
     * lists never issue one query per card.
     */
    public function scopeForViewer(Builder $query, ?User $user): Builder
    {
        if ($user === null) {
            return $query;
        }

        return $query->withExists([
            'favorites as is_favorite' => fn (Builder $favorite) => $favorite->where('user_id', $user->id),
        ]);
    }

    public function scopeActive(Builder $query): Builder
    {
        return $query->where('is_active', true);
    }

    public function scopeFeatured(Builder $query): Builder
    {
        return $query->where('is_featured', true);
    }

    /**
     * Full-text-ish search across both language columns and the category name.
     */
    public function scopeSearch(Builder $query, ?string $term): Builder
    {
        if ($term === null || trim($term) === '') {
            return $query;
        }

        $like = '%'.trim($term).'%';

        return $query->where(function (Builder $builder) use ($like): void {
            $builder->where('name', 'like', $like)
                ->orWhere('name_ar', 'like', $like)
                ->orWhere('description', 'like', $like)
                ->orWhere('description_ar', 'like', $like)
                ->orWhereHas('category', function (Builder $category) use ($like): void {
                    $category->where('name', 'like', $like)
                        ->orWhere('name_ar', 'like', $like);
                });
        });
    }

    public function getInStockAttribute(): bool
    {
        return $this->stock > 0;
    }

    public function getDiscountPercentAttribute(): ?int
    {
        if ($this->old_price === null || (float) $this->old_price <= 0) {
            return null;
        }

        $percent = (1 - ((float) $this->price / (float) $this->old_price)) * 100;

        return max(0, (int) round($percent));
    }
}