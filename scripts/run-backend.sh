#!/usr/bin/env bash
# =============================================================================
# UniStore – run the Laravel API
# =============================================================================
# Serves the REST API on 0.0.0.0 so an Android emulator (10.0.2.2) or a phone on
# the same network can reach it.
#
#   ./scripts/run-backend.sh              # http://0.0.0.0:8000
#   PORT=8080 ./scripts/run-backend.sh
# =============================================================================
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT/backend"

PORT="${PORT:-8000}"

[[ -f .env ]] || { echo "backend/.env missing – run ./scripts/setup-backend.sh"; exit 1; }

echo "UniStore API listening on http://0.0.0.0:${PORT}/api"
echo "Health probe: curl http://127.0.0.1:${PORT}/api/home"
exec php artisan serve --host=0.0.0.0 --port="$PORT"
