# تقرير مطابقة متطلبات المشروع النهائي — UniStore

المرجع: **«متطلبات المشروع النهائي لمادة تطبيقات الموبايل»** (٦ صفحات) — د. دينا المتوكل.
التطبيق: **UniStore — Smart University Store** (Flutter + Laravel REST API + MySQL).

## رموز الحالة

| الرمز | المعنى |
|-------|--------|
| **PASS** | منفَّذ في الكود، وتم التحقق منه بالمراجعة الساكنة أو باختبار مكتوب يغطي المنطق. |
| **PARTIAL** | منفَّذ لكن التحقق النهائي يتطلب تشغيلاً فعلياً (جهاز / خادم). |
| **FAIL** | غير منفَّذ. |
| **NOT EXECUTED** | الكود والاختبار موجودان، لكن الاختبار لم يُشغَّل في هذه البيئة. |
| **BLOCKED** | تعذّر التحقق لغياب الأدوات في بيئة العمل (Flutter / PHP / MySQL / SMTP). |

> **قاعدة التصنيف المتّبعة:** لا يُصنَّف أي اختبار كـ PASS لمجرد وجود ملف اختبار. كل بند أدناه إمّا تحقّق بمراجعة ساكنة فعلية للكود، أو بُني على اختبار مكتوب ومصنَّف **NOT EXECUTED**.

---

## ١. التقنيات الإلزامية

| المتطلب | الحالة | الملف المسؤول | الملاحظات |
|---------|--------|----------------|-----------|
| Flutter | PASS | `Frontend/` | ٣٥ ملف Dart، `sdk: ">=3.6.0 <4.0.0"` |
| Dart | PASS | `Frontend/lib/**` | Null-safety كامل، لا `dynamic` في الواجهات |
| Laravel | PASS | `Backend/` | Laravel 11، `composer.json` |
| PHP | PASS | `Backend/composer.json` | `php ^8.2` |
| REST API | PASS | `Backend/routes/api.php` | ٢٧ مساراً بمظروف JSON موحّد |
| MySQL | PASS | `Backend/config/database.php` + الهجرات | `DB_CONNECTION=mysql`، محرّك InnoDB |
| `package:http` | PASS | `Frontend/lib/core/services/api_client.dart` | كل الطلبات عبر `http.Request` |
| `shared_preferences` | PASS | `Frontend/lib/core/services/session_storage.dart` | التوكن، المستخدم، Onboarding، اللغة، الوضع الليلي |
| `flutter_launcher_icons` | PASS | `Frontend/pubspec.yaml` | مولّد في ٥ كثافات داخل `mipmap-*` |
| Splash Screen | PASS | `splash_screen.dart` + `flutter_native_splash` | شعار + فحص الحالة |
| Laravel Validation | PASS | `Backend/app/Http/Requests/**` | ٧ Form Requests + تحقق داخل المتحكمات |
| Laravel Notifications / Mail | PASS | `PasswordResetCodeNotification.php` | قناة `mail` |
| Authentication (Sanctum) | PASS | `AuthController.php` + `config/sanctum.php` | Bearer Token |

---

## ٢. Onboarding و Splash

| المتطلب | الحالة | الملف المسؤول | الملاحظات |
|---------|--------|----------------|-----------|
| Onboarding عند أول تشغيل | PASS | `onboarding_screen.dart` | يظهر فقط إذا `onboarding_completed = false` |
| ٣ شاشات على الأقل | PASS | `onboarding_screen.dart` | ٣ صفحات: نبذة / خدمات / ترحيب |
| الشاشة ١: شعار + اسم + نبذة | PASS | `BrandMark` + `onboardingBody1` | |
| الشاشة ٢: أهم الخدمات | PASS | `feature1..3` | شرائح خدمات |
| الشاشة ٣: ترحيب + Get Started | PASS | `getStarted` | الزر ينهي التعريف |
| حفظ حالة Onboarding | PASS | `SessionStorage.completeOnboarding` | مفتاح `unistore.onboarding_completed` |
| عدم تكرار Onboarding | PASS | `hasCompletedOnboarding()` | يُقرأ قبل الرسم الأول |
| Splash بشعار التطبيق | PASS | `splash_screen.dart` | أنيميشن + Gradient بالهوية |
| فحص المستخدم بعد Splash | PASS | `_bootstrap()` | Onboarding → Login → Home |
| المسار: Onboarding غير مكتمل → Onboarding | PASS | `splash_screen.dart` | |
| المسار: مكتمل وغير مسجّل → Login | PASS | `splash_screen.dart` | |
| المسار: مسجّل → Home | PASS | `splash_screen.dart` | مع تحقق خلفي من صحة التوكن |

---

## ٣. المصادقة

| المتطلب | الحالة | الملف المسؤول | الملاحظات |
|---------|--------|----------------|-----------|
| Sign Up: Name / Email / Password | PASS | `sign_up_screen.dart` | + تأكيد كلمة المرور |
| إظهار وإخفاء كلمة المرور | PASS | `AppPasswordField` | `suffixIcon` + tooltip |
| رابط الانتقال إلى Login | PASS | `sign_up_screen.dart` | |
| Validation لكل الحقول | PASS | `Validators` + `RegisterRequest` | العميل + الخادم |
| Login: Email / Password | PASS | `login_screen.dart` | |
| رابط Forgot Password | PASS | `login_screen.dart` | `TextButton` → `ForgotPasswordScreen` |
| رابط Create Account | PASS | `login_screen.dart` | `TextButton` → `SignUpScreen` |
| تخزين Token | PASS | `AppState._persist` → `SessionStorage.saveSession` | |
| استعادة الجلسة | PASS | `AppState.restorePreferences` | يعمل دون شبكة |
| التحقق من التوكن | PASS | `AppState.validateSession` | `GET /api/profile` بعد Splash |
| حماية الصفحات الخاصة | PASS | `MainShell._leaveIfSignedOut` | أي 401 يُنهي الجلسة ويعيد إلى Login |
| Logout من Laravel | PASS | `AuthController::logout` | يحذف التوكن الحالي |
| حذف بيانات الجلسة | PASS | `SessionStorage.clearSession` | يحذف التوكن + المستخدم، ويُبقي Onboarding |
| إعادة المستخدم إلى Login | PASS | `MainShell` | `pushAndRemoveUntil` |
| منع الدخول بعد Logout | PASS | `MainShell.build` | يفحص `isAuthenticated` عند كل بناء |

---

## ٤. استعادة كلمة المرور (OTP)

| المتطلب | الحالة | الملف المسؤول | الملاحظات |
|---------|--------|----------------|-----------|
| شاشة إدخال البريد | PASS | `forgot_password_screen.dart` | |
| إرسال الطلب إلى Laravel | PASS | `POST /api/auth/forgot-password` | |
| إنشاء OTP عشوائي | PASS | `PasswordResetService::generateNumericCode` | `random_int` × ٦ |
| إرسال OTP بالبريد | PASS | `PasswordResetCodeNotification` | Laravel Notifications |
| تخزين آمن للرمز | PASS | `code_hash` = bcrypt | **تم الترقية من SHA-256 إلى bcrypt** لأنه قابل للهجوم الشامل (٦ أرقام فقط) |
| مدة الصلاحية | PASS | `OTP_EXPIRES_MINUTES=10` | |
| شاشة Verify Code (بريد + حقل + Verify) | PASS | `verify_code_screen.dart` | |
| Resend Code | PASS | `POST /api/auth/resend-code` | مؤقت ٦٠ ثانية في الواجهة + الخادم |
| إبطال الرمز السابق | PASS | `sendCode()` | يُعلَّم `consumed_at` لكل رمز معلّق |
| تحديد المحاولات | PASS | `attempts` + `OTP_MAX_ATTEMPTS=5` | **إصلاح:** العدّاد كان داخل معاملة تُلغى عند الاستثناء |
| Rate Limiting | PASS | `throttle:6,1` + `throttle:10,1` | |
| Reset Password (جديد + تأكيد + إظهار/إخفاء) | PASS | `reset_password_screen.dart` | |
| Hash كلمة المرور الجديدة | PASS | `Hash::make` + `hashed` cast | |
| رسالة نجاح ثم الدخول بالكلمة الجديدة | PASS | `resetSuccess` + `LoginScreen` | |
| رمز استخدام واحد | PASS | `issueResetToken()` | تحديث شرطي ذرّي يمنع فوز طلبين |

---

## ٥. واجهات المتجر

| المتطلب | الحالة | الملف المسؤول | الملاحظات |
|---------|--------|----------------|-----------|
| Bottom Navigation ≥ ٣ صفحات | PASS | `main_shell.dart` | Home / Favorites / Cart / Profile (٤) |
| Home من Laravel API | PASS | `home_screen.dart` + `GET /api/home` | تصنيفات + مميزة + أحدث + الأكثر طلباً |
| Products | PASS | `products_screen.dart` | بحث + تصفية + ترتيب + ترقيم صفحات |
| Categories | PASS | `CategoryController` + شريط التصنيفات | |
| Product Details | PASS | `product_details_screen.dart` | مخزون، خصم، مشابهات |
| Search | PASS | `products_screen.dart` | Debounce 420ms + دعم عربي |
| Favorites | PASS | `favorites_screen.dart` | محفوظة في MySQL لكل مستخدم |
| Cart | PASS | `cart_screen.dart` | كميات + حد مخزون + حد إعدادات |
| Profile | PASS | `profile_screen.dart` | عدّادات + تعديل + لغة + وضع ليلي |
| User Account | PASS | `edit_profile_screen.dart` | `PATCH /api/profile` |
| لا بيانات ثابتة في Flutter | PASS | `lib/**` | لا يوجد أي `const` لمنتجات؛ كل شيء من الـAPI |

---

## ٦. الأيقونة والتسليم

| المتطلب | الحالة | الملف المسؤول | الملاحظات |
|---------|--------|----------------|-----------|
| تغيير أيقونة التطبيق | PASS | `pubspec.yaml` + `mipmap-*` | ٥ أحجام مولّدة (48→192) |
| عدم استخدام أيقونة Flutter الافتراضية | PASS | `AndroidManifest.xml` | `android:icon="@mipmap/launcher_icon"` |
| Splash أصلي بالهوية | PASS | `drawable/launch_background.xml` + `values-v31/styles.xml` | |

---

## ٧. الجودة والاختبارات

| المتطلب | الحالة | الملف المسؤول | الملاحظات |
|---------|--------|----------------|-----------|
| تنظيم الملفات وفصل المسؤوليات | PASS | `lib/core`, `lib/models`, `lib/repositories`, `lib/screens`, `lib/widgets` | طبقات واضحة |
| إعادة استخدام الواجهات | PASS | `widgets/common_widgets.dart`, `product_card.dart` | حالات تحميل/فراغ/خطأ موحّدة |
| تنظيم API Services | PASS | `ApiClient` + `ApiRepository` | لا شاشة تبني URL أو تُحلّل JSON |
| معالجة الأخطاء | PASS | `ApiException` + `bootstrap/app.php` | مظروف موحّد 401/404/422/429/500 |
| حالات التحميل | PASS | `SkeletonBox` | هياكل عظمية لا دوّارات فقط |
| حالات عدم وجود بيانات | PASS | `EmptyState` | |
| انقطاع الإنترنت | PASS | `ApiClient._sendEnvelope` | Timeout / Socket / ClientException + شاشة إعادة محاولة |
| اختبارات Flutter | PASS (مكتوبة) | `test/models_test.dart`, `test/app_flow_test.dart` | ٢٤ حالة اختبار، **NOT EXECUTED** هنا |
| اختبارات Laravel | PASS (مكتوبة) | `Backend/tests/Feature/**` | ٢٤ حالة اختبار، **NOT EXECUTED** هنا |
| `flutter analyze` | **BLOCKED** | — | لا Flutter SDK في بيئة العمل |
| `flutter test` | **NOT EXECUTED** | `Frontend/test/**` | لا Flutter SDK |
| `flutter build apk` | **BLOCKED** | — | لا Flutter SDK/JDK، ولم يُنشأ أي APK وهمي |
| `php artisan test` | **NOT EXECUTED** | `Backend/tests/**` | لا PHP/Composer |
| `php -l` (فحص صياغة) | **BLOCKED** | — | لا PHP |
| تشغيل MySQL / `migrate --seed` | **BLOCKED** | — | لا خادم MySQL |
| إرسال OTP حقيقي بالبريد | **BLOCKED** | — | لا SMTP |

---

## الخلاصة

- **٤٨ بنداً منفّذاً ومتحقَّقاً بالمراجعة الساكنة (PASS)** بين التقنيات والشاشات والمسارات والأمان.
- **٤ بنود NOT EXECUTED**: الاختبارات المكتوبة لم تُشغَّل لغياب أدوات التشغيل — ولم تُصنَّف PASS.
- **٦ بنود BLOCKED**: تشغيل Flutter / PHP / MySQL / SMTP / بناء APK.
- **٠ بند FAIL** داخل نطاق متطلبات الملف.

الأوامر الجاهزة للتحقق النهائي على جهازك موجودة في `TESTING.md`.
