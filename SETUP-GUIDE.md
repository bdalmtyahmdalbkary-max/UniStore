# دليل الإعداد — UniStore

دليل تشغيل كامل من صفر: MySQL → Laravel → SMTP → Flutter → الأيقونة.

---

## ٠. المتطلبات

| الأداة | الإصدار |
|--------|---------|
| PHP | 8.2 أو أحدث (مع `pdo_mysql`, `mbstring`, `openssl`, `fileinfo`) |
| Composer | 2.x |
| MySQL | 8.0 أو MariaDB 10.4+ |
| Flutter | 3.27+ (Dart 3.6+) |
| Android SDK / JDK | 17 (لبناء APK) |

---

## ١. قاعدة البيانات (MySQL)

```sql
CREATE DATABASE unistore CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;
CREATE USER 'unistore'@'localhost' IDENTIFIED BY 'strong-password';
GRANT ALL PRIVILEGES ON unistore.* TO 'unistore'@'localhost';
FLUSH PRIVILEGES;
```

`utf8mb4` ضروري لأن أسماء المنتجات والتصنيفات عربية.

---

## ٢. الخادم (Laravel)

```bash
cd Backend
composer install
cp .env.example .env
php artisan key:generate
```

عدّل `.env`:

```dotenv
APP_URL=http://localhost:8000

DB_CONNECTION=mysql
DB_HOST=127.0.0.1
DB_PORT=3306
DB_DATABASE=unistore
DB_USERNAME=unistore
DB_PASSWORD=strong-password

SESSION_DRIVER=file
CACHE_STORE=file
QUEUE_CONNECTION=sync
```

الهجرات والبيانات الأولية:

```bash
php artisan migrate --seed
```

يُنشئ Seeder: ٦ تصنيفات، ١٠ منتجات بصور حقيقية، حساب تجريبي، و٨ طلاب إضافيين.

رابط الصور: يجب أن يكون مجلد `public` متاحاً:

```bash
php artisan storage:link   # اختياري إن استخدمت storage
```

الصور موجودة مسبقاً في `Backend/public/products/` وتُخدَم مباشرة عبر `asset()`.

تشغيل الخادم:

```bash
php artisan serve --host=0.0.0.0 --port=8000
```

اختبر:

```bash
curl http://localhost:8000/api/home
```

يجب أن تحصل على `{"success":true,"code":"home.loaded",...}`.

---

## ٣. البريد (SMTP) — لإرسال OTP

### الخيار أ: تسجيل الرمز في السجل (للتطوير)

```dotenv
MAIL_MAILER=log
```

ثم اقرأ الرمز من:

```bash
tail -f Backend/storage/logs/laravel.log
```

### الخيار ب: Gmail

1. فعّل التحقق بخطوتين على حسابك.
2. أنشئ **App Password** (‏١٦ حرفاً).
3. في `.env`:

```dotenv
MAIL_MAILER=smtp
MAIL_HOST=smtp.gmail.com
MAIL_PORT=587
MAIL_USERNAME=your-account@gmail.com
MAIL_PASSWORD=the-app-password
MAIL_ENCRYPTION=tls
MAIL_FROM_ADDRESS="no-reply@unistore.app"
MAIL_FROM_NAME="UniStore"
```

بعد أي تغيير في `.env`:

```bash
php artisan config:clear
```

### اختبار الإرسال

```bash
php artisan tinker
>>> Notification::route('mail','you@example.com')->notify(new App\Notifications\PasswordResetCodeNotification('482913', 10));
```

---

## ٤. تطبيق Flutter

```bash
cd Frontend
flutter pub get
```

### عنوان الـAPI

| الحالة | العنوان |
|--------|---------|
| محاكي أندرويد | `http://10.0.2.2:8000/api` (افتراضي) |
| جهاز حقيقي على نفس الشبكة | `http://<IP-جهازك>:8000/api` |
| خادم بعيد | `https://api.example.com/api` |

التجاوز وقت البناء (بدون تعديل الكود):

```bash
flutter run --dart-define=API_BASE_URL=http://192.168.1.10:8000/api
```

`AndroidManifest.xml` يسمح بـ `usesCleartextTraffic` لتشغيل HTTP محلياً على المحاكي.

### الأيقونة

```bash
dart run flutter_launcher_icons
```

المصدر `assets/icon/app_icon.png` (‏1024×1024) ويُولّد ٥ كثافات في `android/app/src/main/res/mipmap-*`.
لا تُشغّل هذا الأمر إلا بعد تعديل الصورة المصدر.

### Splash الأصلي

```bash
dart run flutter_native_splash:create
```

### التشغيل

```bash
flutter run
```

### البناء

```bash
flutter build apk --release --dart-define=API_BASE_URL=https://api.example.com/api
```

الملف الناتج: `build/app/outputs/flutter-apk/app-release.apk`.

> التوقيع في `app/build.gradle` يستخدم مفتاح debug حتى يعمل البناء الأكاديمي مباشرة. لأي نشر حقيقي استبدله بمفتاح خاص.

---

## ٥. التحقق من الترابط

| الفحص | الأمر | المتوقع |
|-------|-------|---------|
| الـAPI يعمل | `curl http://localhost:8000/api/home` | `success: true` |
| تسجيل الدخول | `curl -X POST http://localhost:8000/api/auth/login -H "Accept: application/json" -H "Content-Type: application/json" -d '{"email":"student@unistore.app","password":"Password123"}'` | `data.token` |
| الملف الشخصي | `curl http://localhost:8000/api/profile -H "Accept: application/json" -H "Authorization: Bearer <token>"` | بيانات المستخدم |
| التطبيق | `flutter run` | Splash ← Onboarding ← Login ← Home ببيانات حقيقية |

---

## ٦. الاختبارات

```bash
cd Backend && php artisan test
cd ../Frontend && flutter analyze && flutter test
```

`phpunit.xml` يستخدم SQLite في الذاكرة، فلن تمسّ قاعدة بياناتك.

---

## ٧. مشاكل شائعة

| المشكلة | السبب | الحل |
|---------|-------|------|
| `Cannot reach the server` | عنوان API خاطئ | محاكي → `10.0.2.2`، جهاز → IP الجهاز |
| `500` عند جلب المنتجات | `APP_KEY` فارغ | `php artisan key:generate` |
| صور المنتجات 404 | `APP_URL` خاطئ | اضبطه على عنوان الخادم الحقيقي |
| OTP لا يصل | SMTP غير مضبوط | استخدم `MAIL_MAILER=log` مؤقتاً |
| `419`/CORS في المتصفح | الأصل غير مسموح | أضف الأصل في `FRONTEND_URL` |
| كل الأخطاء HTML | ترويسة `Accept` مفقودة | الـAPI يفرض JSON تلقائياً على `/api/*` |