<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Http\Resources\ProductResource;
use App\Models\Favorite;
use App\Models\Product;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

class FavoriteController extends Controller
{
    public function index(Request $request): JsonResponse
    {
        $favorites = Favorite::query()
            ->where('user_id', $request->user()->id)
            ->with('product.category')
            ->latest()
            ->get()
            ->filter(fn (Favorite $favorite) => $favorite->product !== null && $favorite->product->is_active)
            ->values();

        $products = $favorites->map(function (Favorite $favorite) {
            $favorite->product->setAttribute('is_favorite', true);

            return $favorite->product;
        });

        return $this->ok('favorites.index', [
            'items' => ProductResource::collection($products)->resolve(),
            'total' => $products->count(),
        ], 'Favorites loaded.');
    }

    public function store(Request $request): JsonResponse
    {
        $data = $request->validate([
            'product_id' => ['required', 'integer', 'exists:products,id'],
        ], [
            'product_id.required' => 'Please choose a product.',
            'product_id.exists' => 'This product is no longer available.',
        ]);

        $product = Product::query()->active()->findOrFail($data['product_id']);

        $favorite = Favorite::firstOrCreate([
            'user_id' => $request->user()->id,
            'product_id' => $product->id,
        ]);

        return $this->ok(
            'favorites.created',
            [
                'product_id' => $product->id,
                'is_favorite' => true,
                'created' => $favorite->wasRecentlyCreated,
            ],
            $favorite->wasRecentlyCreated
                ? 'Product added to your favorites.'
                : 'This product is already in your favorites.',
            $favorite->wasRecentlyCreated ? 201 : 200
        );
    }

    public function destroy(Request $request, Product $product): JsonResponse
    {
        $deleted = Favorite::query()
            ->where('user_id', $request->user()->id)
            ->where('product_id', $product->id)
            ->delete();

        if ($deleted === 0) {
            return $this->fail('favorites.not_found', 'This product is not in your favorites.', 404);
        }

        return $this->ok('favorites.deleted', [
            'product_id' => $product->id,
            'is_favorite' => false,
        ], 'Product removed from your favorites.');
    }
}