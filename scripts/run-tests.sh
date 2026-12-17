#!/usr/bin/env bash
# =============================================================================
# UniStore – run every automated test suite
# =============================================================================
# Backend (PHPUnit, in-memory SQLite by default):
#   php artisan test
# Backend against a real MySQL database (proves the migrations on MySQL):
#   DB_CONNECTION=mysql DB_DATABASE=unistore_test ./scripts/run-tests.sh
# Mobile (flutter test):
#   flutter test
#
# The script reports each suite's real exit status and exits non-zero if any
# suite fails, so it can be used in CI unchanged.
# =============================================================================
set -uo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
STATUS=0

echo "=============================================================="
echo " Laravel feature tests"
echo "=============================================================="
( cd "$ROOT/backend" && php artisan test ) || STATUS=1

echo
echo "=============================================================="
echo " Flutter static analysis"
echo "=============================================================="
( cd "$ROOT/mobile" && flutter analyze ) || STATUS=1

echo
echo "=============================================================="
echo " Flutter unit + widget tests"
echo "=============================================================="
( cd "$ROOT/mobile" && flutter test ) || STATUS=1

echo
if [[ "$STATUS" -eq 0 ]]; then
  echo "All suites passed."
else
  echo "One or more suites failed – see the output above."
fi

exit "$STATUS"
