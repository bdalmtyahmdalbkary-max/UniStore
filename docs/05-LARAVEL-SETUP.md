# إعداد Laravel (Backend)

## ١. المتطلبات

```bash
php -v          # 8.2 أو أحدث
php -m          # يجب أن تظهر: pdo_mysql, mbstring, openssl, fileinfo, curl, tokenizer, xml
composer -V
```

على Ubuntu:

```bash
sudo apt install php8.2-cli php8.2-mysql php8.2-mbstring php8.2-xml \
                 php8.2-curl php8.2-zip unzip composer
```

على Windows: استخدم XAMPP/Laragon ثم أضف مسار `php.exe` و`composer` إلى `PATH`.

## ٢. التثبيت

```bash
cd Backend
composer install
```

> المشروع يتضمن `composer.json` كاملاً. إن بدأت من الصفر: `composer create-project laravel/laravel Backend` ثم انسخ ملفات `app/`, `routes/`, `database/`, `config/`, `tests/` من هذا التسليم.

## ٣. الإعداد

```bash
cp .env.example .env
php artisan key:generate
```

ثم عدّل `.env`:

```env
APP_URL=http://127.0.0.1:8000
FRONTEND_URL=http://localhost:3000      # نطاقات CORS المسموحة (افصل بفاصلة)

DB_CONNECTION=mysql
DB_HOST=127.0.0.1
DB_PORT=3306
DB_DATABASE=unistore
DB_USERNAME=unistore
DB_PASSWORD=StrongPass!123

MAIL_MAILER=smtp                        # أو "log" للتطوير
MAIL_HOST=smtp.gmail.com
MAIL_PORT=587
MAIL_USERNAME=your-account@gmail.com
MAIL_PASSWORD=your-app-password
MAIL_ENCRYPTION=tls
MAIL_FROM_ADDRESS="no-reply@unistore.app"

OTP_LENGTH=6
OTP_EXPIRES_MINUTES=10
OTP_MAX_ATTEMPTS=5
OTP_RESET_TOKEN_MINUTES=15
OTP_RESEND_COOLDOWN=60
```

## ٤. الترحيل والبيانات

```bash
php artisan migrate --seed
```

المخرج المتوقع:

```
INFO  Running migrations.
INFO  Seeded 6 categories, 10 products and 9 users.
```

## ٥. التشغيل

```bash
php artisan serve
# Server running on [http://127.0.0.1:8000]
```

تحقق:

```bash
curl http://127.0.0.1:8000/api/categories -H "Accept: application/json"
curl http://127.0.0.1:8000/api/home -H "Accept: application/json"
```

### الوصول من محاكي Android

```bash
php artisan serve --host=0.0.0.0 --port=8000
```

ثم في التطبيق: `--dart-define=API_BASE_URL=http://10.0.2.2:8000/api`

### الوصول من جهاز حقيقي على نفس الشبكة

```bash
# اعرف IP الكمبيوتر
ipconfig        # Windows
ip addr         # Linux/macOS
```

استخدم `--dart-define=API_BASE_URL=http://192.168.1.10:8000/api` مع فتح المنفذ 8000 في الجدار الناري.

## ٦. صور المنتجات

الملفات في `public/products/` ويقرأها الـAPI عبر `asset()`. لا حاجة إلى `php artisan storage:link`.

```bash
ls public/products
# logo.png  product-desk-lamp.png  product-geometry-set.png ...
```

## ٧. إعدادات مهمة

### Sanctum

`config/sanctum.php` يستخدم `guard => ['web']` وتوكنات Bearer. لا حاجة إلى CSRF لتطبيق موبايل يعتمد التوكن.

### البريد في التطوير

```env
MAIL_MAILER=log
```

سيُكتب محتوى الرسالة (بما فيه رمز OTP) في `storage/logs/laravel.log`:

```bash
tail -f storage/logs/laravel.log | grep -i "verification code"
```

### سياسة OTP

كل القيم في `config/unistore.php` ويمكن تعديلها من `.env` دون لمس الكود.

## ٨. الاختبارات

```bash
php artisan test
# أو
./vendor/bin/phpunit --testsuite Feature
```

الغطاء:

| الملف | ما يتحقق منه |
|-------|---------------|
| `AuthenticationTest` | تسجيل، بريد مكرر، كلمة ضعيفة، دخول صحيح/خاطئ، خروج يلغي التوكن، حماية المسارات، تعديل الحساب |
| `PasswordResetTest` | إرسال OTP، البريد المجهول، المسار الكامل (إرسال → تحقق → تعيين)، منع إعادة الاستخدام، انتهاء الصلاحية |
| `CatalogTest` | الرئيسية، بحث عربي، فلترة تصنيف، تفاصيل + خصم + مشابهة، علم المفضلة للمصادق، 404 JSON |
| `FavoriteAndCartTest` | إضافة/عرض/حذف المفضلة، Idempotent، كميات السلة، تجاوز المخزون، منتج غير متوفر |

> الاختبارات تستخدم SQLite في الذاكرة (`phpunit.xml`) لتشغيل سريع بلا MySQL، وتستخدم `MAIL_MAILER=array` والتقاط الرمز من الإشعار.

## ٩. أوامر مفيدة

```bash
php artisan migrate:fresh --seed     # إعادة بناء كاملة
php artisan route:list --path=api    # كل الـEndpoints
php artisan tinker                   # REPL لفحص البيانات
php artisan config:clear && php artisan cache:clear
php artisan about                    # ملخص البيئة
```

## ١٠. مشاكل شائعة

| المشكلة | الحل |
|---------|------|
| `Could not open input file: artisan` | أنت خارج مجلد `Backend` |
| `Class "Laravel\Sanctum\..." not found` | `composer install` ثم `composer dump-autoload` |
| `No application encryption key` | `php artisan key:generate` |
| 500 عند كل نداء مع `APP_DEBUG=false` | راجع `storage/logs/laravel.log` |
| `Target class [App\Http\Middleware\...] does not exist` | `composer dump-autoload` |
| CORS blocked من المتصفح | أضف النطاق في `FRONTEND_URL` ثم `php artisan config:clear` |
| البريد لا يصل | راجع [07-SMTP-SETUP.md](07-SMTP-SETUP.md) و`MAIL_MAILER=log` للاختبار |