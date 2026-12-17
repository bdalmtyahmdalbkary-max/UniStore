<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Http\Resources\ProductResource;
use App\Models\Category;
use App\Models\Product;
use Illuminate\Database\Eloquent\Builder;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

class ProductController extends Controller
{
    private const SORTS = [
        'newest' => ['created_at', 'desc'],
        'popular' => ['sold_count', 'desc'],
        'rating' => ['rating', 'desc'],
        'price_asc' => ['price', 'asc'],
        'price_desc' => ['price', 'desc'],
    ];

    public function index(Request $request): JsonResponse
    {
        // Clamp to [1, max] so `?per_page=0` cannot reach the paginator.
        $perPage = max(1, min(
            (int) $request->integer('per_page', config('unistore.pagination.per_page', 12)),
            (int) config('unistore.pagination.max_per_page', 40)
        ));

        $query = Product::query()
            ->active()
            ->with('category')
            ->forViewer($request->user('sanctum'))
            ->search($request->string('q')->toString() ?: null);

        if ($request->filled('category')) {
            $category = $request->input('category');

            $query->whereHas('category', function (Builder $builder) use ($category): void {
                is_numeric($category)
                    ? $builder->whereKey((int) $category)
                    : $builder->where('slug', $category);
            });
        }

        if ($request->boolean('featured')) {
            $query->featured();
        }

        if ($request->filled('min_price')) {
            $query->where('price', '>=', (float) $request->input('min_price'));
        }

        if ($request->filled('max_price')) {
            $query->where('price', '<=', (float) $request->input('max_price'));
        }

        if ($request->filled('in_stock') && $request->boolean('in_stock')) {
            $query->where('stock', '>', 0);
        }

        [$column, $direction] = self::SORTS[$request->input('sort')] ?? self::SORTS['newest'];
        $query->orderBy($column, $direction);

        $paginator = $query->paginate($perPage)->withQueryString();

        return $this->paginated(
            $paginator,
            ProductResource::collection($paginator->getCollection())->resolve()
        );
    }

    public function show(Request $request, string $product): JsonResponse
    {
        $model = Product::query()
            ->active()
            ->with('category')
            ->forViewer($request->user('sanctum'))
            ->where(fn (Builder $query) => $query
                ->whereKey(is_numeric($product) ? (int) $product : 0)
                ->orWhere('slug', $product))
            ->firstOrFail();

        $related = Product::query()
            ->active()
            ->with('category')
            ->forViewer($request->user('sanctum'))
            ->where('category_id', $model->category_id)
            ->whereKeyNot($model->id)
            ->orderByDesc('sold_count')
            ->limit(6)
            ->get();

        return $this->ok('products.show', [
            'product' => (new ProductResource($model))->resolve(),
            'related' => ProductResource::collection($related)->resolve(),
        ], 'Product loaded.');
    }

    /**
     * Single request powering the Home screen: categories, featured, newest and
     * best sellers, so the app does not chain four calls on cold start.
     */
    public function home(Request $request): JsonResponse
    {
        $categories = Category::query()
            ->active()
            ->ordered()
            ->withCount(['products' => fn ($query) => $query->where('is_active', true)])
            ->get();

        $featured = Product::query()->active()->with('category')->featured()
            ->forViewer($request->user('sanctum'))
            ->orderByDesc('rating')->limit(8)->get();

        $newest = Product::query()->active()->with('category')
            ->forViewer($request->user('sanctum'))
            ->orderByDesc('created_at')->limit(8)->get();

        $popular = Product::query()->active()->with('category')
            ->forViewer($request->user('sanctum'))
            ->orderByDesc('sold_count')->limit(8)->get();

        return $this->ok('home.loaded', [
            'categories' => \App\Http\Resources\CategoryResource::collection($categories)->resolve(),
            'featured' => ProductResource::collection($featured)->resolve(),
            'newest' => ProductResource::collection($newest)->resolve(),
            'popular' => ProductResource::collection($popular)->resolve(),
        ], 'Home feed loaded.');
    }
}