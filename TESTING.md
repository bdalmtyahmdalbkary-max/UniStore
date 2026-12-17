# دليل اختبارات UniStore

## ١. ملخص صادق لحالة التنفيذ

| البيئة | الحالة |
|--------|--------|
| Flutter SDK | **غير متوفر** في بيئة التطوير هذه |
| Dart | **غير متوفر** |
| PHP | **غير متوفر** |
| Composer | **غير متوفر** |
| MySQL | **غير متوفر** |
| Node/pnpm | متوفر (غير مستخدم في هذا المشروع) |

لذلك: **كل الاختبارات أدناه مكتوبة ومُراجَعة ساكناً، ولم تُنفَّذ فعلياً**، ولم يُنشأ أي ملف APK وهمي.

---

## ٢. اختبارات Flutter

### الملفات

| الملف | التغطية |
|-------|---------|
| `Frontend/test/models_test.dart` | تحليل JSON: `Product`، `ProductCategory`، `AppUser`، `CartSummary`، `HomeFeed` |
| `Frontend/test/app_flow_test.dart` | `ApiClient`، `LoginScreen`، `AppState`، مسار OTP، `OnboardingScreen` |

### ما تختبره `app_flow_test.dart` فعلياً

**ApiClient**
1. فك مظروف Laravel: `data` + `meta` (ترقيم الصفحات).
2. تحويل 422 إلى `ApiException` مع `errorFor('email')`.
3. إرفاق `Authorization: Bearer` في الطلبات المحمية.
4. تحويل فشل النقل إلى `network.failed` مع `isNetworkError = true`.

**LoginScreen**
5. الحقول الفارغة لا تُرسل أي طلب شبكة (يُثبت بعدّاد طلبات).
6. زر العين يبدّل `Show password` ↔ `Hide password`.
7. الدخول الناجح يحفظ التوكن في `SharedPreferences` ويفتح الـ`NavigationBar`.
8. خطأ 422 يُعرض في `ErrorBanner` ولا يُسجّل الدخول.

**AppState**
9. استعادة جلسة مخزَّنة → `isAuthenticated = true` وتوكن مُعاد ربطه.
10. مستخدم مخزَّن تالف (JSON غير صالح) لا يُسقط التطبيق.
11. `logout` يستدعي الخادم بالتوكن الصحيح ثم يمسح التوكن ويُبقي `onboarding_completed`.
12. استجابة 401 على `GET /profile` تُنهي الجلسة وتمسح التوكن.

**استعادة كلمة المرور**
13. `verify-code` يعيد `reset_token` من المظروف.
14. `reset-password` يرسل `reset_token` + `password` + `password_confirmation` بدون توكن مصادقة.
15. غياب `reset_token` يرفع `reset.missing_token` بدل تجاهل صامت.

**OnboardingScreen**
16. ثلاث صفحات ثم Get Started يحفظ العلم وينتقل إلى Login.
17. Skip ينهي التعريف فوراً.

### التشغيل

```bash
cd Frontend
flutter pub get
flutter analyze
flutter test
```

`models_test.dart` لا يحتاج شبكة. `app_flow_test.dart` يستخدم `MockClient` و`SharedPreferences.setMockInitialValues`، فلا يحتاج خادماً.

> **ملاحظة على التصميم:** اختبار فتح الـShell يستخدم نبضات محدودة (`pump` بأزمنة قصيرة) بدل `pumpAndSettle`، لأن هياكل `SkeletonBox` تتحرك بلا نهاية ولن تستقر أبداً.

---

## ٣. اختبارات Laravel

### الملفات

| الملف | عدد الحالات | التغطية |
|-------|-------------|---------|
| `tests/Feature/AuthenticationTest.php` | ٨ | تسجيل، بريد مكرر، كلمة مرور ضعيفة، دخول، كلمة خطأ، خروج يُبطل التوكن، حماية الملف الشخصي، تحديثه |
| `tests/Feature/PasswordResetTest.php` | ٨ | إرسال OTP، بريد مجهول، المسار الكامل + منع الإعادة، رمز منتهي، تخزين bcrypt، تباين فترة الانتظار، عدّاد المحاولات |
| `tests/Feature/CatalogTest.php` | ٦ | تدفق Home، بحث عربي، تصفية تصنيف، تفاصيل + خصم + مشابهات، علم المفضلة للمسجّل، 404 بصيغة JSON |
| `tests/Feature/FavoriteAndCartTest.php` | ٥ | إضافة/إزالة مفضلة مع Idempotency، كميات السلة وحد المخزون، منتج نافد، حد الكمية من الإعدادات، سلة فارغة بعملة |

### التشغيل

```bash
cd Backend
composer install
cp .env.example .env
php artisan key:generate
php artisan test
```

`phpunit.xml` مهيّأ بـ SQLite في الذاكرة، لذا لا تحتاج MySQL لتشغيل الاختبارات:

```xml
<env name="DB_CONNECTION" value="sqlite"/>
<env name="DB_DATABASE" value=":memory:"/>
<env name="MAIL_MAILER" value="array"/>
<env name="OTP_RESEND_COOLDOWN" value="0"/>
```

---

## ٤. سيناريوهات تحقق يدوية (على جهازك)

اتبع الترتيب؛ كل خطوة تكشف خللاً محتملاً في طبقة مختلفة.

| # | الخطوة | النتيجة المتوقعة |
|---|--------|-------------------|
| 1 | أول تشغيل | Splash بالشعار ← Onboarding (٣ صفحات) |
| 2 | إغلاق وفتح التطبيق | لا يظهر Onboarding مرة أخرى |
| 3 | Get Started ثم إغلاق وفتح | يظهر Login |
| 4 | تسجيل حساب جديد | دخول مباشر إلى Home + ظهور الاسم |
| 5 | إغلاق وفتح التطبيق | يفتح على Home دون طلب كلمة المرور |
| 6 | تسجيل الخروج | حذف التوكن من `personal_access_tokens` + العودة إلى Login |
| 7 | سحب شاشة Home للأسفل | تُحدَّث البيانات من الـAPI |
| 8 | البحث بكلمة عربية («حاسبة») | نتائج من MySQL لا من التطبيق |
| 9 | فتح منتج نافد (`LED Study Desk Lamp`) | زر الإضافة معطّل + شارة «غير متوفر» |
| 10 | إضافة ٣ قطع للسلة | المجموع الفرعي = السعر × ٣ |
| 11 | محاولة تجاوز المخزون | رسالة «Only N unit(s) …» من الخادم |
| 12 | قلب منتج | المفضلة والعداد يتغيران ويبقيان بعد إعادة التشغيل |
| 13 | Forgot Password | وصول الرمز في البريد (أو `storage/logs/laravel.log` مع `MAIL_MAILER=log`) |
| 14 | رمز خاطئ | رسالة بعدد المحاولات المتبقية |
| 15 | Resend قبل ٦٠ ثانية | رفض مع عدّاد تنازلي في الواجهة |
| 16 | إعادة التعيين | دخول بالكلمة الجديدة + فشل الكلمة القديمة |
| 17 | إيقاف Laravel أثناء تشغيل التطبيق | رسالة «تعذّر الاتصال بالخادم» + زر إعادة المحاولة (لا انهيار) |
| 18 | إبطال التوكن من قاعدة البيانات ثم إعادة التشغيل | العودة إلى Login تلقائياً |

---

## ٥. مراجعة ساكنة نُفِّذت في هذه البيئة

نُفِّذت بأدوات متوفرة (Python + `rg`) على كل الملفات:

| الفحص | النتيجة |
|-------|---------|
| كل `import` نسبي أو `package:unistore/*` له هدف موجود | ✅ بلا استيرادات مفقودة |
| توازن `{}` و`()` و`[]` في كل ملفات Dart | ✅ |
| توازن `{}` و`()` و`[]` في كل ملفات PHP | ✅ (بعد تجاهل النصوص والتعليقات) |
| `namespace` يطابق مسار الملف في PSR-4 | ✅ |
| كل `l10n.<key>` المستخدمة معرّفة في `AppLocalizations` | ✅ |
| مسارات Flutter مقابل `routes/api.php` | ✅ `/auth/*`, `/home`, `/products`, `/categories`, `/favorites`, `/cart`, `/profile` متوافقة |
| حقول `ProductResource` مقابل `Product.fromJson` | ✅ (عدا `icon`/`color` الخاصة بالتصنيف) |
| لا `TODO` / `FIXME` متروك | ✅ |
| لا `expect()` من Pest داخل مشروع PHPUnit | ✅ (استُبدلت بـ `assert*`) |

---

## ٦. ما لم يُختبر ولماذا

| البند | السبب |
|-------|-------|
| `flutter analyze` / `flutter test` | لا Flutter SDK |
| `flutter build apk` | لا Flutter SDK / JDK — **ولم يُنشأ APK وهمي** |
| `php artisan test` / `php -l` | لا PHP / Composer |
| `mysql` / `migrate --seed` | لا خادم MySQL |
| تسليم OTP عبر SMTP حقيقي | لا خادم بريد |
