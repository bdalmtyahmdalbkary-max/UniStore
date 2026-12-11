# تصميم الـAPI

## ١. الأساسيات

| البند | القيمة |
|-------|--------|
| Base URL (محلي) | `http://127.0.0.1:8000/api` |
| من المحاكي | `http://10.0.2.2:8000/api` |
| الصيغة | JSON فقط (`Content-Type: application/json`, `Accept: application/json`) |
| المصادقة | `Authorization: Bearer <token>` (Laravel Sanctum) |
| الإصدار | v1 (البادئة `api/`) |

## ٢. صيغة الاستجابة الموحّدة

**نجاح:**

```json
{
  "success": true,
  "code": "products.index",
  "message": "Products loaded.",
  "data": { },
  "meta": { "current_page": 1, "per_page": 12, "last_page": 1, "total": 10 }
}
```

**فشل:**

```json
{
  "success": false,
  "code": "auth.invalid_credentials",
  "message": "The email or password is incorrect.",
  "errors": {}
}
```

**فشل تحقق (422):**

```json
{
  "success": false,
  "code": "validation.failed",
  "message": "The submitted data is invalid.",
  "errors": {
    "email": ["Please enter a valid email address."],
    "password": ["The password must be at least 8 characters."]
  }
}
```

### لماذا `code`؟

التطبيق يعتمد على `code` للسلوك المنطقي (مثل `otp.expired` → إظهار "أعد إرسال الرمز")، وليس على نص الرسالة، فتظل الرسائل قابلة للترجمة والتغيير دون كسر المنطق.

## ٣. أكواد الحالة المستخدمة

| HTTP | المعنى | أمثلة `code` |
|------|--------|--------------|
| 200 | نجاح | `auth.logged_in`, `products.index` |
| 201 | إنشاء | `auth.registered`, `favorites.created`, `cart.stored` |
| 401 | غير مصادق / بيانات دخول خاطئة | `auth.unauthenticated`, `auth.invalid_credentials` |
| 404 | غير موجود | `resource.not_found`, `auth.email_not_found` |
| 422 | تحقق أو قاعدة عمل | `validation.failed`, `otp.invalid`, `cart.stock_exceeded` |
| 429 | تجاوز المحاولات | `auth.throttled`, `otp.cooldown`, `otp.attempts_exceeded` |
| 500 | خطأ خادم | `server.error` |

## ٤. الأخطاء المعالَجة عالمياً

في `bootstrap/app.php` تُترجم الاستثناءات إلى JSON دائماً (حتى لو لم يرسل العميل `Accept`):

- `ValidationException` → 422 مع `errors` لكل حقل.
- `AuthenticationException` → 401.
- `ModelNotFoundException` / `NotFoundHttpException` → 404.
- `ThrottleRequestsException` → 429.
- `ApiException` (أخطاء نطاق: OTP، المخزون، جلسة إعادة التعيين) → الكود والحالة المحددة.
- أي `Throwable` آخر → 500 برسالة آمنة (تفاصيل فقط عند `APP_DEBUG=true`).

## ٥. نقل البيانات (Models → Resources)

- `ProductResource` يوحّد: السعر كـ float، `in_stock` محسوب، `discount_percent`، `is_favorite` للمستخدم الحالي، و`category` مضمّنة.
- `CategoryResource` يضيف `products_count` (عدد المنتجات النشطة).
- `UserResource` يضيف `stats.favorites` و`stats.cart_items` لتغذية شاشة الحساب دون نداءات إضافية.
- `CartItemResource` يضيف `line_total`.

## ٦. الأداء

- **`GET /home`** يعيد التصنيفات + المميزة + الأحدث + الأكثر طلباً في نداء واحد (بدل ٤ نداءات عند الإقلاع).
- `is_favorite` يُحسب بـ sub-select واحد (`withExists`) على مستوى قائمة المنتجات، لا استعلام لكل بطاقة.
- القوائم مُرقّمة (pagination) بحد أقصى 40 عنصراً للطلب، والتطبيق يطلب 12 ويتحمّل تدريجياً.
- فهارس MySQL على `(is_active, category_id)`، `(is_featured, is_active)`، و`sold_count`.

## ٧. الأمان

| الطبقة | الإجراء |
|--------|---------|
| كلمات المرور | bcrypt + قوة 8 أحرف/حروف/أرقام |
| التوكنات | Sanctum، يُحذف التوكن الحالي عند Logout، وكل التوكنات عند تغيير كلمة المرور |
| OTP | `sha256`، ١٠ دقائق، ٥ محاولات، استهلاك لمرة واحدة، إبطال الرمز السابق |
| إعادة التعيين | `reset_token` بمرور واحد (١٥ دقيقة) مُخزّن مُهشّراً |
| Rate limit | 10/دقيقة للتسجيل والدخول، 6/دقيقة لمسارات الاستعادة |
| CORS | نطاقات محددة من `FRONTEND_URL` |
| التحقق | Form Requests على كل مدخل، وقواعد الطلب في المتحكمات عند الحاجة |
| الاستعلامات | Eloquent/Query Builder مع معاملات مربوطة (لا SQL يدوي) |

## ٨. الجداول المهيكلة

| الجدول | الحقول المهمة |
|--------|----------------|
| `users` | `name, email(unique), password, phone, student_id, university, locale` |
| `categories` | `slug(unique), name, name_ar, icon, color, sort_order, is_active` |
| `products` | `category_id(FK), slug(unique), name/name_ar, description/description_ar, price, old_price, image_path, stock, rating, sold_count, is_featured, is_active` |
| `favorites` | `user_id(FK), product_id(FK), unique(user_id, product_id)` |
| `cart_items` | `user_id(FK), product_id(FK), quantity, unique(user_id, product_id)` |
| `password_reset_codes` | `user_id, email, code_hash, attempts, expires_at, consumed_at, reset_token_hash, reset_token_expires_at, reset_completed_at` |
| `personal_access_tokens` | جدول Sanctum |

المخطط الكامل والعلاقات في [04-MYSQL-SETUP.md](04-MYSQL-SETUP.md).

## ٩. قرارات تصميمية

1. **`optional.sanctum`** على مسارات الكتالوج: تسمح للزائر بالتصفح، وتُظهر حالة المفضلة إن وُجد توكن صالح، وترفض بصمت أي توكن غير صالح بدل إفشال الصفحة.
2. **البريد متزامن** (`QUEUE_CONNECTION=sync`) في نسخة المقرر لإظهار أثر الإرسال فوراً؛ يمكن التحويل إلى Queue دون تغيير الكود.
3. **صور المنتجات** تُقرأ من `public/products` وتُعاد كعناوين مطلقة عبر `asset()`، فلا حاجة إلى `storage:link`.
4. **`Reset token` منفصل عن `OTP`**: الرمز قصير لسهولة الإدخال، والتوكن طويل وعشوائي ليُستخدم في طلب التعيين — فصل يمنع إعادة استخدام أي منهما.