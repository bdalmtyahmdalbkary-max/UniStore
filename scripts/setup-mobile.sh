#!/usr/bin/env bash
# =============================================================================
# UniStore – mobile bootstrap (Flutter client)
# =============================================================================
# Resolves Dart packages, regenerates the launcher icon and the native splash
# from assets/icon/app_icon.png, and prints the analyzer baseline.
#
#   ./scripts/setup-mobile.sh
#   ./scripts/setup-mobile.sh --no-icons    # skip icon/splash regeneration
# =============================================================================
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT/mobile"

command -v flutter >/dev/null || { echo "flutter not found – run scripts/setup-environment.sh"; exit 1; }

echo "> flutter pub get"
flutter pub get

if [[ "${1:-}" != "--no-icons" ]]; then
  echo "> regenerating launcher icon (flutter_launcher_icons)"
  dart run flutter_launcher_icons
  echo "> regenerating native splash (flutter_native_splash)"
  dart run flutter_native_splash:create
fi

echo "> analyzer baseline"
flutter analyze || true

cat <<'NOTE'

API base URL
  Default: http://10.0.2.2:8000/api   (Android emulator -> host machine)
  Physical device:
    flutter run --dart-define=API_BASE_URL=http://<LAN-IP>:8000/api
NOTE
