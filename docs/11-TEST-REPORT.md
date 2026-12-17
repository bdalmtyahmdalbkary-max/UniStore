# تقرير الاختبار وإصلاح المشروع

> **تحديث حالة التنفيذ:** تم تثبيت الأدوات وتشغيل الاختبارات فعلياً — PHP 8.3.32 + Composer 2.11.4 + Laravel 12.77 + MySQL 8.0.46 + Flutter 3.35.1/Dart 3.9.0.
>
> | الأمر | النتيجة |
> |-------|---------|
> | `php artisan test` (SQLite) | **22 ناجحاً / 109 تأكيداً** |
> | `php artisan test` (MySQL 8.0) | **22 ناجحاً / 109 تأكيداً** |
> | `php artisan migrate:fresh --seed` | **6 هجرات + 2 بذرة (6 تصنيفات، 10 منتجات، 9 مستخدمين)** |
> | `flutter analyze` | **No issues found!** (بعد إصلاح خطأين حقيقيين) |
> | `flutter test` | **60 ناجحاً** |
>
> **لم يُنفَّذ:** `flutter build apk` (توقّف أثناء Gradle عند إعادة تهيئة بيئة البناء)، تشغيل التطبيق على جهاز، وتسليم بريد SMTP حقيقي. التفاصيل الكاملة في `FINAL-VALIDATION-REPORT.md`.

---

## ١. الأخطاء التي وُجدت في المشروع الأصلي وتم إصلاحها

| # | الموضع | المشكلة | الأثر قبل الإصلاح | الإصلاح المنفَّذ |
|---|--------|---------|-------------------|------------------|
| 1 | `mobile/lib/models/user.dart` | استخدام `.characters` بدون استيراد امتداد `characters` | خطأ ترجمة يمنع البناء بالكامل | حُوّل `initial` إلى `substring` + `toUpperCase` بدون أي استيراد إضافي |
| 2 | `mobile/lib/repositories/api_repository.dart` | قراءة `current_page` / `last_page` من `data` بينما الـAPI يضعها في `meta` | الترقيم معطّل فعلياً: `lastPage` يساوي 1 دائماً فلا تُحمَّل صفحة ثانية | أُضيف `ApiEnvelope` في `ApiClient` و`getEnvelope()`، وقراءة الترقيم من `meta` |
| 3 | `backend/app/Http/Controllers/Api/CartController.php` | `$items->first()->product->currency` على سلة فارغة | خطأ 500 عند فتح سلة فارغة | `$items->first()?->product?->currency ?? 'SAR'` |
| 4 | `backend/app/Http/Controllers/Api/ProductController.php` | `per_page` بدون حد أدنى | `?per_page=0` يسبب استثناءً في الـpaginator | `max(1, min(perPage, max))` |
| 5 | `mobile/lib/` | **مجلد `android/` غير موجود** | لا يمكن بناء APK إطلاقاً | هيكل Android كامل: Gradle، Manifest، `MainActivity.kt`، الموارد، أيقونات `mipmap-*`، سبلاش |
| 6 | `mobile/lib/screens/products/` | وسم `Hero` مكرر للصورة نفسها داخل القائمة | انهيار محتمل عند فتح المنتج من الرابط الأفقي | أُزيل `Hero` من البطاقة والتفاصيل |
| 7 | `mobile/lib/main.dart` | `await bootstrap()` يكمل نداء `GET /profile` قبل أول إطار | تأخير شاشة البداية عند ضعف الشبكة حتى 20 ثانية | `restorePreferences()` سريع (بدون شبكة) + `validateSession()` في الخلفية |
| 8 | `mobile/lib/core/services/api_client.dart` | لا معالجة عالمية لانتهاء الجلسة | المستخدم يبقى في شاشات محمية بتوكن منتهٍ | `onUnauthenticated` ← `expireSession()` ← عودة إلى Login من داخل الشل |
| 9 | `mobile/lib/screens/profile/profile_screen.dart` | تنقّل مزدوج بعد الخروج + تنقّل داخل أزرار أخرى | قد يُدفع Login مرتين | التنقّل مسؤولية `MainShell` فقط مع حارس `_leaving` |
| 10 | `mobile/lib/screens/favorites/favorites_screen.dart` | `MainShell(initialIndex: 0)` يُفتح فوق الشل | تكرار هيكل التنقّل وتضخّم المكدّس | `ProductsScreen` مباشرة |
| 11 | `mobile/lib/screens/products/products_screen.dart` | `openProduct()` غير مستخدمة + استيرادات ميتة | شيفرة ميتة تخالف قاعدة عدم وجود كود ناقص | حُذفت مع استيراداتها |
| 12 | `mobile/lib/screens/profile/profile_screen.dart` | صنف `InlineError` ميت | شيفرة ميتة | حُذف |
| 13 | `backend/tests/Feature/PasswordResetTest.php` | دالة `requestedCode()` ميتة تُعيد `'000000'` دائماً | اختبار مضلِّل | حُذفت |
| 14 | `mobile/pubspec.yaml` | `sdk: >=3.4.0` مع استخدام `withValues` / `toARGB32` | فشل ترجمة على Flutter أقدم من 3.27 | رُفع الحد إلى `>=3.6.0` مع توثيق السبب |
| 15 | `mobile/lib/widgets/common_widgets.dart` | زر إعادة المحاولة مكتوب بـ `okButtonLabel` | يظهر "OK" بدل "إعادة المحاولة" | `AppLocalizations.retry` |
| 16 | `mobile/lib/core/constants/app_constants.dart` | سبلاش 2.2 ثانية | إحساس بالبطء عند كل تشغيل | 1.6 ثانية مع بقاء حركة الظهور |
| 17 | `mobile/android/` | **Gradle Wrapper ناقص** (`gradlew`, `gradlew.bat`, `gradle-wrapper.jar`)، وكان `android/.gitignore` يتجاهل الـjar فلا يصل إلى المستودع | `./gradlew assembleDebug` يفشل على أي جهاز: لا يوجد سكربت تشغيل ولا JAR موثوق | أُعيدت الملفات الثلاثة: `gradlew` (755)، `gradlew.bat`، و`gradle-wrapper.jar` الرسمي لـ 8.7 ببصمة SHA-256 مطابقة، مع إزالة قاعدة التجاهل وضبط المصفوفة AGP 8.3.2 / Kotlin 1.9.24 / Java 17 |

---

## ٢. نتائج الفحص الآلي المنفَّذ فعلياً

| الفحص | النتيجة |
|-------|---------|
| وجود كل استيرادات Dart النسبية | ✅ 35 ملف `.dart` — 0 مفقود |
| اتزان الأقواس في Dart | ✅ 0 خلل |
| تطابق `namespace` في PHP مع مسار الملف | ✅ 40 صنفاً |
| حلّ كل مراجع `use App\…` | ✅ 0 غير محلول |
| اتزان الأقواس في PHP | ✅ 0 خلل |
| صحة `composer.json` / ملفات JSON | ✅ |
| صحة `pubspec.yaml` / `analysis_options.yaml` | ✅ |
| صحة ملفات Android XML (Manifest، styles، drawable، colors) | ✅ |
| وجود أيقونات `mipmap-mdpi…xxxhdpi` | ✅ 5 كثافات، 48→192px |
| وجود أصول `pubspec.yaml` | ✅ `assets/icon/app_icon.png` |
| بقايا شيفرة قديمة (`bootstrap()`, `InlineError`, `openProduct`, `Hero(`) | ✅ 0 (ما عدا `_bootstrap` وهي دالة محلية سليمة) |

---

## ٣. أوامر الاختبار على جهازك (بالترتيب)

### ٣.١ الواجهة الخلفية

```bash
cd backend
composer install
cp .env.example .env
php artisan key:generate

# أنشئ قاعدة البيانات أولاً (docs/04-MYSQL-SETUP.md)
php artisan migrate:fresh --seed

php artisan optimize:clear
php artisan route:list --path=api
php artisan migrate:status
php artisan test
```

**المتوقع:** 22 اختباراً ناجحاً في `AuthenticationTest` (8) و`PasswordResetTest` (5) و`CatalogTest` (6) و`FavoriteAndCartTest` (3). الاختبارات تعمل على SQLite في الذاكرة فلا تحتاج MySQL، و`MAIL_MAILER=array` فلا تحتاج SMTP.

### ٣.٢ الواجهة الأمامية

```bash
cd mobile
flutter pub get
flutter analyze

# أيقونة التطبيق (تستبدل أيقونة Flutter الافتراضية)
dart run flutter_launcher_icons
dart run flutter_native_splash:create

flutter test
flutter build apk --debug
```

**المتوقع:** `flutter analyze` بلا أخطاء، و`flutter test` ينجح في `test/models_test.dart` (تحليل JSON للمنتج/التصنيف/المستخدم/السلة/الواجهة الرئيسية)، وإنتاج `build/app/outputs/flutter-apk/app-debug.apk`.

### ٣.٣ عنوان الـAPI حسب البيئة

| البيئة | العنوان |
|--------|---------|
| محاكي Android | `http://10.0.2.2:8000/api` (الافتراضي) |
| جهاز حقيقي على نفس الشبكة | `--dart-define=API_BASE_URL=http://192.168.1.10:8000/api` |
| خادم منشور | `--dart-define=API_BASE_URL=https://api.example.com/api` |

> **مهم:** `localhost` على الهاتف يشير إلى الهاتف نفسه، لا إلى حاسوبك. استخدم IP الحاسوب أو `10.0.2.2` في المحاكي.

---

## ٤. سيناريوهات الاختبار اليدوي الإلزامية

| # | السيناريو | المتوقع |
|---|-----------|---------|
| 1 | أول تشغيل | Splash ← Onboarding (٣ شاشات) |
| 2 | إكمال Onboarding أو Skip | Login، والعلم يُحفظ |
| 3 | إعادة تشغيل التطبيق | Splash ← Login مباشرة (لا Onboarding) |
| 4 | إنشاء حساب صحيح | دخول إلى Home مع توكن محفوظ |
| 5 | بريد مكرر | رسالة "هذا البريد مسجّل" تحت الحقل |
| 6 | كلمة مرور ضعيفة | رسالة الشروط تحت الحقل |
| 7 | تسجيل دخول صحيح | Home، والتوكن يبقى بعد إعادة التشغيل |
| 8 | كلمة مرور خاطئة | "البريد أو كلمة المرور غير صحيحة" |
| 9 | إظهار/إخفاء كلمة المرور | يعمل في Login/SignUp/Reset |
| 10 | نسيت كلمة المرور | إرسال OTP، انتقال إلى Verify Code |
| 11 | بريد غير مسجّل | رسالة واضحة دون إرسال |
| 12 | رمز خاطئ | "الرمز غير صحيح — تبقّى N محاولات" |
| 13 | رمز منتهي | "انتهت صلاحية الرمز" |
| 14 | Resend Code | يعمل بعد انتهاء عدّاد ٦٠ ثانية |
| 15 | رمز صحيح | انتقال إلى Reset Password مع `reset_token` |
| 16 | كلمتان غير متطابقتين | رسالة تطابق تحت الحقل |
| 17 | تعيين ناجح | رسالة نجاح ← Login |
| 18 | الدخول بالكلمة الجديدة | ينجح، والكلمة القديمة تفشل |
| 19 | Home | تصنيفات + مميزة + أحدث + الأكثر طلباً من الـAPI |
| 20 | التمرير في المنتجات | تحميل الصفحة الثانية (بعد إصلاح `meta`) |
| 21 | تفاصيل منتج | سعر، وصف، توفّر، منتجات مشابهة |
| 22 | مفضلة | إضافة/إزالة، تبقى بعد إعادة التشغيل |
| 23 | سلة | إضافة، تعديل كمية، حذف، مجموع فرعي |
| 24 | سلة فارغة | تظهر حالة فراغ دون خطأ 500 |
| 25 | تعديل الحساب | حفظ ثم عودة مع SnackBar |
| 26 | تسجيل الخروج | طلب للخادم ← حذف التوكن ← Login |
| 27 | الرجوع بعد الخروج | لا وصول لأي شاشة محمية |
| 28 | إيقاف Laravel | رسالة "تعذّر الاتصال بالخادم" + إعادة المحاولة |
| 29 | إبطال التوكن من الخادم | الجلسة تُنهى وتُعاد إلى Login |
| 30 | أيقونة التطبيق | أيقونة UniStore المخصّصة، لا أيقونة Flutter |

---

## ٥. ما لا يمكن اختباره هنا (وسببه)

| البند | السبب | ما تم بدلاً منه |
|-------|-------|-----------------|
| `flutter build apk` | أُعيد تهيئة بيئة البناء أثناء Gradle | بنية Android كاملة + `flutter analyze` نظيف، والبناء جاهز للتنفيذ على جهازك |
| تشغيل التطبيق على محاكي/جهاز | لا يوجد جهاز في بيئة البناء | 60 اختبار واجهة/وحدة على SDK حقيقي + اختبارات Laravel على MySQL |
| `mysql` / `migrate:fresh --seed` | — (نُفِّذ فعلياً) | 6 هجرات + 2 بذرة على MySQL 8.0 (6 تصنيفات، 10 منتجات، 9 مستخدمين) |
| تسليم OTP فعلي بالبريد | لا يوجد SMTP ولا بريد حقيقي | Notification مكتمل + قالب Blade مُختبَر (يظهر الرمز فعلياً) + دليل SMTP + `MAIL_MAILER=log` |