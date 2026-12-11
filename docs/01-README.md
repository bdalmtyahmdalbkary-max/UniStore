# UniStore – دليل المشروع

> نسخة كاملة من الدليل موجودة في [`../README.md`](../README.md). هذا الملف يوجز التشغيل ويحيل إلى بقية الأدلة.

## نظرة سريعة

**UniStore – Smart University Store** تطبيق Flutter + Laravel REST API + MySQL لمتجر جامعي، مبني كمتطلب نهائي لمقرر تطبيقات الموبايل.

```
UniStore/
├── Backend/    Laravel 11 API
├── Frontend/   Flutter app
└── docs/       التوثيق الكامل
```

## ١. المتطلبات

| الأداة | الإصدار |
|--------|----------|
| PHP | 8.2+ مع `pdo_mysql`, `mbstring`, `openssl` |
| Composer | 2.x |
| MySQL | 8.0+ (أو MariaDB 10.4+) |
| Flutter SDK | 3.19+ (Dart 3.4+) |
| Android Studio / Xcode | لمحاكي أو جهاز |

## ٢. خطوات التشغيل

```bash
# قاعدة البيانات
mysql -u root -p -e "CREATE DATABASE unistore CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;"

# الـBackend
cd Backend
composer install
cp .env.example .env
php artisan key:generate
php artisan migrate --seed
php artisan test            # اختبارات المصادقة/OTP/الكتالوج
php artisan serve

# التطبيق
cd ../Frontend
flutter pub get
dart run flutter_launcher_icons
dart run flutter_native_splash:create
flutter run --dart-define=API_BASE_URL=http://10.0.2.2:8000/api
```

## ٣. بيانات تجريبية

بعد `php artisan migrate --seed`:

| العنصر | القيمة |
|--------|--------|
| الحساب | `student@unistore.app` |
| كلمة المرور | `Password123` |
| التصنيفات | ٦ تصنيفات جامعية |
| المنتجات | ١٠ منتجات (منها منتج غير متوفر لاختبار الحالة) |

## ٤. أدلة تفصيلية

1. [توثيق الـAPI](02-API-DOCUMENTATION.md)
2. [الـEndpoints](03-ENDPOINTS.md)
3. [إعداد MySQL](04-MYSQL-SETUP.md)
4. [إعداد Laravel](05-LARAVEL-SETUP.md)
5. [تشغيل Flutter والأيقونة](06-FLUTTER-SETUP.md)
6. [إعداد SMTP والبريد](07-SMTP-SETUP.md)
7. [ربط Flutter بـ Laravel](08-FLUTTER-LARAVEL-INTEGRATION.md)
8. [الاختبار](09-TESTING.md)
9. [دليل الشاشات](10-SCREENSHOTS.md)

## ٥. مسار المستخدم

```
Splash
  ├── (لم يكمل Onboarding)  → Onboarding → Login
  ├── (أكمل ولم يسجّل)      → Login
  └── (مسجّل دخول)          → MainShell (Home / Favorites / Cart / Profile)
```

## ٦. ملاحظة عن بيئة التحقق

لم تُشغَّل أدوات Flutter/PHP/MySQL في بيئة إعداد هذا التسليم، لذلك لم يُنفَّذ تشغيل حقيقي هنا. الكود مكتمل، والاختبارات الآلية مكتوبة في `Backend/tests`, والتحقق المتاح (استيرادات Dart، نطاقات PHP، صحة JSON/YAML، اتزان الشيفرة) تم تنفيذه ونجح بلا أخطاء.