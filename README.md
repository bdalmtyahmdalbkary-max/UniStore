# UniStore – Smart University Store

مشروع تخرج لمقرر **تطبيقات الموبايل**: تطبيق Flutter متكامل لمتجر جامعي، يعتمد على **Laravel REST API** و قاعدة بيانات **MySQL**.

> **البيانات كلها تأتي من الـAPI.** لا توجد أي بيانات منتجات ثابتة داخل Flutter؛ كل تصنيف ومنتج ومفضلة وسلة يُقرأ ويُكتب عبر Laravel في MySQL.

---

## ١. المحتويات

| المجلد | الوصف |
|--------|-------|
| `mobile/` | مشروع Flutter كامل (Dart، `package:http`، `shared_preferences`، `flutter_launcher_icons`) |
| `backend/`  | مشروع Laravel 12 كامل (Sanctum، Form Requests، Notifications، Migrations، Seeders، اختبارات) |
| `database/` | مخطط MySQL جاهز للاستيراد (`schema.sql`, `seed.sql`) + الهجرات والبذور |
| `scripts/`  | سكربتات الإعداد والتشغيل والاختبار والتحقق |
| `docs/`     | التوثيق: API، Endpoints، إعداد MySQL و Laravel و Flutter و SMTP، الربط، الاختبار |

### توثيق المشروع

| الملف | المحتوى |
|-------|---------|
| [`docs/01-README.md`](docs/01-README.md) | دليل المشروع السريع (هذا الملف بنسخة كاملة) |
| [`docs/02-API-DOCUMENTATION.md`](docs/02-API-DOCUMENTATION.md) | تصميم الـAPI، صيغة الاستجابة، الأخطاء، الأمان |
| [`docs/03-ENDPOINTS.md`](docs/03-ENDPOINTS.md) | جدول كل Endpoint مع الطلب والاستجابة وأكواد HTTP |
| [`docs/04-MYSQL-SETUP.md`](docs/04-MYSQL-SETUP.md) | إنشاء قاعدة البيانات والجداول والعلاقات |
| [`docs/05-LARAVEL-SETUP.md`](docs/05-LARAVEL-SETUP.md) | تشغيل الـBackend خطوة بخطوة |
| [`docs/06-FLUTTER-SETUP.md`](docs/06-FLUTTER-SETUP.md) | تشغيل التطبيق، الأيقونة، ربط العنوان |
| [`docs/07-SMTP-SETUP.md`](docs/07-SMTP-SETUP.md) | إعداد البريد ووصول رمز OTP |
| [`docs/08-FLUTTER-LARAVEL-INTEGRATION.md`](docs/08-FLUTTER-LARAVEL-INTEGRATION.md) | كيف يتصل Flutter بـ Laravel فعلياً |
| [`docs/09-TESTING.md`](docs/09-TESTING.md) | الاختبارات وسيناريوهات التحقق اليدوية |
| [`docs/10-SCREENSHOTS.md`](docs/10-SCREENSHOTS.md) | دليل الشاشات والصور التوضيحية |
| [`docs/11-TEST-REPORT.md`](docs/11-TEST-REPORT.md) | تقرير الاختبار وقائمة الأخطاء التي أُصلحت ونتائج الفحص |
| [`docs/12-REQUIREMENTS-COMPLIANCE.md`](docs/12-REQUIREMENTS-COMPLIANCE.md) | مطابقة المشروع بنداً بنداً لمتطلبات المدرّس |

---

## ٢. التقنيات المستخدمة

**Frontend**
- Flutter 3 / Dart 3.4+
- `package:http` — كل نداءات الشبكة
- `shared_preferences` — التوكن، المستخدم، حالة Onboarding، اللغة، الوضع الليلي
- `flutter_launcher_icons` — أيقونة التطبيق
- `flutter_native_splash` + شاشة Splash مخصّصة متحركة داخل التطبيق

**Backend**
- Laravel 12 + PHP 8.2+ (تم الترقية من Laravel 11 لأن حزم 11 كانت محجوبة بتحذيرات أمنية)
- Laravel Sanctum (توكن Bearer)
- Laravel Validation (Form Requests)
- Laravel Notifications / Mail (رمز OTP عبر البريد)
- معالجة أخطاء موحّدة بصيغة JSON

**Database**
- MySQL 8 (أو MariaDB 10.4+)

---

## ٣. الصفحات والمزايا المنفّذة

| # | الشاشة | التفاصيل |
|---|--------|----------|
| 1 | **Splash** | شعار + اسم + حركة ظهور، ثم قرار التنقّل من `SharedPreferences` |
| 2 | **Onboarding** | ٣ شاشات (نبذة / خدمات / ترحيب) + `Get Started`، يُحفظ فلا يظهر ثانياً |
| 3 | **Sign Up** | Name, Email, Password, Confirm, إظهار/إخفاء، تحقق كامل، إنشاء في MySQL |
| 4 | **Login** | Email, Password, إظهار/إخفاء، Forgot Password، Create Account، حفظ التوكن |
| 5 | **Forgot Password** | إدخال البريد → إرساله إلى Laravel → إنشاء OTP وإرساله بالبريد |
| 6 | **Verify Code** | حقل ٦ أرقام، `Verify`، `Resend Code` مع عدّاد، معالجة انتهاء الصلاحية |
| 7 | **Reset Password** | كلمة جديدة + تأكيدها، ثم تسجيل الدخول بالكلمة الجديدة |
| 8 | **Home** | ترحيب، بحث، تصنيفات، مميزة، أحدث، الأكثر طلباً، بطاقات منتجات |
| 9 | **Products** | بحث فوري + فلترة تصنيف + ترتيب + تحميل تدريجي (Pagination) |
| 10 | **Product Details** | صورة، اسم، سعر، وصف، تصنيف، توفّر، مفضلة، إضافة للسلة، منتجات مشابهة |
| 11 | **Favorites** | عرض/إضافة/حذف، محفوظة في MySQL ومربوطة بالمستخدم |
| 12 | **Cart** | كميات، حذف، مجموع فرعي، مخزّنة على الخادم |
| 13 | **Profile** | الاسم، البريد، تعديل البيانات، الإعدادات (لغة/ليلي)، معلومات التطبيق، Logout |
| 14 | **Bottom Navigation** | Home / Favorites / Cart / Profile |
| 15 | **Logout** | طلب `POST /auth/logout` → حذف التوكن محلياً → العودة إلى Login |

**إضافات مطلوبة وظيفياً:** دعم عربي كامل مع تبديل فوري إلى الإنجليزية (RTL/LTR)، وضع ليلي، حالات تحميل (Skeleton) وحالات فراغ وأخطاء شبكة، وأيقونة تطبيق مخصّصة.

---

## ٤. التشغيل السريع

```bash
# 1) قاعدة البيانات
mysql -u root -p -e "CREATE DATABASE unistore CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;"

# 2) الـBackend
cd Backend
composer install
cp .env.example .env
php artisan key:generate
# عدّل DB_DATABASE / DB_USERNAME / DB_PASSWORD وبيانات SMTP في .env
php artisan migrate --seed
php artisan serve            # http://127.0.0.1:8000

# 3) التطبيق
cd ../Frontend
flutter pub get
dart run flutter_launcher_icons
dart run flutter_native_splash:create
flutter run --dart-define=API_BASE_URL=http://10.0.2.2:8000/api
```

> `10.0.2.2` هو عنوان جهازك من داخل محاكي Android. على جهاز حقيقي استخدم IP الكمبيوتر على الشبكة نفسها.

**حساب تجريبي بعد `--seed`:** `student@unistore.app` / `Password123`

---

## ٥. هيكل Flutter

```
lib/
  main.dart                  نقطة البداية (تحميل الجلسة قبل أول إطار)
  app.dart                   MaterialApp، اللغات، الثيم
  core/
    constants/               عنوان الـAPI والثوابت
    theme/                   الألوان والثيم (Material 3)
    services/                ApiClient (http) + SessionStorage (shared_preferences)
    state/                   AppState + AppScope (InheritedNotifier)
    utils/                   الترجمة (AR/EN) والمحقّقات
  models/                    User, Category, Product, Cart, HomeFeed (fromJson)
  repositories/              ApiRepository — كل الـEndpoints
  screens/
    splash/ onboarding/ auth/
    home/ products/ favorites/ cart/ profile/
  widgets/                   ProductCard, ProductGrid, BrandMark, حالات مشتركة
```

**قاعدة الفصل:** الشاشات لا تعرف عناوين URL ولا تُفسّر JSON — تتحدث مع `ApiRepository` فقط، وهو يستخدم `ApiClient` الذي يترجم كل فشل إلى `ApiException`.

---

## ٦. هيكل Laravel

```
app/
  Http/
    Controllers/Api/    Auth, PasswordReset, Product, Category, Favorite, Cart, Profile
    Middleware/         ForceJsonResponse, ResolveOptionalUser
    Requests/           قواعد التحقق (Auth/*, UpdateProfile, CartStore)
    Resources/          ProductResource, CategoryResource, UserResource, CartItemResource
  Models/               User, Category, Product, Favorite, CartItem, PasswordResetCode
  Notifications/        PasswordResetCodeNotification
  Services/             PasswordResetService (إنشاء/تحقق/استهلاك OTP)
  Exceptions/           ApiException
config/unistore.php     سياسة OTP والترقيم
database/               migrations, seeders, factories
routes/api.php          كل الـEndpoints
tests/Feature/          اختبارات المصادقة وOTP والكتالوج والمفضلة والسلة
```

---

## ٧. الجداول والعلاقات

| الجدول | العلاقة |
|--------|---------|
| `users` | `hasMany` favorites, cart_items, password_reset_codes |
| `categories` | `hasMany` products |
| `products` | `belongsTo` category، `hasMany` favorites |
| `favorites` | `belongsTo` user و product — `unique(user_id, product_id)` |
| `cart_items` | `belongsTo` user و product — `unique(user_id, product_id)` |
| `password_reset_codes` | `belongsTo` user — الرمز مُخزّن مُهشّراً مع انتهاء وصلاحية استخدام واحدة |
| `personal_access_tokens` | جداول Sanctum للتوكن |

التفاصيل الكاملة في [`docs/04-MYSQL-SETUP.md`](docs/04-MYSQL-SETUP.md).

---

## ٨. الأمان

- كلمات المرور تُخزّن بـ bcrypt (`Password::min(8)->letters()->numbers()`).
- المصادقة عبر Sanctum Bearer Token، والـLogout يحذف التوكن الحالي فعلياً.
- **OTP:** ٦ أرقام عشوائية آمنة، تُخزّن كـ `sha256` (لا نص صريح)، تنتهي بعد ١٠ دقائق، ٥ محاولات كحد أقصى، **لا يمكن إعادة استخدامها**، وأي طلب جديد يُبطل الرمز السابق.
- بعد التحقق يُصدر `reset_token` لمرة واحدة (١٥ دقيقة) مطلوب لإتمام التعيين، وبعد نجاح التعيين تُحذف كل توكنات المستخدم.
- Rate limiting على تسجيل الدخول والتسجيل واستعادة كلمة المرور.
- التحقق من المدخلات في كل طلب عبر Form Requests، ورسائل JSON موحّدة.

---

## ٩. القيود المعروفة

- **تم تشغيل الاختبارات فعلياً:** `php artisan test` نجح بـ **22 اختباراً / 109 تأكيداً** على SQLite وعلى **MySQL 8.0** أيضاً، و`flutter analyze` بلا أي ملاحظة، و`flutter test` نجح بـ **60 اختباراً**. التفاصيل في [`FINAL-VALIDATION-REPORT.md`](FINAL-VALIDATION-REPORT.md).
- **لم يُنفَّذ:** بناء `flutter build apk` (توقّف Gradle عند إعادة تهيئة بيئة البناء، لذلك لا يوجد ملف APK في التسليم)، وتشغيل التطبيق على محاكي/جهاز حقيقي، وتسليم رمز OTP عبر SMTP فعلي (مسار الإرسال مُختبر بـ `Mail::fake()`؛ إعداد SMTP موثّق في `docs/07-SMTP-SETUP.md`).
- خط `Cairo` مُستدعى في الثيم مع رجوع تلقائي لخط النظام إن لم يكن مثبتاً؛ يمكن إضافة ملف الخط إلى `pubspec.yaml` عند الرغبة بمطابقة بصرية كاملة.
- الدفع الإلكتروني خارج نطاق متطلبات المقرر؛ زر الإتمام يوضّح ذلك ولا ينفّذ عملية وهمية.