#!/usr/bin/env bash
# =============================================================================
# UniStore – backend bootstrap (Laravel 12 + MySQL)
# =============================================================================
# Creates .env from .env.example, installs Composer packages, generates the
# application key, runs migrations and seeds the university catalogue.
#
#   ./scripts/setup-backend.sh                 # use .env settings
#   ./scripts/setup-backend.sh --fresh         # migrate:fresh --seed
#   DB_DATABASE=unistore_test ./scripts/setup-backend.sh
#
# Nothing is hard-coded: the database name, host and credentials come from
# backend/.env, so the same script works on any developer machine.
# =============================================================================
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT/backend"

command -v php >/dev/null || { echo "php not found – run scripts/setup-environment.sh"; exit 1; }
command -v composer >/dev/null || { echo "composer not found – run scripts/setup-environment.sh"; exit 1; }

if [[ ! -f .env ]]; then
  cp .env.example .env
  echo "> created backend/.env from .env.example"
fi

if ! grep -q '^APP_KEY=base64:' .env; then
  php artisan key:generate --force
fi

echo "> installing composer dependencies"
composer install --no-interaction --prefer-dist

echo "> clearing cached configuration"
php artisan optimize:clear >/dev/null

# MySQL must be reachable before migrating; fail with a helpful message.
if ! php artisan db:monitor --max=1 >/dev/null 2>&1; then
  echo "! database not reachable yet – check DB_* values in backend/.env"
fi

if [[ "${1:-}" == "--fresh" ]]; then
  php artisan migrate:fresh --seed --force
else
  php artisan migrate --seed --force
fi

php artisan storage:link >/dev/null 2>&1 || true

echo "> API routes:"
php artisan route:list --path=api
echo "Backend ready. Start it with ./scripts/run-backend.sh"
