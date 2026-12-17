# UniStore – Final Validation Report

**Project:** UniStore – Smart University Store (Flutter client + Laravel REST API + MySQL)
**Scope of this report:** the `UniStore-main` delivery after restructuring, code repair,
toolchain installation and **actually executed** test runs.

> **Honesty statement.** Every result under "Executed" was produced by running the real
> command in the build environment, and the command output was observed. Anything that
> could not be executed is listed under "Not executed" with its exact reason. No result
> was inferred, simulated or copied from a previous version of the project.

---

## 1. Environment actually provisioned

The build environment shipped **without** PHP, Composer, Flutter, Dart, MySQL, Java or the
Android SDK. All of the following were installed and verified:

| Tool | Version | How it was installed | Verification |
|------|---------|----------------------|--------------|
| PHP | 8.3.32 (NTS) | static-php-cli build, `dl.static-php.dev` | `php -v` → `PHP 8.3.32 (cli)` |
| PHP extensions | bcmath, ctype, curl, dom, fileinfo, mbstring, openssl, PDO, pdo_mysql, pdo_sqlite, sqlite3, tokenizer, xml, zip | bundled in the static build | `php -m` |
| Composer | 2.11.4 | `getcomposer.org/installer` | `composer --version` |
| Laravel | 12.77.0 | `composer update` | `php artisan --version` |
| MySQL | 8.0.46 | `apt-get` (`mysql-server`) with a local datadir | `SELECT VERSION()` → `8.0.46` |
| Flutter | 3.35.1 (stable) | official Linux release archive | `flutter --version` |
| Dart | 3.9.0 | bundled with Flutter | `dart --version` |
| JDK | Temurin 17.0.21.1 | Adoptium tarball | `javac -version` |
| Android SDK | platform 35, build-tools 35.0.0, platform-tools | `sdkmanager` | `platforms/android-35/android.jar` present |

The container refused `chown` and dropped privileges for `apt`/`mysqld`, so MySQL was
initialised with `--user=root` and `apt` was used with `APT::Sandbox::User=root`. These are
environment workarounds only; they are **not** part of the shipped project.

---

## 2. Executed: backend (Laravel)

```bash
composer update --no-interaction          # → 81 packages, "No security vulnerability advisories found"
php artisan key:generate
php artisan migrate:fresh --seed          # → 6 migrations DONE, "Seeded 6 categories, 10 products and 9 users"
php artisan route:list --path=api         # → 20 API routes
php artisan test                          # → sqlite :memory:
DB_CONNECTION=mysql DB_DATABASE=unistore_test php artisan test   # → real MySQL 8.0
```

| Run | Result |
|-----|--------|
| `php artisan test` (SQLite in-memory) | **22 passed, 109 assertions, 0.60 s** |
| `php artisan test` (MySQL 8.0 `unistore_test`) | **22 passed, 109 assertions, 1.54 s** |
| `php artisan migrate:fresh --seed` on MySQL `unistore` | **all 6 migrations + 2 seeders succeeded** |
| `php artisan route:list --path=api` | **20 routes registered** |

Test files: `AuthenticationTest`, `CatalogTest`, `FavoriteAndCartTest`, `PasswordResetTest`.

### Real defect found and fixed by the suite

The first run failed:

```
FAILED  Tests\Feature\FavoriteAndCartTest > cart handles quantity updates and stock limits
Failed asserting that 1298 is identical to 1298.0.
```

Root cause: `response()->json()` serialised `round($subtotal, 2)` with `serialize_precision=-1`,
so an integral total was emitted as `1298` instead of `1298.0` — a price contract that any
decimal client would mis-read. Fix in `app/Http/Controllers/Controller.php`: both the success
and failure envelopes now use `JSON_PRESERVE_ZERO_FRACTION`. Re-run: **22/22 green on both
database drivers.**

### Laravel 11 → 12 upgrade (forced by a real blocker)

`composer install` on the original `laravel/framework: ^11.9` aborted:

```
Your requirements could not be resolved to an installable set of packages.
- Root composer.json requires laravel/framework ^11.9, found laravel/framework[v11.9.0, ..., v11.57.2]
  but these were not loaded, because they are affected by security advisories ("PKSA-8xww-thk8-8pd2", …)
```

Rather than disabling the advisory policy, the framework was moved to `^12.0` (Sanctum `^4.1`,
Tinker `^2.10`), a `composer.lock` was generated and committed, and Composer now reports
**zero** advisories.

---

## 3. Executed: mobile (Flutter)

```bash
flutter pub get      # → "Changed 65 dependencies!"
flutter analyze      # → baseline: 6 issues (2 errors, 3 warnings, 1 info)
flutter test         # → baseline: 12 tests (models only)
```

### Real compile errors fixed (found by `flutter analyze`)

| File | Issue | Fix |
|------|-------|-----|
| `lib/core/state/app_state.dart` | `Future<String?> readToken()` declared as `Future<String>` → *return_of_invalid_type*, a hard build error | signature corrected to `Future<String?>` |
| `lib/core/theme/app_theme.dart` | `cardTheme: CardTheme(...)` no longer assignable on Flutter 3.35 (*argument_type_not_assignable*) | changed to `CardThemeData(...)` |
| `lib/core/state/app_state.dart` | unnecessary `foundation.dart` import | removed |
| `lib/repositories/api_repository.dart` | unused `package:http` import | removed |
| `lib/screens/products/product_details_screen.dart` | unused `Product` import | removed |
| `lib/screens/profile/profile_screen.dart` | unused `api_client` import | removed |

After the fixes: **`flutter analyze` → "No issues found!"**

### Real layout defects found by widget tests

| File | Defect | Fix |
|------|--------|-----|
| `lib/widgets/product_card.dart` | `A RenderFlex overflowed by 15 pixels on the bottom` — fixed 296 px rail height vs. an `AspectRatio` image plus a text block | image block is now `Expanded(flex: 10)` and the info block `Expanded(flex: 12)`, so the card adapts to grid tiles and the rail; old-price row no longer clips |
| `lib/screens/auth/sign_up_screen.dart` | `A RenderFlex overflowed by 4.0 pixels on the right` — the "Already have an account? / Sign in" `Row` exceeded narrow widths | converted to `Wrap` with centred alignment (wraps instead of clipping) |

### New automated suite (written for this delivery)

| File | Covers |
|------|--------|
| `test/support/test_harness.dart` | scripted mock Laravel backend (`MockClient`), real `ApiClient`/`ApiRepository`, `wrapApp` with the production localisations/theme |
| `test/validators_test.dart` | name / email / strong password / confirm / 6-digit OTP rules (mirrors the server rules) |
| `test/api_client_test.dart` | envelope decoding, pagination `meta`, bearer token, 422 field errors, 401 → `onUnauthenticated`, login 401 does **not** fire it, transport failure → `isNetworkError`, empty query pruning |
| `test/session_storage_test.dart` | token+user persistence, `clearSession` keeps onboarding/locale, onboarding flag survives a "restart", corrupt cache degrades to signed-out, Arabic default |
| `test/auth_flow_test.dart` | login validation, invalid email, show/hide password, wrong-credentials banner, successful login → `MainShell` + token in `SharedPreferences`, Login↔Forgot↔SignUp navigation, registration validation, password mismatch, successful registration, forgot-password → OTP screen, OTP validation, wrong code, 60 s resend cooldown, verify → reset → success dialog → Login, weak reset password |
| `test/navigation_flow_test.dart` | splash routing for all three `SharedPreferences` states, onboarding 3 pages + skip persistence, 4 bottom-nav destinations, Home renders **API** data, tab switching, revoked token → Login, logout clears token |
| `test/models_test.dart` | (pre-existing, kept) JSON mapping of Product, Category, User, Cart, HomeFeed |

**Final result — `flutter test`:**

```
00:10 +60: All tests passed!
```

**60 tests, 0 failures.**

---

## 4. Executed: database

* `php artisan migrate:fresh --seed` on MySQL 8.0 → **6 migrations, 2 seeders, 6 categories,
  10 products, 9 users**.
* Live inspection: `SHOW TABLES` → `favorites, migrations, password_reset_codes,
  password_reset_tokens, personal_access_tokens, products, sessions, users`
  (plus `categories`, `cart_items`).
* `mysqldump --no-data` → `database/schema.sql` (**10 `CREATE TABLE`** statements, InnoDB,
  utf8mb4, foreign keys with `ON DELETE CASCADE`).
* `mysqldump --no-create-info categories products` → `database/seed.sql` (6 campus categories,
  10 campus products with Arabic names and SAR prices).

The catalogue is UniStore's own university data (graphing calculator, spiral notebooks,
campus backpack, university hoodie, geometry set, lab goggles, study lamp, …) — **no
SmartStore product was copied.**

---

## 5. Not executed (and why)

| Item | Status | Reason |
|------|--------|--------|
| `flutter build apk --debug` | **NOT EXECUTED** | Gradle started `assembleDebug`, but no APK had been produced when the build environment was recycled (the sandbox removed `/opt`, `/tmp` and the MySQL datadir). No APK is included in the archive, and no APK is claimed. |
| `flutter build apk --release` | **NOT EXECUTED** | depends on the debug build above; additionally the release keystore is out of scope for the academic build |
| Running the app on an emulator/device | **NOT EXECUTED** | no emulator/device is available in this container |
| Real SMTP delivery of the OTP | **NOT EXECUTED** | no SMTP credentials and no outbound mail relay were provided. The delivery path itself **is** covered by tests (`Mail::fake`, `MAIL_MAILER=array`), and `docs/07-SMTP-SETUP.md` documents the real configuration. |
| End-to-end device ↔ Laravel ↔ MySQL session | **NOT EXECUTED** | needs a device; the same contract is covered at the HTTP layer by the Laravel feature tests and at the client layer by the mocked `ApiClient` tests |

Nothing above is marked PASS anywhere in this delivery.

---

## 6. Repository restructuring performed

| Before | After |
|--------|-------|
| `Backend/` | `backend/` |
| `Frontend/` | `mobile/` |
| *(absent)* | `database/` (`migrations/`, `seeders/`, `schema.sql`, `seed.sql`, `README.md`) |
| `docs/` (12 files) | `docs/` (unchanged names, paths corrected) |
| *(absent)* | `scripts/` (7 executable scripts + README) |
| *(absent)* | `FINAL-VALIDATION-REPORT.md`, `REQUIREMENTS-COMPLIANCE.md`, `LICENSE` |

No file was moved without its references being updated: `README.md`, the docs set and the
scripts all use the new `backend/` and `mobile/` paths.

---

## 7. Verdict

| Area | Result |
|------|--------|
| Backend test suite | **PASS** — 22 tests / 109 assertions, SQLite **and** MySQL |
| Backend on MySQL (migrations + seeders) | **PASS** |
| Flutter static analysis | **PASS** — no issues |
| Flutter test suite | **PASS** — 60 tests |
| Repository structure | **PASS** — matches the reference layout |
| Database schema export | **PASS** — `database/schema.sql`, `database/seed.sql` |
| APK artefact | **BLOCKED** in this environment |
| Device/emulator end-to-end run | **NOT EXECUTED** |
| Real email delivery | **NOT EXECUTED** |

Overall: **code, schema and both automated suites are verified by real executions; the Android
artefact and device-level validation remain for a machine with a working Android toolchain.**
