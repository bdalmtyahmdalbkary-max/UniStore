<?php

namespace App\Http\Middleware;

use Closure;
use Illuminate\Http\Request;
use Laravel\Sanctum\PersonalAccessToken;
use Symfony\Component\HttpFoundation\Response;

class ResolveOptionalUser
{
    /**
     * Authenticates the bearer token when one is supplied, but keeps the route
     * public. The catalogue uses it to flag the caller's favourites.
     */
    public function handle(Request $request, Closure $next): Response
    {
        $plainToken = $request->bearerToken();

        if ($plainToken !== null && ! $request->user('sanctum')) {
            $token = PersonalAccessToken::findToken($plainToken);

            $isUsable = $token !== null
                && ($token->expires_at === null || $token->expires_at->isFuture());

            if ($isUsable && $token->tokenable !== null) {
                auth('sanctum')->setUser($token->tokenable);
            }
        }

        return $next($request);
    }
}