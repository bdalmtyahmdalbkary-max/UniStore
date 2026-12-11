# ربط Flutter مع Laravel

## ١. نظرة على الطبقات

```
┌──────────────────────────── Flutter ────────────────────────────┐
│  Screens (UI)                                                    │
│      ↓  لا تعرف URLs ولا JSON                                     │
│  AppState (ChangeNotifier)                                       │
│      ↓                                                           │
│  ApiRepository ── كل الـEndpoints كدوال مسمّاة                    │
│      ↓                                                           │
│  ApiClient ── http + Bearer token + فك الـenvelope               │
│      ↓                                                           │
│  SessionStorage ── shared_preferences (token, user, flags)       │
└──────────────────────────────┬───────────────────────────────────┘
                               │ HTTPS/HTTP + JSON
┌──────────────────── Laravel ─┴───────────────────────────────────┐
│  routes/api.php → Controllers → Form Requests → Models → MySQL   │
│  JSON: { success, code, message, data, meta }                    │
└──────────────────────────────────────────────────────────────────┘
```

## ٢. المسار الكامل لطلب واحد

**مثال: تحميل الصفحة الرئيسية**

```dart
// 1) الشاشة تطلب البيانات
final feed = await AppScope.of(context, listen: false).repository.home();

// 2) ApiRepository يبني النداء
Future<HomeFeed> home() async {
  final data = await _api.get('/home');
  return HomeFeed.fromJson(_map(data));
}

// 3) ApiClient يضيف العنوان والتوكن ثم يفك الـenvelope
final uri = Uri.parse('$_baseUrl$path');        // http://10.0.2.2:8000/api/home
headers['Authorization'] = 'Bearer $_token';    // إن وُجد مستخدم
final decoded = jsonDecode(response.body);
return decoded['data'];                         // يعيد data فقط

// 4) النموذج يبني كائنات مكتوبة بقوة
HomeFeed.fromJson(json)  →  categories / featured / newest / popular
```

## ٣. نقل التوكن

| الخطوة | ما يحدث |
|--------|---------|
| Login/Register | `AuthResult.token` → `AppState._persist()` |
| التخزين | `SessionStorage.saveSession(token, user)` → `shared_preferences` |
| الحقن | `repository.attachToken(token)` → `ApiClient._token` |
| كل طلب | `Authorization: Bearer <token>` إن كان التوكن موجوداً |
| الإقلاع | `bootstrap()` يقرأ التوكن ويعيد حقنه قبل أول شاشة |
| Logout | `POST /auth/logout` ثم `attachToken(null)` + `clearSession()` |

## ٤. الخريطة بين الشاشات والـEndpoints

| الشاشة | النداء |
|--------|--------|
| Splash | لا نداء؛ يقرأ `SharedPreferences` فقط |
| Onboarding | لا نداء؛ يحفظ `onboarding_completed` |
| Sign Up | `POST /auth/register` |
| Login | `POST /auth/login` |
| Forgot Password | `POST /auth/forgot-password` |
| Verify Code | `POST /auth/verify-code` / `POST /auth/resend-code` |
| Reset Password | `POST /auth/reset-password` |
| Home | `GET /home` |
| Products (بحث/فلترة) | `GET /products` + `GET /categories` |
| Product Details | `GET /products/{slug}` |
| Favorites | `GET /favorites`, `POST /favorites`, `DELETE /favorites/{id}` |
| Cart | `GET /cart`, `POST /cart`, `PATCH /cart/{id}`, `DELETE /cart/{id}` |
| Profile | `GET /profile`, `PATCH /profile`, `POST /auth/logout` |

## ٥. تحويل الأخطاء

كل فشل — شبكة أو خادم — يُترجم إلى `ApiException` واحدة:

```dart
class ApiException implements Exception {
  final String message;              // جاهزة للعرض
  final String? code;                // otp.expired, cart.stock_exceeded …
  final int? statusCode;             // 401, 422, 429, 500
  final Map<String, List<String>> errors;  // أخطاء الحقول
  final bool isNetworkError;
  String? errorFor(String field);
}
```

| الحالة | ما يراه المستخدم |
|--------|------------------|
| انقطاع الشبكة (`SocketException`) | "تعذّر الاتصال بالخادم. تأكد من تشغيل Laravel." |
| انتهاء المهلة (20 ثانية) | "انتهت مهلة الطلب. أعد المحاولة." |
| 401 | تُعالَج في `bootstrap` بإنهاء الجلسة والعودة لشاشة الدخول |
| 422 | رسالة الحقل تحت الحقل عبر `errorFor('email')` |
| 429 | نص الخادم مع المدة المتبقية (OTP cooldown) |
| 500 | رسالة عامة آمنة، دون كشف تفاصيل داخلية |

## ٦. تدفّق OTP بين الطرفين

```
[Flutter] ForgotPasswordScreen
    POST /auth/forgot-password {email}
        ↓
[Laravel] يُنشئ رمزاً، يهشّره، يخزّنه، يرسل بريداً
        ↓
[Flutter] VerifyCodeScreen (عدّاد إعادة إرسال 60 ثانية)
    POST /auth/verify-code {email, code}
        ↓
[Laravel] يتحقق: صلاحية → محاولات → تطابق hash → يستهلك الرمز ويصدر reset_token
        ↓
[Flutter] ResetPasswordScreen  (يحمل reset_token في الذاكرة)
    POST /auth/reset-password {email, reset_token, password, password_confirmation}
        ↓
[Laravel] يتحقق من التوكن، يحدّث كلمة المرور، يحذف كل توكنات المستخدم
        ↓
[Flutter] رسالة نجاح → LoginScreen
```

`reset_token` لا يُحفظ في `SharedPreferences` عمداً — يبقى في الذاكرة فقط، فلا يمكن إعادة استخدامه بعد إغلاق الشاشة.

## ٧. تناسق البيانات (Data Contract)

عقد `Product` الواحد مستخدم في: الرئيسية، البحث، المفضلة، السلة، والتفاصيل. أي حقل جديد يُضاف مرة واحدة في:

1. `ProductResource.php` (الخادم)
2. `lib/models/product.dart` (النموذج)
3. يُستهلك كما هو في `ProductCard` / `ProductDetailsScreen`

الحقول المتطابقة حالياً: `id, slug, name, name_ar, description, description_ar, price, old_price, currency, image_url, stock, in_stock, rating, reviews_count, sold_count, is_featured, discount_percent, is_favorite, category`.

## ٨. الرقم السحري `10.0.2.2`

| البيئة | العنوان الصحيح |
|--------|-----------------|
| محاكي Android | `http://10.0.2.2:8000/api` |
| جهاز Android حقيقي | `http://<IP-الكمبيوتر>:8000/api` |
| خادم منشور | `https://<domain>/api` |

`10.0.2.2` هو عنوان الكمبيوتر المضيف كما يراه محاكي Android.

## ٩. قائمة تحقق للربط

- [ ] `php artisan serve --host=0.0.0.0` يعمل.
- [ ] `curl http://<host>:8000/api/categories` يعيد JSON.
- [ ] `API_BASE_URL` مطابق للبيئة (محاكي/جهاز).
- [ ] `android:usesCleartextTraffic="true"` للتطوير عبر HTTP.
- [ ] تسجيل الدخول يعيد توكن ويُحفظ (أعد تشغيل التطبيق → يدخل Home مباشرة).
- [ ] المفضلة والسلة تظهر بعد إعادة التشغيل (لأنها في MySQL لا في الذاكرة).
- [ ] Logout يعيد إلى Login، وإعادة التشغيل تبقى على Login.