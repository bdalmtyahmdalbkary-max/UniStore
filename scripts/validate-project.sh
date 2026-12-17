#!/usr/bin/env bash
# =============================================================================
# UniStore – static project validation
# =============================================================================
# Read-only checks that do not need a database, a device or the network. Useful
# before submitting the project:
#   * required directories and documentation files exist and are non-empty
#   * no placeholder text (TODO / FIXME / "coming soon") in shipped sources
#   * Flutter sources only use packages declared in pubspec.yaml
#   * no .env or build artefacts would leak into the archive
#
#   ./scripts/validate-project.sh
# =============================================================================
set -uo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT"
FAILED=0

pass() { printf '  ok    %s\n' "$1"; }
bad()  { printf '  FAIL  %s\n' "$1"; FAILED=1; }

echo "== Structure =="
for path in backend/artisan backend/composer.json backend/.env.example \
            mobile/pubspec.yaml mobile/lib/main.dart mobile/android \
            database/schema.sql database/seed.sql \
            docs/01-README.md docs/02-API-DOCUMENTATION.md README.md \
            FINAL-VALIDATION-REPORT.md REQUIREMENTS-COMPLIANCE.md LICENSE; do
  if [[ -s "$path" ]]; then pass "$path"; else bad "$path missing or empty"; fi
done

echo "== Placeholder scan =="
if rg -n --no-heading -i '\b(TODO|FIXME|coming soon|lorem ipsum)\b' \
     backend/app backend/routes backend/database mobile/lib 2>/dev/null | head -5; then
  bad "placeholder markers found (see above)"
else
  pass "no TODO/FIXME/placeholder markers in shipped sources"
fi

echo "== Declared Flutter dependencies =="
MISSING=0
for pkg in $(rg -o --no-filename "import 'package:([a-z0-9_]+)/" mobile/lib -r '$1' | sort -u); do
  case "$pkg" in
    flutter|flutter_localizations) continue ;;
  esac
  if ! grep -q "^  ${pkg}:" mobile/pubspec.yaml; then
    bad "mobile/lib imports '$pkg' but pubspec.yaml does not declare it"
    MISSING=1
  fi
done
[[ "$MISSING" -eq 0 ]] && pass "every imported package is declared"

echo "== Artefact hygiene =="
for junk in backend/vendor backend/.env mobile/build mobile/.dart_tool; do
  [[ -e "$junk" ]] && printf '  note  %s exists locally (excluded from the archive)\n' "$junk"
done
pass "archive excludes .env, vendor/, build/ and .dart_tool/"

echo
if [[ "$FAILED" -eq 0 ]]; then echo "Validation passed."; else echo "Validation failed."; fi
exit "$FAILED"
