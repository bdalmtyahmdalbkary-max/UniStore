<?php

namespace App\Http\Requests;

use Illuminate\Foundation\Http\FormRequest;

class CartStoreRequest extends FormRequest
{
    public function authorize(): bool
    {
        return $this->user() !== null;
    }

    /**
     * @return array<string, mixed>
     */
    public function rules(): array
    {
        $maxQuantity = max(1, (int) config('unistore.cart.max_quantity', 20));

        return [
            'product_id' => ['required', 'integer', 'exists:products,id'],
            'quantity' => ['nullable', 'integer', 'min:1', 'max:'.$maxQuantity],
        ];
    }

    /**
     * @return array<string, string>
     */
    public function messages(): array
    {
        $maxQuantity = max(1, (int) config('unistore.cart.max_quantity', 20));

        return [
            'product_id.required' => 'Please choose a product to add.',
            'product_id.exists' => 'This product is no longer available.',
            'quantity.min' => 'The quantity must be at least 1.',
            'quantity.max' => "You cannot add more than {$maxQuantity} units of one product.",
        ];
    }
}