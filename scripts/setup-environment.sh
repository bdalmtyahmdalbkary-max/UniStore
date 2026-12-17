#!/usr/bin/env bash
# =============================================================================
# UniStore – environment bootstrap (Linux / macOS)
# =============================================================================
# Verifies (and where possible installs) the toolchain required by the backend
# and the Flutter client: PHP 8.2+, Composer, MySQL 8, Flutter 3.27+, JDK 17.
#
# Usage:
#   ./scripts/setup-environment.sh            # check only, prints a report
#   ./scripts/setup-environment.sh --install  # attempt installation of gaps
#
# The script never overwrites an existing toolchain and never writes secrets:
# backend/.env is created from .env.example only when it does not exist yet.
# =============================================================================
set -uo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
INSTALL=0
[[ "${1:-}" == "--install" ]] && INSTALL=1

GREEN=$'\033[0;32m'; RED=$'\033[0;31m'; YELLOW=$'\033[0;33m'; RESET=$'\033[0m'
ok()    { printf '%s  OK  %s %s\n' "$GREEN" "$RESET" "$1"; }
warn()  { printf '%s WARN %s %s\n' "$YELLOW" "$RESET" "$1"; }
fail()  { printf '%s FAIL %s %s\n' "$RED" "$RESET" "$1"; }
have()  { command -v "$1" >/dev/null 2>&1; }

# Compares dotted versions: version_ge 8.2.0 8.2
version_ge() {
  [[ "$(printf '%s\n%s\n' "$2" "$1" | sort -V | head -n1)" == "$2" ]]
}

WITH_PMA=0
[[ "$INSTALL" == "1" ]] && WITH_PMA=1

if [[ "$WITH_PMA" == "0" && "$(uname -s)" != "Linux" ]]; then
  echo "Note: pass --install only on a machine where you may install packages."
fi

# ── PHP ──────────────────────────────────────────────────────────────────────
if have php; then
  PHP_VERSION="$(php -r 'echo PHP_VERSION;')"
  if version_ge "$PHP_VERSION" "8.2"; then
    ok "PHP $PHP_VERSION"
  else
    fail "PHP $PHP_VERSION is too old (Laravel 12 needs 8.2+)"
  fi
  for ext in mbstring xml curl pdo_mysql openssl fileinfo; do
    if php -m | grep -qi "^${ext}$"; then ok "PHP extension: $ext"; else fail "missing PHP extension: $ext"; fi
  done
else
  fail "php not found"
  if [[ "$INSTALL" == "1" ]]; then
    if have apt-get; then
      sudo apt-get update && sudo apt-get install -y php8.3-cli php8.3-mbstring php8.3-xml php8.3-curl php8.3-mysql php8.3-bcmath
    elif have brew; then
      brew install php@8.3
    fi
  fi
fi

# ── Composer ─────────────────────────────────────────────────────────────────
if have composer; then
  ok "Composer $(composer --version 2>/dev/null | awk '{print $3}')"
else
  fail "composer not found"
  if [[ "$INSTALL" == "1" ]]; then
    php -r "copy('https://getcomposer.org/installer', 'composer-setup.php');" &&
      sudo php composer-setup.php --install-dir=/usr/local/bin --filename=composer &&
      rm -f composer-setup.php
  fi
fi

# ── MySQL ────────────────────────────────────────────────────────────────────
if have mysql || have mysqld; then
  ok "MySQL client/server present: $(mysql --version 2>/dev/null | head -1)"
else
  fail "mysql not found"
  if [[ "$INSTALL" == "1" ]]; then
    if have apt-get; then sudo apt-get install -y mysql-server mysql-client; fi
    if have brew; then brew install mysql && brew services start mysql; fi
  fi
fi

# ── Flutter / Dart ───────────────────────────────────────────────────────────
if have flutter; then
  ok "Flutter $(flutter --version 2>/dev/null | head -1)"
  version_ge "$(flutter --version 2>/dev/null | sed -n 's/.*Dart \([0-9.]*\).*/\1/p' | head -1)" "3.6" \
    && ok "Dart satisfies >=3.6 (pubspec constraint)" \
    || warn "Dart is older than 3.6; the mobile app requires Dart 3.6+"
else
  fail "flutter not found – install from https://docs.flutter.dev/get-started/install"
fi

# ── JDK for the Android build ────────────────────────────────────────────────
if have java; then
  JAVA_MAJOR="$(java -version 2>&1 | sed -n 's/.*version "\([0-9]*\).*/\1/p' | head -1)"
  if [[ "${JAVA_MAJOR:-0}" -ge 17 ]]; then ok "JDK ${JAVA_MAJOR}"; else fail "JDK ${JAVA_MAJOR} too old (Android Gradle needs 17+)"; fi
else
  fail "java not found (Android builds need JDK 17)"
  [[ "$INSTALL" == "1" ]] && have apt-get && sudo apt-get install -y openjdk-17-jdk-headless
fi

# ── Android SDK ──────────────────────────────────────────────────────────────
SDK="${ANDROID_SDK_ROOT:-${ANDROID_HOME:-$HOME/Android/Sdk}}"
if [[ -d "$SDK/platforms" ]]; then
  ok "Android SDK at $SDK ($(ls "$SDK/platforms" | tr '\n' ' '))"
else
  warn "Android SDK not detected (set ANDROID_SDK_ROOT) – needed only for APK builds"
fi

# ── Project bootstrapping ────────────────────────────────────────────────────
if [[ -f "$ROOT/backend/.env.example" && ! -f "$ROOT/backend/.env" ]]; then
  cp "$ROOT/backend/.env.example" "$ROOT/backend/.env"
  warn "created backend/.env from .env.example – run: php artisan key:generate"
fi

cat <<'NEXT'

Next steps:
  1. ./scripts/setup-backend.sh     # composer install, key, migrate --seed
  2. ./scripts/setup-mobile.sh      # flutter pub get, launcher icon, splash
  3. ./scripts/run-backend.sh       # serve the API on :8000
  4. ./scripts/run-tests.sh         # Laravel + Flutter suites
NEXT
