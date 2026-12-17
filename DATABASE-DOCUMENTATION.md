# توثيق قاعدة البيانات — UniStore (MySQL)

المحرّك: InnoDB · الترميز: `utf8mb4` · Collation: `utf8mb4_unicode_ci` (لدعم العربية).

---

## ١. مخطط العلاقات

```
users 1 ──── N favorites N ──── 1 products N ──── 1 categories
users 1 ──── N cart_items N ─── 1 products
users 1 ──── N password_reset_codes
users 1 ──── N personal_access_tokens   (Sanctum)
```

---

## ٢. الجداول

### `users`

| العمود | النوع | القيود | ملاحظة |
|--------|------|--------|--------|
| `id` | BIGINT UNSIGNED | PK, AUTO_INCREMENT | |
| `name` | VARCHAR(255) | NOT NULL | |
| `email` | VARCHAR(255) | NOT NULL, UNIQUE | يُستخدم كمعرّف الدخول |
| `email_verified_at` | TIMESTAMP | NULL | يُصفَّر عند تغيير البريد |
| `password` | VARCHAR(255) | NOT NULL | bcrypt عبر `hashed` cast |
| `phone` | VARCHAR(30) | NULL | |
| `student_id` | VARCHAR(40) | NULL | الرقم الجامعي |
| `university` | VARCHAR(120) | NULL | |
| `avatar_path` | VARCHAR(255) | NULL | يُحوَّل إلى `avatar_url` في الـAPI |
| `locale` | VARCHAR(5) | DEFAULT `'ar'` | `ar` \| `en` |
| `remember_token` | VARCHAR(100) | NULL | |
| `created_at` / `updated_at` | TIMESTAMP | NULL | |

**العلاقات:** `hasMany` → `favorites`, `cart_items`, `password_reset_codes`, `personal_access_tokens` · `belongsToMany` → `products` عبر `favorites`.

---

### `categories`

| العمود | النوع | القيود |
|--------|------|--------|
| `id` | BIGINT UNSIGNED | PK |
| `slug` | VARCHAR(80) | NOT NULL, **UNIQUE** |
| `name` | VARCHAR(120) | NOT NULL |
| `name_ar` | VARCHAR(120) | NOT NULL |
| `icon` | VARCHAR(60) | DEFAULT `'grid'` |
| `color` | VARCHAR(9) | DEFAULT `'#1F2A6B'` |
| `sort_order` | SMALLINT UNSIGNED | DEFAULT 0 |
| `is_active` | TINYINT(1) | DEFAULT 1 |
| `timestamps` | | |

**الفهارس:** `INDEX (is_active, sort_order)` — يخدم استعلام `scopeActive()->scopeOrdered()`.

---

### `products`

| العمود | النوع | القيود |
|--------|------|--------|
| `id` | BIGINT UNSIGNED | PK |
| `category_id` | BIGINT UNSIGNED | **FK → categories.id**, `restrictOnDelete` |
| `slug` | VARCHAR(140) | NOT NULL, **UNIQUE** |
| `name` / `name_ar` | VARCHAR(160) | NOT NULL |
| `description` / `description_ar` | TEXT | NOT NULL |
| `price` | DECIMAL(10,2) | NOT NULL |
| `old_price` | DECIMAL(10,2) | NULL |
| `currency` | VARCHAR(3) | DEFAULT `'SAR'` |
| `image_path` | VARCHAR(255) | NOT NULL |
| `stock` | INT UNSIGNED | DEFAULT 0 |
| `rating` | DECIMAL(3,2) | DEFAULT 0.00 |
| `reviews_count` | INT UNSIGNED | DEFAULT 0 |
| `sold_count` | INT UNSIGNED | DEFAULT 0 |
| `is_featured` | TINYINT(1) | DEFAULT 0 |
| `is_active` | TINYINT(1) | DEFAULT 1 |
| `timestamps` | | |

**الفهارس:**
- `INDEX (is_active, category_id)` — تصفية الكتالوج.
- `INDEX (is_featured, is_active)` — شريط «المميزة».
- `INDEX (sold_count)` — ترتيب «الأكثر طلباً».

**سمات محسوبة (ليست أعمدة):**
- `in_stock` = `stock > 0`
- `discount_percent` = `round((1 - price/old_price) * 100)` عند وجود `old_price`

**قيد الحذف:** حذف تصنيف يحتوي منتجات **ممنوع** (`restrict`). للحذف: انقل المنتجات أو احذفها أولاً.

---

### `favorites`

| العمود | النوع | القيود |
|--------|------|--------|
| `id` | BIGINT UNSIGNED | PK |
| `user_id` | BIGINT UNSIGNED | **FK → users.id**, `cascadeOnDelete` |
| `product_id` | BIGINT UNSIGNED | **FK → products.id**, `cascadeOnDelete` |
| `timestamps` | | |

**القيد الحاسم:** `UNIQUE (user_id, product_id)` — يجعل `POST /favorites` قابلاً للتكرار بأمان (`firstOrCreate`).

---

### `cart_items`

| العمود | النوع | القيود |
|--------|------|--------|
| `id` | BIGINT UNSIGNED | PK |
| `user_id` | BIGINT UNSIGNED | **FK → users.id**, `cascadeOnDelete` |
| `product_id` | BIGINT UNSIGNED | **FK → products.id**, `cascadeOnDelete` |
| `quantity` | SMALLINT UNSIGNED | DEFAULT 1 |
| `timestamps` | | |

**القيد:** `UNIQUE (user_id, product_id)` — سطر واحد لكل منتج، والزيادة تُراكم الكمية.

**حدود الكمية:** 1 ≤ `quantity` ≤ 20 (قابل للضبط عبر `CART_MAX_QUANTITY`)، ولا يتجاوز `products.stock`.

---

### `password_reset_codes`

| العمود | النوع | القيود | ملاحظة |
|--------|------|--------|--------|
| `id` | BIGINT UNSIGNED | PK | |
| `user_id` | BIGINT UNSIGNED | **FK → users.id**, `cascadeOnDelete` | |
| `email` | VARCHAR(255) | INDEX, NOT NULL | نسخة للبحث السريع |
| `code_hash` | VARCHAR(255) | NOT NULL | **bcrypt** للرمز (6 أرقام) |
| `attempts` | TINYINT UNSIGNED | DEFAULT 0 | الحد 5 |
| `expires_at` | TIMESTAMP | NOT NULL | +10 دقائق |
| `consumed_at` | TIMESTAMP | NULL | يُملأ عند الاستخدام/الإبطال |
| `reset_token_hash` | VARCHAR(64) | NULL, **UNIQUE** | SHA-256 لرمز إعادة التعيين |
| `reset_token_expires_at` | TIMESTAMP | NULL | +15 دقيقة |
| `reset_completed_at` | TIMESTAMP | NULL | يمنع الإعادة |
| `timestamps` | | | |

**الفهارس:** `INDEX (email, consumed_at)` — للعثور على الرمز المعلّق الأخير.

**لماذا bcrypt للرمز؟** مساحة 6 أرقام = مليون احتمال فقط، فأي تجزئة غير مملّحة قابلة للهجوم الشامل. bcrypt يُبطئ كل محاولة.

**دورة الحياة:**
```
insert (code_hash, expires_at)
  → verify صحيح: consumed_at + reset_token_hash + reset_token_expires_at
  → reset ناجح: reset_completed_at + reset_token_hash = NULL
  → إرسال رمز جديد: كل الرموز المعلّقة تُعلَّم consumed_at
```

---

### `personal_access_tokens` (Sanctum)

| العمود | ملاحظة |
|--------|--------|
| `id`, `tokenable_type`, `tokenable_id` | علاقة polymorphic بـ`users` |
| `name` | `auth.login` / `auth.register` (من `device_name`) |
| `token` | SHA-256 للتوكن (فريد) |
| `abilities`, `last_used_at`, `expires_at` | |

`SANCTUM_EXPIRATION` فارغ = بلا انتهاء، والإبطال صريح عند Logout أو تغيير كلمة المرور.

---

### جداول نظامية

`password_reset_tokens` (من Laravel الافتراضي، غير مستخدم — استبدلناه بـ`password_reset_codes`) و`sessions`.

---

## ٣. لماذا هجرات منفصلة؟

| الملف | الترتيب | السبب |
|-------|---------|-------|
| `0001_01_01_000000_create_users_table` | 1 | جدول المستخدمين أولاً (FK) |
| `2026_01_01_000100_create_categories_table` | 2 | التصنيفات قبل المنتجات |
| `2026_01_01_000200_create_products_table` | 3 | FK → categories |
| `2026_01_01_000300_create_favorites_and_cart_items_tables` | 4 | FK → users + products |
| `2026_01_01_000400_create_password_reset_codes_table` | 5 | FK → users |
| `2026_01_01_000500_create_personal_access_tokens_table` | 6 | Sanctum |

الترتيب إلزامي: أي FK إلى جدول غير موجود يُفشل الهجرة.

---

## ٤. البيانات الأولية

| Seeder | المحتوى |
|--------|---------|
| `CategorySeeder` | ٦ تصنيفات: stationery, electronics, bags, apparel, engineering, lab |
| `ProductSeeder` | ١٠ منتجات بأسعار ومخزون وتقييمات وصور في `public/products/` |
| `DatabaseSeeder` | الحساب التجريبي `student@unistore.app` + ٣ مفضلات + سطر سلة + ٨ طلاب |

كل `Seeder` يستخدم `updateOrCreate`، فإعادة التنفيذ لا تُكرّر السجلات.

---

## ٥. استعلامات مرجعية

```sql
-- منتجات مع تصنيفها
SELECT p.name_ar, p.price, c.name_ar AS category
FROM products p JOIN categories c ON c.id = p.category_id
WHERE p.is_active = 1 ORDER BY p.sold_count DESC LIMIT 10;

-- سلة مستخدم مع الإجمالي
SELECT p.name_ar, ci.quantity, (p.price * ci.quantity) AS line_total
FROM cart_items ci JOIN products p ON p.id = ci.product_id
WHERE ci.user_id = 1;

-- الرموز المعلّقة
SELECT email, attempts, expires_at FROM password_reset_codes
WHERE consumed_at IS NULL AND expires_at > NOW();

-- التوكنات النشطة لمستخدم
SELECT name, created_at, last_used_at FROM personal_access_tokens
WHERE tokenable_id = 1;
```