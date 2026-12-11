<?php

use Illuminate\Auth\AuthenticationException;
use Illuminate\Database\Eloquent\ModelNotFoundException;
use Illuminate\Foundation\Application;
use Illuminate\Foundation\Configuration\Exceptions;
use Illuminate\Foundation\Configuration\Middleware;
use Illuminate\Http\Request;
use Illuminate\Validation\ValidationException;
use Symfony\Component\HttpKernel\Exception\HttpExceptionInterface;
use Symfony\Component\HttpKernel\Exception\NotFoundHttpException;
use Symfony\Component\HttpKernel\Exception\ThrottleRequestsException;

return Application::configure(basePath: dirname(__DIR__))
    ->withRouting(
        web: __DIR__.'/../routes/web.php',
        api: __DIR__.'/../routes/api.php',
        commands: __DIR__.'/../routes/console.php',
        health: '/up',
    )
    ->withMiddleware(function (Middleware $middleware): void {
        $middleware->api(prepend: [
            \App\Http\Middleware\ForceJsonResponse::class,
        ]);

        $middleware->alias([
            'optional.sanctum' => \App\Http\Middleware\ResolveOptionalUser::class,
        ]);
    })
    ->withExceptions(function (Exceptions $exceptions): void {
        $wantsJson = static fn (Request $request): bool => $request->is('api/*') || $request->expectsJson();

        // Domain failures raised by services (OTP policy, stock, sessions).
        $exceptions->render(function (\App\Exceptions\ApiException $exception, Request $request) use ($wantsJson) {
            if (! $wantsJson($request)) {
                return null;
            }

            return response()->json([
                'success' => false,
                'code' => $exception->errorCode,
                'message' => $exception->getMessage(),
                'errors' => $exception->errors ?: new \stdClass(),
            ], $exception->status);
        });

        $exceptions->render(function (ValidationException $exception, Request $request) use ($wantsJson) {
            if (! $wantsJson($request)) {
                return null;
            }

            return response()->json([
                'success' => false,
                'code' => 'validation.failed',
                'message' => 'The submitted data is invalid.',
                'errors' => $exception->errors(),
            ], 422);
        });

        $exceptions->render(function (AuthenticationException $exception, Request $request) use ($wantsJson) {
            if (! $wantsJson($request)) {
                return null;
            }

            return response()->json([
                'success' => false,
                'code' => 'auth.unauthenticated',
                'message' => 'Authentication is required to access this resource.',
            ], 401);
        });

        $exceptions->render(function (ModelNotFoundException|NotFoundHttpException $exception, Request $request) use ($wantsJson) {
            if (! $wantsJson($request)) {
                return null;
            }

            return response()->json([
                'success' => false,
                'code' => 'resource.not_found',
                'message' => 'The requested resource was not found.',
            ], 404);
        });

        $exceptions->render(function (ThrottleRequestsException $exception, Request $request) use ($wantsJson) {
            if (! $wantsJson($request)) {
                return null;
            }

            return response()->json([
                'success' => false,
                'code' => 'request.throttled',
                'message' => 'Too many attempts. Please try again in a moment.',
            ], 429);
        });

        $exceptions->render(function (HttpExceptionInterface $exception, Request $request) use ($wantsJson) {
            if (! $wantsJson($request)) {
                return null;
            }

            return response()->json([
                'success' => false,
                'code' => 'http.error',
                'message' => $exception->getMessage() ?: 'The request could not be completed.',
            ], $exception->getStatusCode());
        });

        $exceptions->render(function (Throwable $exception, Request $request) use ($wantsJson) {
            if (! $wantsJson($request)) {
                return null;
            }

            report($exception);

            return response()->json([
                'success' => false,
                'code' => 'server.error',
                'message' => config('app.debug')
                    ? $exception->getMessage()
                    : 'An unexpected error occurred. Please try again later.',
            ], 500);
        });
    })->create();