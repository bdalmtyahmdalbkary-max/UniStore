# إعداد MySQL

## ١. إنشاء قاعدة البيانات

```sql
CREATE DATABASE unistore
  CHARACTER SET utf8mb4
  COLLATE utf8mb4_unicode_ci;
```

```bash
# سطر أوامر
mysql -u root -p -e "CREATE DATABASE unistore CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;"

# مستخدم مخصص (اختياري لكن مُستحسن)
mysql -u root -p -e "
CREATE USER 'unistore'@'localhost' IDENTIFIED BY 'StrongPass!123';
GRANT ALL PRIVILEGES ON unistore.* TO 'unistore'@'localhost';
FLUSH PRIVILEGES;"
```

> `utf8mb4` ضروري لدعم العربية ورموز الإيموجي في أسماء المنتجات.

## ٢. ربط Laravel

في `Backend/.env`:

```env
DB_CONNECTION=mysql
DB_HOST=127.0.0.1
DB_PORT=3306
DB_DATABASE=unistore
DB_USERNAME=unistore
DB_PASSWORD=StrongPass!123
```

تحقّق من الاتصال:

```bash
php artisan db:show
```

## ٣. الجداول (Migrations)

```bash
php artisan migrate
# أو مع البيانات التجريبية
php artisan migrate --seed
# إعادة البناء من الصفر
php artisan migrate:fresh --seed
```

### ترتيب الترحيلات

| الملف | الجدول |
|-------|--------|
| `0001_01_01_000000_create_users_table.php` | `users`, `password_reset_tokens`, `sessions` |
| `2026_01_01_000100_create_categories_table.php` | `categories` |
| `2026_01_01_000200_create_products_table.php` | `products` |
| `2026_01_01_000300_create_favorites_and_cart_items_tables.php` | `favorites`, `cart_items` |
| `2026_01_01_000400_create_password_reset_codes_table.php` | `password_reset_codes` |
| `2026_01_01_000500_create_personal_access_tokens_table.php` | `personal_access_tokens` |

## ٤. مخطط الجداول

### `users`

| العمود | النوع | ملاحظات |
|--------|-------|----------|
| `id` | BIGINT UNSIGNED PK | AUTO_INCREMENT |
| `name` | VARCHAR(255) | |
| `email` | VARCHAR(255) UNIQUE | |
| `email_verified_at` | TIMESTAMP NULL | يُصفّر عند تغيير البريد |
| `password` | VARCHAR(255) | bcrypt |
| `phone` | VARCHAR(30) NULL | |
| `student_id` | VARCHAR(40) NULL | |
| `university` | VARCHAR(120) NULL | |
| `avatar_path` | VARCHAR(255) NULL | |
| `locale` | VARCHAR(5) | `ar` افتراضي |
| `created_at`, `updated_at` | TIMESTAMP | |

### `categories`

| العمود | النوع | ملاحظات |
|--------|-------|----------|
| `id` | PK | |
| `slug` | VARCHAR(80) UNIQUE | يُستخدم في فلترة الـAPI |
| `name`, `name_ar` | VARCHAR(120) | إنجليزي/عربي |
| `icon` | VARCHAR(60) | مفتاح أيقونة (`laptop`, `notebook`…) |
| `color` | VARCHAR(9) | `#RRGGBB` |
| `sort_order` | SMALLINT | فهرس مع `is_active` |
| `is_active` | BOOLEAN | |

### `products`

| العمود | النوع | ملاحظات |
|--------|-------|----------|
| `id` | PK | |
| `category_id` | FK → `categories.id` | `ON DELETE RESTRICT` |
| `slug` | VARCHAR(140) UNIQUE | |
| `name`, `name_ar` | VARCHAR(160) | |
| `description`, `description_ar` | TEXT | |
| `price` | DECIMAL(10,2) | |
| `old_price` | DECIMAL(10,2) NULL | لحساب نسبة الخصم |
| `currency` | VARCHAR(3) | `SAR` |
| `image_path` | VARCHAR(255) | `products/product-….png` |
| `stock` | INT UNSIGNED | `0` = غير متوفر |
| `rating` | DECIMAL(3,2) | |
| `reviews_count`, `sold_count` | INT UNSIGNED | `sold_count` مفهرس |
| `is_featured`, `is_active` | BOOLEAN | فهرس `(is_featured, is_active)` |

### `favorites`

| العمود | النوع |
|--------|-------|
| `id` | PK |
| `user_id` | FK → `users.id` `ON DELETE CASCADE` |
| `product_id` | FK → `products.id` `ON DELETE CASCADE` |
| UNIQUE | `(user_id, product_id)` |

القيد الفريد يجعل `POST /favorites` متكرراً بأمان (Idempotent).

### `cart_items`

| العمود | النوع |
|--------|-------|
| `id` | PK |
| `user_id` | FK → `users.id` CASCADE |
| `product_id` | FK → `products.id` CASCADE |
| `quantity` | SMALLINT (1–20) |
| UNIQUE | `(user_id, product_id)` |

### `password_reset_codes`

| العمود | النوع | ملاحظات |
|--------|-------|----------|
| `id` | PK | |
| `user_id` | FK → `users.id` CASCADE | |
| `email` | VARCHAR(255) | فهرس مع `consumed_at` |
| `code_hash` | VARCHAR(255) | `sha256` للرمز |
| `attempts` | TINYINT | حد أقصى ٥ |
| `expires_at` | TIMESTAMP | ١٠ دقائق |
| `consumed_at` | TIMESTAMP NULL | يُملأ بعد التحقق |
| `reset_token_hash` | VARCHAR(64) UNIQUE NULL | `sha256` لتوكن التعيين |
| `reset_token_expires_at` | TIMESTAMP NULL | ١٥ دقيقة |
| `reset_completed_at` | TIMESTAMP NULL | يمنع إعادة الاستخدام |

## ٥. العلاقات

```
users 1 ──── n favorites n ──── 1 products n ──── 1 categories
users 1 ──── n cart_items n ──── 1 products
users 1 ──── n password_reset_codes
users 1 ──── n personal_access_tokens
```

## ٦. البذر (Seeders)

```bash
php artisan db:seed
php artisan db:seed --class=ProductSeeder   # منتجات فقط
```

| Seeder | المحتوى |
|--------|---------|
| `CategorySeeder` | ٦ تصنيفات (قرطاسية، إلكترونيات، حقائب، ملابس، هندسة، مختبرات) |
| `ProductSeeder` | ١٠ منتجات بصور حقيقية، بعضها مميّز وبعضها مخزونه صفر |
| `DatabaseSeeder` | الحساب التجريبي + مفضلة وسلة مبدئية + ٨ مستخدمين |

## ٧. استعلامات تحقق سريعة

```sql
SELECT COUNT(*) FROM categories;            -- 6
SELECT COUNT(*) FROM products;              -- 10
SELECT name, price, stock FROM products ORDER BY sold_count DESC LIMIT 5;
SELECT u.email, COUNT(f.id) AS favorites
FROM users u LEFT JOIN favorites f ON f.user_id = u.id
GROUP BY u.id ORDER BY favorites DESC;
```

## ٨. النسخ الاحتياطي

```bash
mysqldump -u unistore -p unistore > unistore-$(date +%F).sql
mysql -u unistore -p unistore < unistore-2026-12-11.sql
```

## ٩. مشاكل شائعة

| المشكلة | الحل |
|---------|------|
| `SQLSTATE[HY000] [1049] Unknown database` | نفّذ `CREATE DATABASE unistore` |
| `Access denied for user` | تحقق من `DB_USERNAME`/`DB_PASSWORD` والصلاحيات |
| العربية تظهر `????` | تأكد أن القاعدة `utf8mb4` وأن `charset` في `config/database.php` كذلك |
| `Cannot add foreign key constraint` | شغّل الترحيلات بالترتيب (`php artisan migrate:fresh`) |
| `1045 Access denied` مع XAMPP | غالباً كلمة مرور `root` فارغة؛ اترك `DB_PASSWORD=` |