#!/usr/bin/env bash
# =============================================================================
# UniStore – run the Flutter client
# =============================================================================
# Launches the app on the first available device. Pass a device id to override.
#
#   ./scripts/run-mobile.sh                          # first device, emulator URL
#   ./scripts/run-mobile.sh emulator-5554
#   API_BASE_URL=http://192.168.1.10:8000/api ./scripts/run-mobile.sh
# =============================================================================
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT/mobile"

API_BASE_URL="${API_BASE_URL:-http://10.0.2.2:8000/api}"

if ! flutter devices 2>/dev/null | grep -q .; then
  echo "No Flutter device detected."
  echo "Start an Android emulator, connect a phone with USB debugging, or run:"
  echo "  flutter run -d chrome --dart-define=API_BASE_URL=$API_BASE_URL"
  exit 1
fi

DEVICE_ARGS=()
[[ -n "${1:-}" ]] && DEVICE_ARGS=(-d "$1")

echo "> API base URL: $API_BASE_URL"
exec flutter run "${DEVICE_ARGS[@]}" --dart-define=API_BASE_URL="$API_BASE_URL"
