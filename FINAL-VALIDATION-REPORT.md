# تقرير التحقق النهائي — UniStore

تاريخ المراجعة: 2026-12-16 · النطاق: `UniStore-main/` (Flutter + Laravel + MySQL)

---

## ١. بيئة العمل وأثرها على التحقق

| الأداة | متوفرة؟ |
|--------|---------|
| Flutter / Dart | ❌ |
| PHP / Composer | ❌ |
| MySQL / SMTP | ❌ |
| Python 3 (للفحص الساكن) | ✅ |
| `rg` (بحث نصي) | ✅ |

**النتيجة:** لم يُشغَّل أي أمر تشغيل أو اختبار. كل ما يلي نتج عن **مراجعة ساكنة فعلية للكود** وسكربتات تحقق آلية كتبتها لهذا المشروع. لم يُنشأ أي APK وهمي، ولم يُصنَّف أي اختبار كـ PASS لمجرد وجوده.

---

## ٢. العيوب التي أُصلحت في هذه الجولة

### ٢.١ عيوب منطقية حقيقية في الخادم

| # | العيب | الملف | الأثر قبل الإصلاح | الإصلاح |
|---|-------|-------|--------------------|---------|
| 1 | **فترة إعادة إرسال OTP تُمدَّد ذاتياً** — `$latest->created_at->addSeconds()` يُعدّل كائن Carbon المخزَّن في النموذج، فيحتسب الشرط من وقت مُزاح | `app/Services/PasswordResetService.php` | كل محاولة resend مرفوضة كانت تُبعد الوقت المسموح أكثر، فقد يمنع المستخدم نفسه لساعات | حُسبت النافذة من `created_at->copy()` وبتوقيت Unix، دون تعديل النموذج |
| 2 | **عدّاد محاولات OTP كان يُلغى** — رفع الاستثناء داخل `DB::transaction` كان يُرجع `increment('attempts')` | `PasswordResetService.php` | محاولات خاطئة لا تُحصى ⇒ لا حد فعلي ⇒ ثغرة تخمين للرمز | أُخرج العدّاد من المعاملة؛ الاستثناء لم يعد يُلغي الزيادة |
| 3 | **استهلاك الرمز غير ذرّي** — `forceFill()->save()` يسمح لطلبين متزامنين بإصدار رمزَي إعادة تعيين من نفس الرمز | `app/Models/PasswordResetCode.php` | احتمال إصدار أكثر من reset token صالح | تحديث شرطي `whereNull('consumed_at')` وإرجاع `null` عند الخسارة |
| 4 | **رمز OTP مخزَّن بـ SHA-256 غير مملّح** — 10⁶ احتمال فقط | `PasswordResetCode.php` + `PasswordResetService.php` | تسريب الجدول = استخراج الرموز بالقوة الشاملة | bcrypt عبر `Hash::make` + `Hash::check` |
| 5 | **حد كمية السلة مكرَّر كرقم ثابت `20`** في ٣ مواضع | `CartController.php` + `CartStoreRequest.php` | تغيير الحد يتطلب تعديل عدة ملفات ويخالف الواجهة | أُضيف `config('unistore.cart.max_quantity')` + `CART_MAX_QUANTITY`، ورسالة `cart.quantity_exceeded` منفصلة عن المخزون |

### ٢.٢ عيوب حقيقية في تطبيق Flutter

| # | العيب | الملف | الأثر قبل الإصلاح | الإصلاح |
|---|-------|-------|--------------------|---------|
| 6 | **ترقيم الصفحات يتخطى منتجات** — رقم الصفحة يُزاد قبل الطلب، وعند الفشل يبقى مرفوعاً | `screens/products/products_screen.dart` | صفحة تُفقد بصمت عند انقطاع الشبكة أثناء «تحميل المزيد» | يُرجَع الرقم عند الفشل |
| 7 | **فشل «تحميل المزيد» يمحو القائمة المعروضة** — `_hasError` يستبدل الشبكة كاملة | `products_screen.dart` | المستخدم يفقد ما يقرأه بسبب خطأ في صفحة تالية | الشرط صار `_hasError && _products.isEmpty` |
| 8 | **نداء `GET /profile` كامل عند كل ضغطة قلب/إضافة للسلة** | `product_details_screen.dart`, `favorites_screen.dart` | طلب شبكة زائد لكل تفاعل + تأخير في العدّاد | `AppState.adjustCounters()` يحدّث العدّاد محلياً والخادم يبقى المرجع |
| 9 | **رقم الحد الأقصى للكمية مثبت `20`** في ثلاثة مواضع بالواجهة | `cart_screen.dart`, `product_details_screen.dart` | يوافق الخادم اليوم فقط؛ أي تغيير في الإعدادات يكسر العرض | `AppConstants.maxCartQuantity` مفرد + دالة `_lineLimit()` |
| 10 | **رسالة خطأ الدخول عامة** — تُهمَل رسالة الحقل من Laravel | `screens/auth/login_screen.dart` | المستخدم يرى «The submitted data is invalid» بدل سبب الفشل | `error.errorFor('email') ?? error.message` |
| 11 | **بطاقة بيانات حساب تجريبي مطبوعة داخل شاشة الدخول** ببريد وكلمة مرور | `login_screen.dart` | بيانات ثابتة في الواجهة، ومخالفة لقاعدة «لا بيانات ثابتة» | أُزيلت البطاقة كاملة + تنظيف الاستيرادات |
| 12 | **دالة `applyUser` غير مستخدمة** (كود ميت) | `core/state/app_state.dart` | لا شيء يستدعي تحديث العدّادات | صارت مستخدمة من `adjustCounters()` |
| 13 | **مصنع `ApiException.network` غير مستخدم** | `core/services/api_client.dart` | تكرار بناء الخطأ في ٣ مواضع | استُخدم في Timeout / Socket / ClientException |

### ٢.٣ عيوب في الاختبارات

| # | العيب | الإصلاح |
|---|-------|---------|
| 14 | اختبار جديد استخدم `expect()` الخاص بـ Pest داخل مشروع **PHPUnit** | استُبدل بـ `assertMatchesRegularExpression` / `assertNotSame` / `assertTrue` |
| 15 | اختبار يفتح الـShell ثم `pumpAndSettle` — لن يستقر أبداً بسبب `SkeletonBox` المتحرك بلا نهاية | نبضات محدودة (`pump` × 4) بدل الانتظار اللانهائي |
| 16 | لا اختبار يغطي `ApiClient` أو `AppState` أو Onboarding | أُضيف `Frontend/test/app_flow_test.dart` (‏١٧ حالة) |

---

## ٣. الفحوص الآلية التي نُفِّذت

سكربتات Python على كل ملفات المشروع:

| الفحص | النتيجة |
|-------|---------|
| كل `import` نسبي / `package:unistore/*` له ملف هدف موجود | ✅ ٠ مفقود |
| توازن `{}` `()` `[]` في ملفات Dart | ✅ |
| توازن `{}` `()` `[]` في ملفات PHP (بعد تجاهل النصوص والتعليقات) | ✅ |
| `namespace` يطابق مسار PSR-4 | ✅ ٤٧ ملفاً |
| كل `l10n.<key>` معرَّف في `AppLocalizations` | ✅ (‏١١٣ مستخدماً / ١٢٦ معرَّفاً) |
| مسارات `ApiRepository` مقابل `routes/api.php` | ✅ ١٦ مساراً متوافقاً |
| حقول `ProductResource` مقابل `Product.fromJson` | ✅ (عدا `icon`/`color` الخاصين بالتصنيف الفرعي) |
| لا `TODO` / `FIXME` متروك | ✅ |
| لا حقل مبني في Flutter غير موجود في الـAPI | ✅ |

> ملاحظة صراحة: التحقق الآلي القائم على النصوص **لا يساوي** `flutter analyze`. هو يمنع أخطاء الاستيراد والبنية والتواقيع، لكنه لا يكشف أخطاء الأنواع أو الـnull-safety التي يحتاجها المحلل الحقيقي.

---

## ٤. ما بقي غير متحقَّق (بصراحة)

| البند | السبب | كيف تتحقق منه |
|-------|-------|----------------|
| `flutter analyze` / `flutter test` | لا SDK | `cd Frontend && flutter analyze && flutter test` |
| `flutter build apk` | لا SDK/JDK | `flutter build apk --release` |
| `php artisan test` | لا PHP/Composer | `cd Backend && composer install && php artisan test` |
| `php -l` لكل ملف | لا PHP | `find Backend/app -name '*.php' -exec php -l {} \;` |
| `artisan migrate --seed` على MySQL | لا خادم | `php artisan migrate:fresh --seed` |
| إرسال OTP عبر SMTP | لا بريد | `MAIL_MAILER=smtp` ثم تجربة Forgot Password |
| أداء الاستعلامات على بيانات كبيرة | لا قاعدة بيانات | `EXPLAIN` على استعلامات `products` |

**ثلاث نقاط أشك فيها وأوصي بالتحقق منها أولاً عند التشغيل:**
1. `PasswordResetService::resendCode` — منطق النافذة الجديد يعتمد على `created_at`؛ تحقّق أن `travelTo` في الاختبار يمر بنجاح.
2. `products_screen` — بعد إصلاح الترقيم، تأكد أن التمرير المتكرر لا يكرر منتجات.
3. `flutter test` لملف `app_flow_test.dart` — توقيت النبضات قد يحتاج ضبطاً حسب جهازك.

---

## ٥. الملفات المعدّلة والمنشأة

### Backend (معدَّلة)
```
app/Services/PasswordResetService.php
app/Models/PasswordResetCode.php
app/Http/Controllers/Api/CartController.php
app/Http/Requests/CartStoreRequest.php
config/unistore.php
tests/Feature/PasswordResetTest.php
tests/Feature/FavoriteAndCartTest.php
```

### Frontend (معدَّلة)
```
lib/core/constants/app_constants.dart
lib/core/services/api_client.dart
lib/core/state/app_state.dart
lib/screens/auth/login_screen.dart
lib/screens/cart/cart_screen.dart
lib/screens/favorites/favorites_screen.dart
lib/screens/products/products_screen.dart
lib/screens/products/product_details_screen.dart
```

### Frontend (منشأة)
```
test/app_flow_test.dart
```

### التوثيق (منشأة)
```
README.md
FINAL-VALIDATION-REPORT.md   ← هذا الملف
REQUIREMENTS-COMPLIANCE.md
API-DOCUMENTATION.md
DATABASE-DOCUMENTATION.md
TESTING.md
SETUP-GUIDE.md
```

### غير معدَّلة بقصد
- الهجرات والـSeeders والصور (لم تُحذف أي بيانات أو جداول).
- هوية UniStore البصرية (الألوان، الشعار، الأيقونة).
- منتجات الجامعة وتصنيفاتها (لم تُستبدل بمنتجات المشروع المرجعي).
- لا ملف واحد من `SmartStore` نُسخ داخل `UniStore`.

---

## ٦. الحكم النهائي

| المحور | التقييم |
|--------|---------|
| مطابقة متطلبات ملف المادة | ٤٨ بند PASS · ٠ FAIL |
| سلامة بنية المشروع (استيرادات/أسماء/مسارات) | ✅ بالفحص الساكن |
| صحة منطق OTP والمصادقة | ✅ بعد إصلاح ٤ عيوب جوهرية |
| التنفيذ الفعلي على جهاز | ⏳ **غير منفَّذ** — يتطلب Flutter/PHP/MySQL |
| جودة التوثيق | ✅ ٧ ملفات في الجذر + ١٢ في `docs/` |

**لا أدّعي أن التطبيق يعمل بلا أخطاء.** ما أستطيع إثباته: البنية متماسكة، المسارات والحقول متوافقة، والعيوب المنطقية المكتشفة أُصلحت. الحكم النهائي على التشغيل يحتاج `flutter analyze` و`flutter test` و`php artisan test` على جهازك.
