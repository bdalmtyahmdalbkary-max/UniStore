<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Http\Requests\CartStoreRequest;
use App\Http\Resources\CartItemResource;
use App\Models\CartItem;
use App\Models\Product;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

class CartController extends Controller
{
    public function index(Request $request): JsonResponse
    {
        return $this->ok('cart.index', $this->cartPayload($request), 'Cart loaded.');
    }

    public function store(CartStoreRequest $request): JsonResponse
    {
        $product = Product::query()->active()->findOrFail($request->validated('product_id'));
        $quantity = (int) ($request->validated('quantity') ?? 1);
        $maxQuantity = $this->maxQuantity();

        if ($product->stock <= 0) {
            return $this->fail('cart.out_of_stock', 'This product is currently out of stock.', 422);
        }

        $item = CartItem::firstOrNew([
            'user_id' => $request->user()->id,
            'product_id' => $product->id,
        ]);

        $requested = ($item->exists ? $item->quantity : 0) + $quantity;

        if ($requested > $maxQuantity) {
            return $this->fail(
                'cart.quantity_exceeded',
                "You cannot add more than {$maxQuantity} units of one product.",
                422
            );
        }

        if ($requested > $product->stock) {
            return $this->fail(
                'cart.stock_exceeded',
                "Only {$product->stock} unit(s) of this product are available.",
                422
            );
        }

        $item->quantity = min($requested, $maxQuantity);
        $item->save();

        return $this->ok(
            'cart.stored',
            $this->cartPayload($request),
            'Product added to your cart.',
            $item->wasRecentlyCreated ? 201 : 200
        );
    }

    public function update(Request $request, Product $product): JsonResponse
    {
        $maxQuantity = $this->maxQuantity();

        $data = $request->validate([
            'quantity' => ['required', 'integer', 'min:1', 'max:'.$maxQuantity],
        ], [
            'quantity.required' => 'Please provide the new quantity.',
            'quantity.min' => 'Use the remove action to delete a product from the cart.',
            'quantity.max' => "You cannot add more than {$maxQuantity} units of one product.",
        ]);

        $item = CartItem::query()
            ->where('user_id', $request->user()->id)
            ->where('product_id', $product->id)
            ->first();

        if ($item === null) {
            return $this->fail('cart.not_found', 'This product is not in your cart.', 404);
        }

        if ((int) $data['quantity'] > $product->stock) {
            return $this->fail(
                'cart.stock_exceeded',
                "Only {$product->stock} unit(s) of this product are available.",
                422
            );
        }

        $item->update(['quantity' => (int) $data['quantity']]);

        return $this->ok('cart.updated', $this->cartPayload($request), 'Cart updated.');
    }

    public function destroy(Request $request, Product $product): JsonResponse
    {
        $deleted = CartItem::query()
            ->where('user_id', $request->user()->id)
            ->where('product_id', $product->id)
            ->delete();

        if ($deleted === 0) {
            return $this->fail('cart.not_found', 'This product is not in your cart.', 404);
        }

        return $this->ok('cart.deleted', $this->cartPayload($request), 'Product removed from your cart.');
    }

    /** Configured per-line ceiling, mirrored by the Flutter client. */
    private function maxQuantity(): int
    {
        return max(1, (int) config('unistore.cart.max_quantity', 20));
    }

    /**
     * @return array<string, mixed>
     */
    private function cartPayload(Request $request): array
    {
        $items = CartItem::query()
            ->where('user_id', $request->user()->id)
            ->with('product.category')
            ->latest()
            ->get()
            ->filter(fn (CartItem $item) => $item->product !== null);

        $favoriteIds = \App\Models\Favorite::query()
            ->where('user_id', $request->user()->id)
            ->whereIn('product_id', $items->pluck('product_id'))
            ->pluck('product_id')
            ->all();

        $items->each(function (CartItem $item) use ($favoriteIds): void {
            $item->product->setAttribute(
                'is_favorite',
                in_array($item->product_id, $favoriteIds, true)
            );
        });

        $subtotal = $items->sum(fn (CartItem $item) => (float) $item->product->price * $item->quantity);

        // An empty cart must still answer with a currency, otherwise the mobile
        // client cannot render the subtotal row.
        $currency = $items->first()?->product?->currency ?? 'SAR';

        return [
            'items' => CartItemResource::collection($items)->resolve(),
            'summary' => [
                'items_count' => (int) $items->sum('quantity'),
                'subtotal' => round($subtotal, 2),
                'currency' => $currency,
            ],
        ];
    }
}