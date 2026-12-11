# توثيق الـEndpoints

كل المسارات مسبوقة بـ `/api`. العمود **Auth** يعني الحاجة إلى `Authorization: Bearer <token>`.

## المصادقة — Authentication

| # | Method | Endpoint | Auth | الوصف |
|---|--------|----------|------|-------|
| 1 | POST | `/auth/register` | ✗ | إنشاء حساب وإرجاع توكن |
| 2 | POST | `/auth/login` | ✗ | تسجيل الدخول وإرجاع توكن |
| 3 | POST | `/auth/logout` | ✓ | حذف التوكن الحالي |
| 4 | POST | `/auth/forgot-password` | ✗ | إرسال رمز OTP بالبريد |
| 5 | POST | `/auth/verify-code` | ✗ | التحقق من الرمز وإرجاع `reset_token` |
| 6 | POST | `/auth/resend-code` | ✗ | إعادة إرسال الرمز (بعد ٦٠ ثانية) |
| 7 | POST | `/auth/reset-password` | ✗ | تعيين كلمة مرور جديدة |

### 1. `POST /auth/register`

```json
{
  "name": "Sara AlQahtani",
  "email": "sara@unistore.app",
  "password": "Password123",
  "password_confirmation": "Password123",
  "phone": "0555123456",
  "student_id": "ST2026001",
  "university": "King Saud University",
  "locale": "ar",
  "device_name": "flutter-app"
}
```

`201 Created`

```json
{
  "success": true,
  "code": "auth.registered",
  "message": "Your account was created successfully.",
  "data": {
    "token": "12|aBcD...",
    "token_type": "Bearer",
    "user": {
      "id": 9, "name": "Sara AlQahtani", "email": "sara@unistore.app",
      "phone": "0555123456", "student_id": "ST2026001",
      "university": "King Saud University", "avatar_url": null, "locale": "ar",
      "created_at": "2026-12-11T20:00:00+00:00",
      "stats": { "favorites": 0, "cart_items": 0 }
    }
  }
}
```

أخطاء: `422` (بريد مكرر / كلمة مرور ضعيفة / عدم تطابق)، `429` (تجاوز المحاولات).

### 2. `POST /auth/login`

```json
{ "email": "student@unistore.app", "password": "Password123", "device_name": "flutter-app" }
```

`200` → نفس بنية `data` أعلاه مع `code: "auth.logged_in"`.
أخطاء: `401 auth.invalid_credentials`، `429 auth.throttled`، `422 validation.failed`.

### 3. `POST /auth/logout` (Auth)

بلا جسم. `200` → `{ "success": true, "code": "auth.logged_out", "data": null }`.

### 4–7. سلسلة استعادة كلمة المرور

**(4) `POST /auth/forgot-password`**

```json
{ "email": "student@unistore.app" }
```

`200`:

```json
{
  "success": true, "code": "otp.sent",
  "message": "A verification code was sent to your email.",
  "data": {
    "email": "student@unistore.app",
    "expires_at": "2026-12-11T20:10:00+00:00",
    "expires_in_minutes": 10
  }
}
```

أخطاء: `422` بريد غير موجود، `429 otp.cooldown` (إعادة الإرسال قبل ٦٠ ثانية).

**(5) `POST /auth/verify-code`**

```json
{ "email": "student@unistore.app", "code": "482913" }
```

`200`:

```json
{
  "success": true, "code": "otp.verified",
  "data": { "reset_token": "64-char-token", "expires_in_minutes": 15 }
}
```

أخطاء: `422 otp.invalid` (مع `errors.remaining_attempts`)، `422 otp.expired`، `422 otp.not_requested`، `429 otp.attempts_exceeded`.

**(6) `POST /auth/resend-code`** — نفس جسم (4). `200 otp.resent` أو `429 otp.cooldown`.

**(7) `POST /auth/reset-password`**

```json
{
  "email": "student@unistore.app",
  "reset_token": "64-char-token",
  "password": "NewPassword456",
  "password_confirmation": "NewPassword456"
}
```

`200 password.reset`. أخطاء: `422 reset.session_expired` / `reset.token_invalid`.

---

## الكتالوج — Catalogue

| # | Method | Endpoint | Auth | الوصف |
|---|--------|----------|------|-------|
| 8 | GET | `/home` | اختياري | تصنيفات + مميزة + أحدث + الأكثر طلباً |
| 9 | GET | `/categories` | ✗ | كل التصنيفات النشطة |
| 10 | GET | `/products` | اختياري | قائمة/بحث/فلترة/ترتيب/ترقيم |
| 11 | GET | `/products/{id-or-slug}` | اختياري | تفاصيل منتج + منتجات مشابهة |

### 8. `GET /home`

`200`:

```json
{
  "success": true, "code": "home.loaded",
  "data": {
    "categories": [ { "id": 1, "slug": "electronics", "name": "Electronics", "name_ar": "الأجهزة الإلكترونية", "icon": "laptop", "color": "#2F6FED", "products_count": 4 } ],
    "featured": [ /* Product */ ],
    "newest": [ /* Product */ ],
    "popular": [ /* Product */ ]
  }
}
```

### 9. `GET /categories`

`200 categories.index` → `data` مصفوفة تصنيفات.

### 10. `GET /products`

مُعاملات الاستعلام (كلها اختيارية):

| المعامل | النوع | القيم |
|---------|-------|-------|
| `q` | string | بحث في الاسم/الوصف/التصنيف (عربي وإنجليزي) |
| `category` | string | `slug` أو `id` |
| `sort` | enum | `newest` (افتراضي), `popular`, `rating`, `price_asc`, `price_desc` |
| `featured` | bool | `1` للمميزة فقط |
| `min_price` / `max_price` | number | نطاق السعر |
| `in_stock` | bool | المتوفر فقط |
| `page` | int | الصفحة |
| `per_page` | int | 1–40 (افتراضي 12) |

`200 products.list`:

```json
{
  "success": true, "code": "list.ok",
  "data": { "items": [ /* Product */ ] },
  "meta": { "current_page": 1, "per_page": 12, "last_page": 1, "total": 10 }
}
```

### 11. `GET /products/{id-or-slug}`

`200 products.show`:

```json
{
  "success": true, "code": "products.show",
  "data": { "product": { /* Product */ }, "related": [ /* Product */ ] }
}
```

**بنية `Product`:**

```json
{
  "id": 1, "slug": "graphing-calculator-cx",
  "name": "Graphing Calculator CX", "name_ar": "آلة حاسبة بيانية CX",
  "description": "…", "description_ar": "…",
  "price": 649, "old_price": 749, "currency": "SAR",
  "image_url": "http://127.0.0.1:8000/products/product-graphing-calculator.png",
  "stock": 24, "in_stock": true,
  "rating": 4.8, "reviews_count": 214, "sold_count": 512,
  "is_featured": true, "discount_percent": 13, "is_favorite": false,
  "category": { "id": 2, "slug": "electronics", "name": "Electronics", "name_ar": "الأجهزة الإلكترونية", "icon": "laptop", "color": "#2F6FED" }
}
```

أخطاء: `404 resource.not_found`.

---

## المفضلة — Favorites

| # | Method | Endpoint | Auth | الوصف |
|---|--------|----------|------|-------|
| 12 | GET | `/favorites` | ✓ | كل المفضلة |
| 13 | POST | `/favorites` | ✓ | إضافة (Idempotent) |
| 14 | DELETE | `/favorites/{product}` | ✓ | حذف |

```json
// POST /favorites
{ "product_id": 1 }
```

`201 favorites.created` → `{ "data": { "product_id": 1, "is_favorite": true, "created": true } }`
`200` عند التكرار (نفس المفضلة موجودة). `404 favorites.not_found` عند حذف غير موجود.

`GET /favorites` → `data.items` مصفوفة `Product` و`data.total`.

---

## السلة — Cart

| # | Method | Endpoint | Auth | الوصف |
|---|--------|----------|------|-------|
| 15 | GET | `/cart` | ✓ | محتوى السلة والمجموع |
| 16 | POST | `/cart` | ✓ | إضافة/زيادة كمية |
| 17 | PATCH | `/cart/{product}` | ✓ | تعديل الكمية |
| 18 | DELETE | `/cart/{product}` | ✓ | حذف عنصر |

```json
// POST /cart
{ "product_id": 1, "quantity": 2 }

// PATCH /cart/1
{ "quantity": 3 }
```

`200 cart.stored` / `cart.updated` / `cart.deleted`:

```json
{
  "success": true,
  "data": {
    "items": [
      {
        "id": 5, "quantity": 2, "line_total": 1298,
        "product": { /* Product */ }
      }
    ],
    "summary": { "items_count": 2, "subtotal": 1298, "currency": "SAR" }
  }
}
```

أخطاء: `422 cart.out_of_stock`، `422 cart.stock_exceeded`، `404 cart.not_found`، `422 validation.failed`.

---

## الحساب — Profile

| # | Method | Endpoint | Auth | الوصف |
|---|--------|----------|------|-------|
| 19 | GET | `/profile` | ✓ | بيانات المستخدم والإحصاءات |
| 20 | PATCH/PUT | `/profile` | ✓ | تعديل البيانات |

```json
// PATCH /profile
{
  "name": "Sara A. AlQahtani",
  "email": "sara@unistore.app",
  "phone": "0555987654",
  "student_id": "ST2026001",
  "university": "King Saud University",
  "locale": "ar"
}
```

`200 profile.updated` → `data` كائن `User` كما في (1). تغيير البريد يُصفّر `email_verified_at`، والبريد المكرر يعطي `422`.

---

## الصحة — Health

| Method | Endpoint | الوصف |
|--------|----------|-------|
| GET | `/up` | فحص جاهزية Laravel (من إعداد `withRouting`) |
| GET | `/` (root) | رسالة تعريفية بالـAPI |

---

## أمثلة cURL

```bash
BASE=http://127.0.0.1:8000/api

# تسجيل الدخول
TOKEN=$(curl -s -X POST $BASE/auth/login \
  -H "Content-Type: application/json" -H "Accept: application/json" \
  -d '{"email":"student@unistore.app","password":"Password123"}' \
  | python3 -c "import sys,json;print(json.load(sys.stdin)['data']['token'])")

# الرئيسية
curl -s $BASE/home -H "Accept: application/json" | head -c 400

# بحث عربي
curl -s "$BASE/products?q=%D8%AD%D8%A7%D8%B3%D8%A8%D8%A9" -H "Accept: application/json"

# المفضلة (مصادق)
curl -s $BASE/favorites -H "Authorization: Bearer $TOKEN" -H "Accept: application/json"

# إضافة للسلة
curl -s -X POST $BASE/cart -H "Authorization: Bearer $TOKEN" \
  -H "Content-Type: application/json" -H "Accept: application/json" \
  -d '{"product_id":1,"quantity":2}'

# تسجيل الخروج
curl -s -X POST $BASE/auth/logout -H "Authorization: Bearer $TOKEN" -H "Accept: application/json"
```