<?php

namespace App\Http\Controllers;

use Illuminate\Http\JsonResponse;
use Illuminate\Pagination\LengthAwarePaginator;

abstract class Controller
{
    /**
     * Standard success envelope shared by every endpoint.
     *
     * @param  array<string, mixed>  $meta
     */
    protected function ok(string $code, mixed $data = null, string $message = '', int $status = 200, array $meta = []): JsonResponse
    {
        $payload = [
            'success' => true,
            'code' => $code,
            'message' => $message,
            'data' => $data,
        ];

        if ($meta !== []) {
            $payload['meta'] = $meta;
        }

        return response()->json($payload, $status, [], JSON_PRESERVE_ZERO_FRACTION);
    }

    /**
     * Paginator helper so list endpoints expose a stable, documented shape.
     *
     * @param  array<int, mixed>  $items
     * @param  array<string, mixed>  $extra
     */
    protected function paginated(LengthAwarePaginator $paginator, array $items, array $extra = []): JsonResponse
    {
        return $this->ok('list.ok', array_merge(['items' => $items], $extra), '', 200, [
            'current_page' => $paginator->currentPage(),
            'per_page' => $paginator->perPage(),
            'last_page' => $paginator->lastPage(),
            'total' => $paginator->total(),
        ]);
    }

    protected function fail(string $code, string $message, int $status = 400, array $errors = []): JsonResponse
    {
        $payload = [
            'success' => false,
            'code' => $code,
            'message' => $message,
        ];

        if ($errors !== []) {
            $payload['errors'] = $errors;
        }

        return response()->json($payload, $status, [], JSON_PRESERVE_ZERO_FRACTION);
    }
}