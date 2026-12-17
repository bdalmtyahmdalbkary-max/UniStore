# توثيق الـAPI — UniStore

الخادم: Laravel 11 · المصادقة: Laravel Sanctum (Bearer Token) · الصيغة: JSON فقط.

`ForceJsonResponse` يفرض `Accept: application/json` على كل مسار `/api/*`، فتُعاد أخطاء التحقق والمصادقة بصيغة JSON دائماً.

---

## ١. المظروف الموحّد

### نجاح

```json
{
  "success": true,
  "code": "home.loaded",
  "message": "Home feed loaded.",
  "data": { }
}
```

### نجاح مع ترقيم صفحات (في `meta` لا في `data`)

```json
{
  "success": true,
  "code": "list.ok",
  "message": "",
  "data": { "items": [] },
  "meta": { "current_page": 1, "per_page": 12, "last_page": 3, "total": 30 }
}
```

### فشل

```json
{
  "success": false,
  "code": "validation.failed",
  "message": "The submitted data is invalid.",
  "errors": { "email": ["This email is already registered."] }
}
```

> **قاعدة الواجهة:** `data` للبيانات، `meta` للترقيم. عميل Flutter يقرأ `items` من `data` وأرقام الصفحات من `meta`.

---

## ٢. المصادقة

| البند | القيمة |
|-------|--------|
| النوع | Bearer Token (Sanctum Personal Access Token) |
| الترويسة | `Authorization: Bearer <token>` |
| عند النجاح | `data.token` + `data.user` |
| عند 401 | تُمسح الجلسة محلياً وتُعاد الشاشة إلى Login |

---

## ٣. رموز الأخطاء

| HTTP | `code` | المعنى |
|------|--------|--------|
| 401 | `auth.unauthenticated` | لا يوجد توكن أو توكن باطل |
| 401 | `auth.invalid_credentials` | البريد أو كلمة المرور خطأ |
| 422 | `validation.failed` | فشل تحقق الحقول |
| 404 | `auth.email_not_found` | لا حساب بهذا البريد |
| 422 | `otp.invalid` / `otp.expired` / `otp.not_requested` | رمز خطأ / منتهي / غير مطلوب |
| 429 | `otp.cooldown` | إعادة إرسال مبكرة (`retry_after` بالثواني) |
| 429 | `otp.attempts_exceeded` | تجاوز عدد المحاولات |
| 429 | `auth.throttled` / `request.throttled` | تجاوز حد الطلبات |
| 422 | `reset.session_missing` / `reset.session_expired` / `reset.token_invalid` | جلسة إعادة التعيين غير صالحة |
| 422 | `cart.out_of_stock` / `cart.stock_exceeded` / `cart.quantity_exceeded` | قيود السلة |
| 404 | `cart.not_found` / `favorites.not_found` | العنصر غير موجود |
| 404 | `resource.not_found` | مورد غير موجود |
| 500 | `server.error` | خطأ غير متوقع (الرسالة مفصّلة فقط عند `APP_DEBUG=true`) |

---

## ٤. نقاط النهاية

### المصادقة — `/api/auth`

| Method | Path | Auth | الحد | الوصف |
|--------|------|------|------|-------|
| POST | `/auth/register` | — | 10/دقيقة | إنشاء حساب + إصدار توكن |
| POST | `/auth/login` | — | 10/دقيقة + 5 محاولات/دقيقة لكل بريد+IP | دخول |
| POST | `/auth/logout` | ✔ | — | إبطال التوكن الحالي |
| POST | `/auth/forgot-password` | — | 6/دقيقة | إنشاء OTP وإرساله بالبريد |
| POST | `/auth/resend-code` | — | 6/دقيقة | إعادة الإرسال (فترة انتظار) |
| POST | `/auth/verify-code` | — | 6/دقيقة | التحقق واستبدال الرمز بـ `reset_token` |
| POST | `/auth/reset-password` | — | 6/دقيقة | تعيين كلمة المرور الجديدة |

#### `POST /auth/register`

```json
{
  "name": "Noura AlHarbi",
  "email": "noura@unistore.app",
  "password": "Password123",
  "password_confirmation": "Password123",
  "device_name": "flutter-app"
}
```

قواعد: `name` 3..120 · `email` صالح وفريد · `password` 8+ مع حروف وأرقام + `confirmed`.

`201`:
```json
{ "success": true, "code": "auth.registered",
  "data": { "token": "1|abc...", "token_type": "Bearer", "user": { } } }
```

#### `POST /auth/forgot-password`

```json
{ "email": "student@unistore.app" }
```

`200`:
```json
{ "success": true, "code": "otp.sent",
  "data": { "email": "student@unistore.app", "expires_at": "2026-12-16T12:00:00+00:00", "expires_in_minutes": 10 } }
```

#### `POST /auth/verify-code`

```json
{ "email": "student@unistore.app", "code": "482913" }
```

`200`:
```json
{ "success": true, "code": "otp.verified",
  "data": { "reset_token": "64-char-token", "expires_in_minutes": 15 } }
```

فشل: `otp.invalid` (مع `errors.remaining_attempts`)، `otp.expired`، `otp.attempts_exceeded`، `otp.not_requested`.

#### `POST /auth/reset-password`

```json
{
  "email": "student@unistore.app",
  "reset_token": "64-char-token",
  "password": "NewPassword456",
  "password_confirmation": "NewPassword456"
}
```

عند النجاح: تُحدَّث كلمة المرور (bcrypt)، وتُحذف **كل** توكنات المستخدم، ولا يمكن استخدام `reset_token` مرة أخرى.

---

### الكتالوج (عام)

| Method | Path | Auth | الوصف |
|--------|------|------|-------|
| GET | `/home` | اختياري | تصنيفات + مميزة + أحدث + الأكثر طلباً |
| GET | `/categories` | — | التصنيفات النشطة مع عدد المنتجات |
| GET | `/products` | اختياري | بحث/تصفية/ترتيب/ترقيم |
| GET | `/products/{slugOrId}` | اختياري | تفاصيل + مشابهات |

`optional.sanctum`: إن وُجد توكن صالح تُعلَّم المفضلة (`is_favorite`) دون إجبار المصادقة.

#### معاملات `/products`

| المعامل | القيمة | الافتراضي |
|---------|--------|-----------|
| `q` | نص (عربي/إنجليزي، يبحث أيضاً في اسم التصنيف) | — |
| `category` | `slug` أو `id` | — |
| `sort` | `newest` \| `popular` \| `rating` \| `price_asc` \| `price_desc` | `newest` |
| `page` | رقم | 1 |
| `per_page` | 1..40 | 12 |
| `featured` | `1` | — |
| `min_price` / `max_price` | رقم | — |
| `in_stock` | `1` | — |

#### شكل المنتج

```json
{
  "id": 1, "slug": "graphing-calculator-cx",
  "name": "Graphing Calculator CX", "name_ar": "آلة حاسبة بيانية CX",
  "description": "...", "description_ar": "...",
  "price": 649.0, "old_price": 749.0, "currency": "SAR",
  "image_url": "http://host/products/product-graphing-calculator.png",
  "stock": 24, "in_stock": true,
  "rating": 4.8, "reviews_count": 214, "sold_count": 512,
  "is_featured": true, "discount_percent": 13, "is_favorite": false,
  "category": { "id": 2, "slug": "electronics", "name": "Electronics", "name_ar": "الأجهزة الإلكترونية", "icon": "laptop", "color": "#2F6FED" }
}
```

---

### الملف الشخصي (محمي)

| Method | Path | الوصف |
|--------|------|-------|
| GET | `/profile` | المستخدم + العدّادات |
| PATCH/PUT | `/profile` | تحديث الاسم/البريد/الهاتف/الرقم الجامعي/الجامعة/اللغة |

```json
{ "id": 1, "name": "Sara AlQahtani", "email": "student@unistore.app",
  "phone": "0555123456", "student_id": "ST2026001", "university": "King Saud University",
  "avatar_url": null, "locale": "ar",
  "stats": { "favorites": 3, "cart_items": 2 } }
```

`stats.cart_items` = مجموع الكميات لا عدد الأسطر.

---

### المفضلة (محمي)

| Method | Path | الوصف |
|--------|------|-------|
| GET | `/favorites` | `data.items` + `data.total` |
| POST | `/favorites` | `{ "product_id": 3 }` — Idempotent (201 أول مرة، 200 بعدها) |
| DELETE | `/favorites/{product}` | 404 إن لم تكن موجودة |

---

### السلة (محمي)

| Method | Path | الوصف |
|--------|------|-------|
| GET | `/cart` | الأسطر + الملخص |
| POST | `/cart` | `{ "product_id": 3, "quantity": 2 }` |
| PATCH | `/cart/{product}` | `{ "quantity": 4 }` (1..20 قابل للضبط عبر `CART_MAX_QUANTITY`) |
| DELETE | `/cart/{product}` | إزالة السطر |

```json
{
  "items": [
    { "id": 9, "quantity": 2, "line_total": 1298.0, "product": { } }
  ],
  "summary": { "items_count": 2, "subtotal": 1298.0, "currency": "SAR" }
}
```

السلة الفارغة تعيد `currency` = `SAR` دائماً حتى تستطيع الواجهة رسم صف المجموع.

---

## ٥. دورة حياة OTP

```
POST /auth/forgot-password   → رمز عشوائي ٦ أرقام + تجزئة bcrypt + صلاحية 10 دقائق
                             → إبطال كل الرموز المعلّقة لنفس المستخدم
                             → إرسال بالبريد عبر Notification
POST /auth/verify-code       → مقارنة via Hash::check + عدّاد محاولات (5)
                             → استبدال ذرّي بـ reset_token (SHA-256، 15 دقيقة)
POST /auth/reset-password    → التحقق من التجزئة والصلاحية
                             → Hash::make لكلمة المرور + حذف كل توكنات المستخدم
                             → reset_completed_at لمنع الإعادة
```

فترة إعادة الإرسال تُحسب من `created_at` **الأصلي**، ولا تُمدَّد بمحاولة مرفوضة.
