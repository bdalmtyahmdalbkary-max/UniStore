<?php

namespace App\Http\Resources;

use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

class UserResource extends JsonResource
{
    /**
     * @return array<string, mixed>
     */
    public function toArray(Request $request): array
    {
        $user = $this->resource;

        return [
            'id' => $user->id,
            'name' => $user->name,
            'email' => $user->email,
            'phone' => $user->phone,
            'student_id' => $user->student_id,
            'university' => $user->university,
            'avatar_url' => $user->avatar_path ? asset($user->avatar_path) : null,
            'locale' => $user->locale,
            'created_at' => optional($user->created_at)->toIso8601String(),
            'stats' => [
                'favorites' => (int) $user->favorites()->count(),
                'cart_items' => (int) $user->cartItems()->sum('quantity'),
            ],
        ];
    }
}