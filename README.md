# UniStore – Smart University Store

مشروع مقرر **تطبيقات الموبايل**: تطبيق جامعي متكامل مبني بـ **Flutter** على **Laravel REST API** و **MySQL**.

> **كل البيانات من الـAPI.** لا توجد بيانات منتجات ثابتة داخل Flutter؛ كل تصنيف ومنتج ومفضلة وسلة يُقرأ ويُكتب عبر Laravel في MySQL.

---

## ١. المحتويات

| المجلد | الوصف |
|--------|-------|
| `Frontend/` | مشروع Flutter كامل (`package:http`، `shared_preferences`، `flutter_launcher_icons`، `flutter_native_splash`) |
| `Backend/` | Laravel 11 (Sanctum، Form Requests، Notifications، Migrations، Seeders، اختبارات) |
| `docs/` | توثيق تفصيلي تاريخي (API، Endpoints، إعداد MySQL/Laravel/Flutter/SMTP، الربط، الشاشات) |

### ملفات التوثيق في الجذر

| الملف | المحتوى |
|-------|---------|
| `README.md` | هذا الملف — نظرة عامة وتشغيل سريع |
| `SETUP-GUIDE.md` | إعداد Laravel و MySQL و Flutter و SMTP خطوة بخطوة |
| `API-DOCUMENTATION.md` | تصميم الـAPI، المظروف، الأخطاء، المصادقة، كل Endpoint |
| `DATABASE-DOCUMENTATION.md` | الجداول، العلاقات، الفهارس، القيود |
| `REQUIREMENTS-COMPLIANCE.md` | جدول مطابقة كل بند من متطلبات المادة |
| `TESTING.md` | الاختبارات المكتوبة + ما لم يُنفَّذ ولماذا |
| `FINAL-VALIDATION-REPORT.md` | تقرير المراجعة النهائية والعيوب التي أُصلحت |

---

## ٢. التقنيات

**Frontend**
- Flutter 3 / Dart 3.6+
- `package:http` — كل نداءات الشبكة
- `shared_preferences` — التوكن، المستخدم، Onboarding، اللغة، الوضع الليلي
- `flutter_launcher_icons` — أيقونة التطبيق (مولّدة في ٥ كثافات)
- `flutter_native_splash` + شاشة Splash متحركة داخل التطبيق

**Backend**
- Laravel 11 + PHP 8.2
- Laravel Sanctum (Bearer Token)
- Laravel Validation (Form Requests)
- Laravel Notifications / Mail (OTP)
- مظروف JSON موحّد لكل الاستجابات

**Database**
- MySQL 8 (أو MariaDB 10.4+)

---

## ٣. الشاشات

| # | الشاشة | الملف |
|---|--------|-------|
| 1 | Splash | `lib/screens/splash/splash_screen.dart` |
| 2 | Onboarding (٣ صفحات) | `lib/screens/onboarding/onboarding_screen.dart` |
| 3 | Login | `lib/screens/auth/login_screen.dart` |
| 4 | Sign Up | `lib/screens/auth/sign_up_screen.dart` |
| 5 | Forgot Password | `lib/screens/auth/forgot_password_screen.dart` |
| 6 | Verify Code | `lib/screens/auth/verify_code_screen.dart` |
| 7 | Reset Password | `lib/screens/auth/reset_password_screen.dart` |
| 8 | Home | `lib/screens/home/home_screen.dart` |
| 9 | المنتجات/البحث | `lib/screens/products/products_screen.dart` |
| 10 | تفاصيل المنتج | `lib/screens/products/product_details_screen.dart` |
| 11 | المفضلة | `lib/screens/favorites/favorites_screen.dart` |
| 12 | السلة | `lib/screens/cart/cart_screen.dart` |
| 13 | الملف الشخصي | `lib/screens/profile/profile_screen.dart` |
| 14 | تعديل الحساب | `lib/screens/profile/edit_profile_screen.dart` |

Bottom Navigation يحوي **٤ صفحات**: Home / Favorites / Cart / Profile (المتطلب ٣ على الأقل).

---

## ٤. بنية Flutter

```
lib/
├── core/
│   ├── constants/app_constants.dart      # baseUrl، المهلة، حدود السلة
│   ├── services/api_client.dart           # HTTP + المظروف + ApiException
│   ├── services/session_storage.dart      # SharedPreferences
│   ├── state/app_state.dart               # جلسة + لغة + وضع ليلي (InheritedNotifier)
│   ├── theme/                             # ألوان وثيم Material 3
│   └── utils/                             # الترجمة + المدققات
├── models/                                # Product, Category, Cart, User, HomeFeed
├── repositories/api_repository.dart       # نقطة واحدة لكل Endpoint
├── screens/                               # الشاشات
└── widgets/                               # عناصر مشتركة
```

**قاعدة معمارية:** لا شاشة تبني URL ولا تُحلّل JSON. كل شيء يمر عبر `ApiRepository` → `ApiClient`.

---

## ٥. تشغيل سريع

```bash
# 1) الخادم
cd Backend
composer install
cp .env.example .env
php artisan key:generate
# اضبط بيانات MySQL في .env
php artisan migrate --seed
php artisan serve --host=0.0.0.0 --port=8000

# 2) التطبيق
cd ../Frontend
flutter pub get
dart run flutter_launcher_icons
dart run flutter_native_splash:create
flutter run --dart-define=API_BASE_URL=http://10.0.2.2:8000/api
```

`10.0.2.2` هو عنوان جهازك من داخل محاكي أندرويد. على جهاز حقيقي استخدم IP جهازك:

```bash
flutter run --dart-define=API_BASE_URL=http://192.168.1.10:8000/api
```

الحساب التجريبي الذي ينشئه `DatabaseSeeder`:

| البريد | كلمة المرور |
|--------|-------------|
| `student@unistore.app` | `Password123` |

---

## ٦. الاختبارات

```bash
cd Frontend && flutter analyze && flutter test
cd ../Backend && php artisan test
```

لم تُشغَّل هذه الأوامر في بيئة التطوير الحالية لغياب SDK/PHP/MySQL. التفاصيل الكاملة وما لم يُنفَّذ في `TESTING.md`.

---

## ٧. ملاحظات أمنية

- كلمات المرور: bcrypt عبر `hashed` cast.
- رموز OTP: تُخزَّن كـ **bcrypt hash** وليست نصاً صريحاً.
- رمز إعادة التعيين: `Str::random(64)`، يُخزَّن SHA-256، ويُستهلك بتحديث شرطي ذرّي.
- كل مسار خاص محمي بـ `auth:sanctum`.
- Rate limiting على الدخول (٥/دقيقة) وOTP (٦/دقيقة).
- تغيير كلمة المرور يُبطل كل توكنات الأجهزة.
