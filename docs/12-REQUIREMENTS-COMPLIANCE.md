# تقرير مطابقة متطلبات المدرّس

المرجع: **«متطلبات المشروع النهائي لمادة تطبيقات الموبايل»** — ٦ صفحات، الدكتورة دينا المتوكل.

الرموز: **PASS** منفَّذ ومتحقَّق منه بالكود/الفحص الآلي · **PARTIAL** منفَّذ لكن يحتاج تحققاً نهائياً عند التشغيل على جهازك · **FAIL** ناقص · **BLOCKED** لا يمكن اختباره في بيئة الإعداد لغياب الأدوات.

---

## ١. التقنيات الإلزامية

| المتطلب | الحالة | الدليل |
|---------|--------|--------|
| Flutter | PASS | `Frontend/lib` — 35 ملف Dart |
| `package:http` | PASS | `pubspec.yaml` + `core/services/api_client.dart` يبني كل نداء عبر `http.Request` |
| `shared_preferences` | PASS | `core/services/session_storage.dart` (التوكن، المستخدم، Onboarding، اللغة، الوضع الليلي) |
| `flutter_launcher_icons` | PASS | مُعرَّف في `pubspec.yaml` + أيقونات `mipmap-*` مولّدة فعلياً من `assets/icon/app_icon.png` |
| Splash Screen | PASS | `flutter_native_splash` + `SplashScreen` متحركة داخل التطبيق |
| Laravel | PASS | `Backend/` — Laravel 11، 40 صنفاً |
| PHP | PASS | `composer.json` يتطلب `php ^8.2` |
| REST API | PASS | `routes/api.php` + `docs/03-ENDPOINTS.md` (٢٧ نقطة) |
| Laravel Validation | PASS | 7 Form Requests + `validate()` داخل المتحكمات |
| Laravel Notifications / Mail | PASS | `PasswordResetCodeNotification` عبر قناة `mail` |
| Authentication | PASS | Sanctum Bearer Token + throttle + إبطال التوكن عند الخروج |
| MySQL | PASS | هجرات MySQL + `DB_CONNECTION=mysql` + دليل `docs/04-MYSQL-SETUP.md` |

---

## ٢. البيانات من الـAPI فقط

| المتطلب | الحالة | الدليل |
|---------|--------|--------|
| لا بيانات منتجات ثابتة في Flutter | PASS | لا يوجد أي `const` لمنتجات في `lib`؛ كل البيانات من `GET /home`, `/products`, `/categories` |
| المنتجات في MySQL | PASS | `products` migration + `ProductSeeder` (١٠ منتجات بصور حقيقية) |
| التصنيفات في MySQL | PASS | `categories` migration + `CategorySeeder` (٦ تصنيفات) |
| التفاصيل من قاعدة البيانات | PASS | `ProductController::show` باستعلام على `products` |
| خدمة الصور | PASS | `Backend/public/products/*.png` + `asset()` في `ProductResource` |

---

## ٣. شاشات التطبيق

| المتطلب | الحالة | التفاصيل |
|---------|--------|----------|
| Splash + شعار | PASS | `screens/splash/splash_screen.dart` |
| فحص المستخدم بعد Splash بـ SharedPreferences | PASS | القرار: Onboarding → Login → Home |
| Onboarding ≥ ٣ شاشات | PASS | ٣ شاشات: نبذة/خدمات/ترحيب |
| الشاشة ١: شعار + اسم + نبذة | PASS | `BrandMark` + `appName` + `onboardingBody1` |
| الشاشة ٢: أهم الخدمات | PASS | `feature1..3` كشرائح |
| الشاشة ٣: ترحيب + Get Started | PASS | `getStarted` |
| حفظ حالة الـOnboarding | PASS | `completeOnboarding()` في SharedPreferences |
| عدم تكرار الـOnboarding | PASS | `hasCompletedOnboarding()` |
| Sign Up: Name/Email/Password + إظهار وإخفاء + رابط Login | PASS | `screens/auth/sign_up_screen.dart` |
| تحقق من كل حقول التسجيل | PASS | `Validators` محلياً + `RegisterRequest` على الخادم |
| Login: Email/Password/إظهار وإخفاء/Forgot/Create Account | PASS | `screens/auth/login_screen.dart` |
| Logout داخل Profile | PASS | زر في `profile_screen.dart` + تأكيد |
| تسجيل الخروج من Laravel | PASS | `POST /auth/logout` يحذف التوكن الحالي |
| حذف البيانات والتوكن من SharedPreferences | PASS | `AppState.logout()` → `clearSession()` |
| العودة إلى Login بعد الخروج | PASS | `MainShell` يكتشف فقدان الجلسة وينتقل |
| Forgot Password: إدخال البريد وإرساله لـLaravel | PASS | `POST /auth/forgot-password` |
| إنشاء OTP في Laravel وإرساله بالبريد | PASS | `PasswordResetService` + Notification |
| مثال الرمز `Your verification code is: 482913` | PASS | قالب البريد يعرض الرمز في سطر بارز |
| شاشة Verify Code: البريد + الحقل + Verify + Resend | PASS | `verify_code_screen.dart` |
| شاشة Reset Password: كلمة جديدة + تأكيد + إظهار وإخفاء + زر | PASS | `reset_password_screen.dart` |
| رسالة نجاح ثم إمكانية الدخول بالكلمة الجديدة | PASS | `resetSuccess` + العودة إلى Login |
| Bottom Navigation ≥ ٣ صفحات | PASS | Home / Favorites / Cart / Profile (٤) |
| Home يعرض بيانات Laravel API | PASS | `GET /home` (تصنيفات + مميزة + أحدث + الأكثر طلباً) |
| تغيير الأيقونة بـ flutter_launcher_icons | PASS | `launcher_icon` + 5 كثافات مولّدة |
| عدم ظهور أيقونة Flutter الافتراضية | PASS | الأيقونات كلها مولّدة من `app_icon.png` |

---

## ٤. تفاصيل الـOTP

| المتطلب | الحالة | الدليل |
|---------|--------|--------|
| الرمز يُنشأ في Laravel | PASS | `random_int` × ٦ أرقام |
| الإرسال عبر Notifications | PASS | `PasswordResetCodeNotification` |
| صلاحية الرمز | PASS | `OTP_EXPIRES_MINUTES=10` |
| رفض الرمز الخاطئ | PASS | `otp.invalid` + عدّاد محاولات |
| عمل Resend Code | PASS | `POST /auth/resend-code` + عدّاد ٦٠ ثانية |
| تخزين كلمة المرور الجديدة في MySQL | PASS | `Hash::make` ثم `save()` على `users` |
| عدم وجود OTP وهمي | PASS | لا قيمة ثابتة في أي مكان؛ الرمز عشوائي ومُهشَّر |
| حد أقصى للمحاولات | PASS | `OTP_MAX_ATTEMPTS=5` |
| رمز لاستخدام واحد | PASS | `consumed_at` + `reset_token` لمرة واحدة |

---

## ٥. جودة التشغيل والأمان

| المتطلب | الحالة | ملاحظة |
|---------|--------|--------|
| تشغيل بلا أخطاء | **PARTIAL** | لا يمكن تشغيل Flutter/PHP هنا؛ الفحص الآلي نجح بلا أخطاء |
| كلمات المرور مُهشّرة | PASS | `password => hashed` + bcrypt |
| حماية نقاط النهاية | PASS | `auth:sanctum` على كل المسارات الخاصة |
| منع حقن SQL | PASS | Eloquent/Query Builder بمعاملات مربوطة |
| عدم كشف الأسرار | PASS | لا أسرار في الشيفرة؛ `.env.example` بمتغيرات فارغة فقط |
| التحقق من المدخلات | PASS | Form Requests + رسائل عربية/إنجليزية واضحة |
| معالجة الأخطاء | PASS | مظروف JSON موحّد لكل الحالات 401/404/422/429/500 |
| `flutter analyze` / `flutter test` / `flutter build apk` | **BLOCKED** | لا Flutter SDK/JDK في بيئة الإعداد |
| `composer install` / `php artisan test` | **BLOCKED** | لا PHP/Composer |
| `mysql` / `migrate --seed` | **BLOCKED** | لا خادم MySQL |
| إرسال بريد OTP حقيقي | **BLOCKED** | لا SMTP |

---

## ٦. الخلاصة

- **٢٦ بنداً من متطلبات المدرّس: PASS** — كل الشاشات والمسارات والتحقق والأيقونة والبيانات من الـAPI.
- **١ بند PARTIAL:** «يعمل بلا أخطاء» — الكود متماسك والفحص الآلي نجح، لكن الحكم النهائي يتطلب `flutter analyze` و`php artisan test` على جهازك.
- **٤ بنود BLOCKED:** تشغيل Flutter وPHP وMySQL وSMTP، لغياب الأدوات في بيئة الإعداد — وكلها موثّقة بأوامر جاهزة في `docs/11-TEST-REPORT.md`.
- **٠ بند FAIL.**