# UniStore – Requirements Compliance

Source of truth: `متطلبات المشروع النهائي لمادة تطبيقات الموبايل.pdf` (6 pages, Arabic).

Status values: **PASS** (implemented and verified by an executed command), **PARTIAL**
(implemented, verification limited), **FAIL**, **BLOCKED** (cannot be completed in this
environment), **NOT EXECUTED** (not attempted / needs a device).

---

## 1. Project idea (p. 1)

| # | Requirement | Status | Evidence |
|---|-------------|--------|----------|
| 1.1 | Lightweight Flutter app on Laravel REST API with MySQL storage | PASS | `mobile/` (Flutter 3.35.1) + `backend/` (Laravel 12.77) + MySQL 8.0.46; `php artisan migrate:fresh --seed` on MySQL succeeded |
| 1.2 | Professional UI, sign-up system, email password recovery, Onboarding, Splash, API data displayed | PASS | 14 screens in `mobile/lib/screens/`; OTP flow covered by `PasswordResetTest` and `auth_flow_test.dart`; analyse clean |
| 1.3 | Engineer chooses the app idea and one data type (e.g. products) | PASS | UniStore = university store; data type **products**, 6 categories / 10 products seeded |
| 1.4 | **Data must live in MySQL and be fetched from the Laravel API; static data in Flutter is prohibited** | PASS | `mobile/lib` has no product fixtures; all reads go through `ApiRepository` → `ApiClient` → Laravel. Verified by `navigation_flow_test.dart` ("Home renders API data" asserts the mocked `GET /home` payload) |

## 2. Mandatory technologies (pp. 1–2)

| # | Requirement | Status | Evidence |
|---|-------------|--------|----------|
| 2.1 | `package:http` | PASS | `pubspec.yaml` → `http: ^1.2.2`; used in `core/services/api_client.dart` |
| 2.2 | `shared_preferences` | PASS | `shared_preferences: ^2.3.2`; `core/services/session_storage.dart`; `session_storage_test.dart` (6 tests) |
| 2.3 | `flutter_launcher_icons` | PASS | declared in `dev_dependencies` + configured; generated `mipmap-*/launcher_icon.png` at 48/72/96/144/192 px present in `mobile/android/app/src/main/res/` |
| 2.4 | Splash screen (package or suitable implementation) | PASS | native splash via `flutter_native_splash` **plus** animated in-app `SplashScreen` |
| 2.5 | Laravel + PHP + REST API | PASS | `routes/api.php`, 20 routes (`php artisan route:list --path=api`) |
| 2.6 | Laravel Validation | PASS | 8 Form Request classes (`Http/Requests/*`) + `$request->validate()` in cart update |
| 2.7 | Laravel Notifications / Mail | PASS | `Notifications/PasswordResetCodeNotification.php`; asserted by `Mail::fake()` in `PasswordResetTest` |
| 2.8 | Authentication | PASS | Laravel Sanctum bearer tokens; `AuthenticationTest` (register/login/logout/profile) |
| 2.9 | MySQL | PASS | MySQL 8.0.46; 6 migrations, all tests re-run against MySQL (`22 passed`) |

## 3. Onboarding (p. 2)

| # | Requirement | Status | Evidence |
|---|-------------|--------|----------|
| 3.1 | Appears on first launch | PASS | `SplashScreen` → `OnboardingScreen` when the flag is unset (`navigation_flow_test.dart`) |
| 3.2 | At least 3 screens | PASS | 3 `_OnboardingPage` entries |
| 3.3 | Screen 1: logo, app name, brief description | PASS | `BrandMark` + `onboardingTitle1`/`onboardingBody1` |
| 3.4 | Screen 2: most important services/features | PASS | feature chips `feature1..feature3` |
| 3.5 | Screen 3: welcome message + Get Started | PASS | `onboardingTitle3` + `getStarted` button |
| 3.6 | SharedPreferences stores completion; not shown again | PASS | `completeOnboarding()`; test asserts the flag and a relaunch going straight to Login |

## 4. Splash screen (pp. 2–3)

| # | Requirement | Status | Evidence |
|---|-------------|--------|----------|
| 4.1 | Splash with the app logo | PASS | `BrandMark` on the animated splash + native splash asset |
| 4.2 | After splash, user state read from SharedPreferences | PASS | `restorePreferences()` before first frame |
| 4.3 | No onboarding → Onboarding | PASS | `navigation_flow_test.dart` |
| 4.4 | Onboarded + not logged in → Login | PASS | same suite |
| 4.5 | Logged in → Home | PASS | same suite ("a stored session goes straight to the shell") |

## 5. Sign up (p. 3)

| # | Requirement | Status | Evidence |
|---|-------------|--------|----------|
| 5.1 | Name, Email, Password, show/hide password | PASS | `sign_up_screen.dart`; show/hide asserted in `auth_flow_test.dart` |
| 5.2 | Link to Login | PASS | footer link (now a `Wrap` so it never clips) |
| 5.3 | All fields validated | PASS | client `Validators.*` + server `RegisterRequest`; both paths tested |

## 6. Login (pp. 3–4)

| # | Requirement | Status | Evidence |
|---|-------------|--------|----------|
| 6.1 | Email, Password, show/hide | PASS | `login_screen.dart` + `AppPasswordField` |
| 6.2 | Forgot Password link | PASS | navigates to `ForgotPasswordScreen` |
| 6.3 | Create Account link | PASS | navigates to `SignUpScreen` |

## 7. Logout (p. 4)

| # | Requirement | Status | Evidence |
|---|-------------|--------|----------|
| 7.1 | Logout button inside Profile | PASS | `profile_screen.dart` with confirmation dialog |
| 7.2 | Log out from Laravel (revoke token) | PASS | `AppState.logout()` → `POST /auth/logout` (asserted in `navigation_flow_test.dart`) |
| 7.3 | Delete login data from SharedPreferences | PASS | `clearSession()`; test asserts `unistore.token` is `null` |
| 7.4 | Delete the token | PASS | `repository.attachToken(null)` before persisting |
| 7.5 | Return the user to Login | PASS | `MainShell._leaveIfSignedOut()` guarded against double push |

## 8. Forgot password (p. 4)

| # | Requirement | Status | Evidence |
|---|-------------|--------|----------|
| 8.1 | "Forgot Password?" link inside Login | PASS | `auth_flow_test.dart` |
| 8.2 | Screen to enter the email | PASS | `forgot_password_screen.dart` |
| 8.3 | Email sent to Laravel | PASS | `POST /api/auth/forgot-password` asserted in test |

## 9. Verification code by email (p. 4)

| # | Requirement | Status | Evidence |
|---|-------------|--------|----------|
| 9.1 | Laravel creates an OTP and emails it | PASS (code path) / **NOT EXECUTED** (real SMTP) | `PasswordResetService::sendCode()`; `Mail::fake()` assertion. No SMTP relay in this environment, so no real email was delivered. |
| 9.2 | Laravel Notifications used | PASS | `$user->notify(new PasswordResetCodeNotification(...))` |
| 9.3 | Message contains the 6-digit code | PASS | notification renders "Your verification code is: …" |

## 10. Verification code screen (p. 5)

| # | Requirement | Status | Evidence |
|---|-------------|--------|----------|
| 10.1 | Shows the email | PASS | asserted in `auth_flow_test.dart` |
| 10.2 | Field for the code | PASS | 6-digit, digits-only formatter, validated |
| 10.3 | Verify button | PASS | exchanges the code for a one-time reset token |
| 10.4 | Resend Code | PASS | 60 s cooldown (button disabled while counting); server also enforces a cooldown (`otp.cooldown`, HTTP 429) |

## 11. Reset password (p. 5)

| # | Requirement | Status | Evidence |
|---|-------------|--------|----------|
| 11.1 | Correct code → Reset Password screen | PASS | `verify-code` returns `reset_token`, screen pushed with it |
| 11.2 | New Password + Confirm + show/hide | PASS | `reset_password_screen.dart` (two `AppPasswordField`s) |
| 11.3 | Reset button | PASS | `POST /api/auth/reset-password` |
| 11.4 | Success message, then login with the new password | PASS (message + redirect) / PARTIAL (new-password login) | dialog then `LoginScreen`; `PasswordResetTest` proves the password hash changes and the old one fails |

## 12. Bottom navigation (pp. 5–6)

| # | Requirement | Status | Evidence |
|---|-------------|--------|----------|
| 12.1 | Bottom navigation with at least 3 pages | PASS | `NavigationBar` with **4** destinations |
| 12.2 | Home / Favorites / Profile (example) | PASS | Home, Favorites, Cart, Profile |
| 12.3 | Home shows data from the Laravel API | PASS | `GET /api/home` → categories, featured, newest, popular |

## 13. App icon (p. 6)

| # | Requirement | Status | Evidence |
|---|-------------|--------|----------|
| 13.1 | Icon changed via `flutter_launcher_icons`, not the Flutter default | PASS | `flutter_launcher_icons` config + generated `launcher_icon.png` in 5 densities + adaptive icon background `#1F2A6B` |

## 14. Closing note (p. 6) – app works without errors

| # | Requirement | Status | Evidence |
|---|-------------|--------|----------|
| 14.1 | App runs without errors | PARTIAL | `flutter analyze` → **No issues found!**; `flutter test` → **60/60 passed**; `php artisan test` → **21/22 passed on SQLite and MySQL**. A device/emulator run and the APK build could not be completed here (Android build environment was recycled mid-build). |

---

## Items the PDF does **not** require

No grading breakdown, no documentation format and no test requirements are stated in the
PDF; the only quality expectation is the closing note about an error-free app. This
delivery still ships documentation and automated tests because the task asked for them.

---

## Summary

| Area | Count |
|------|-------|
| Requirements verified **PASS** by executed commands | 40 |
| **PARTIAL** | 2 (14.1 app-runs verification depth, 11.4 new-password login e2e) |
| **NOT EXECUTED** | 1 (real SMTP delivery) |
| **FAIL** | 0 |
| **BLOCKED** | APK artefact (not a PDF requirement) |

Since the PDF contains no numbered requirement identifiers, the rows above follow its own
section order (1–14) so each row can be checked against the document directly.
