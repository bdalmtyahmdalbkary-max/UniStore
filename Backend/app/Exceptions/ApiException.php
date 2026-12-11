<?php

namespace App\Exceptions;

use Exception;

/**
 * Domain level failure carrying the API error code and HTTP status.
 *
 * The global handler renders it with the standard envelope, so controllers can
 * stay free of response-shaping logic.
 */
class ApiException extends Exception
{
    public function __construct(
        public readonly string $errorCode,
        string $message,
        public readonly int $status = 400,
        public readonly array $errors = [],
    ) {
        parent::__construct($message);
    }

    public static function make(string $code, string $message, int $status = 400, array $errors = []): self
    {
        return new self($code, $message, $status, $errors);
    }
}