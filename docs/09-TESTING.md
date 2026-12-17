# الاختبار والتحقق

> **حالة التحقق في هذا التسليم:** نُصِّبت الأدوات فعلياً (PHP 8.3.32، Composer 2.11.4، Laravel 12.77، MySQL 8.0.46، Flutter 3.35.1/Dart 3.9.0) ونُفِّذت الاختبارات:
>
> | الأمر | النتيجة الفعلية |
> |-------|-----------------|
> | `php artisan test` (SQLite) | **22 اختباراً ناجحاً / 109 تأكيداً** |
> | `php artisan test` (MySQL 8.0) | **22 اختباراً ناجحاً / 109 تأكيداً** |
> | `php artisan migrate:fresh --seed` (MySQL) | **6 هجرات + 2 بذرة، 6 تصنيفات و10 منتجات و9 مستخدمين** |
> | `flutter analyze` | **No issues found!** |
> | `flutter test` | **60 اختباراً ناجحاً** |
>
> ما **لم** يُنفَّذ: بناء APK، تشغيل التطبيق على محاكي/جهاز، وتسليم OTP ببريد SMTP حقيقي — الأسباب في `FINAL-VALIDATION-REPORT.md`.

## ١. الاختبارات الآلية (Backend)

```bash
cd backend
php artisan test          # SQLite in-memory → 22 passed, 109 assertions

# نفس المجموعة على MySQL حقيقي (يثبت صحة الهجرات على MySQL):
DB_CONNECTION=mysql DB_DATABASE=unistore_test php artisan test   # → 22 passed
```

تستخدم SQLite في الذاكرة (`phpunit.xml`) فلا تحتاج MySQL، و`MAIL_MAILER=array` فلا تحتاج SMTP.

| # | الاختبار | يتحقق من |
|---|----------|----------|
| 1 | `test_a_student_can_register_and_receives_a_token` | إنشاء 201، توكن، بنية `user`, وجود الصف في `users` |
| 2 | `test_registration_rejects_a_duplicate_email` | 422 + `errors.email` |
| 3 | `test_registration_rejects_a_weak_password` | 422 + `errors.password` |
| 4 | `test_a_student_can_login_with_valid_credentials` | 200، `auth.logged_in`, توكن |
| 5 | `test_login_fails_with_a_wrong_password` | 401 `auth.invalid_credentials` |
| 6 | `test_logout_revokes_the_current_token` | `personal_access_tokens` = 0 بعد الخروج |
| 7 | `test_the_profile_requires_authentication` | 401 على `/profile` |
| 8 | `test_a_student_can_update_their_profile` | 200 + الحقول المحدّثة |
| 9 | `test_requesting_a_reset_sends_an_otp_email` | إشعار مُرسل + صف في `password_reset_codes` |
| 10 | `test_an_unknown_email_cannot_request_a_code` | 422 `errors.email` |
| 11 | `test_the_full_otp_flow_resets_the_password_and_cannot_be_replayed` | رمز خاطئ 422 → صحيح → `reset_token` → تعيين → **منع إعادة الاستخدام** → دخول بالكلمة الجديدة |
| 12 | `test_an_expired_code_is_rejected` | 422 `otp.expired` |
| 13 | `test_the_home_feed_returns_categories_and_grouped_products` | 4 مجموعات + `in_stock` + تصنيف مضمّن |
| 14 | `test_products_can_be_searched_by_arabic_name` | بحث `حاسبة` يعيد منتجاً واحداً |
| 15 | `test_products_can_be_filtered_by_category_slug` | فلترة `stationery` |
| 16 | `test_product_details_include_related_products_and_discount` | `discount_percent` = 13 + منتجات مشابهة |
| 17 | `test_signed_in_requests_flag_favourites` | `is_favorite: true` للمستخدم صاحب المفضلة |
| 18 | `test_an_unknown_product_returns_a_json_404` | 404 `resource.not_found` |
| 19 | `test_favorites_can_be_added_listed_and_removed` | إضافة 201 ثم تكرار 200 (Idempotent) ثم حذف |
| 20 | `test_cart_handles_quantity_updates_and_stock_limits` | مجموع 1298، تجاوز المخزون 422، تعديل، حذف |
| 21 | `test_out_of_stock_products_cannot_be_added_to_the_cart` | 422 `cart.out_of_stock` |

### ١.١ اختبارات Flutter (٦٠ اختباراً)

```bash
cd mobile
flutter analyze     # No issues found!
flutter test        # 00:10 +60: All tests passed!
```

| الملف | يغطي |
|-------|------|
| `test/validators_test.dart` | قواعد الاسم/البريد/قوة كلمة المرور/التأكيد/رمز OTP (مطابقة لقواعد الخادم) |
| `test/api_client_test.dart` | فك الـenvelope، ترقيم `meta`، التوكن، أخطاء 422، 401 ← `onUnauthenticated`، فشل الشبكة |
| `test/session_storage_test.dart` | حفظ الجلسة، مسحها مع بقاء الإعدادات، بقاء علم Onboarding، تلف الكاش |
| `test/auth_flow_test.dart` | Login/SignUp/Forgot/OTP/Reset: التحقق، إظهار كلمة المرور، رسائل الخطأ، الانتقال، الأخطاء |
| `test/navigation_flow_test.dart` | مسارات Splash الثلاثة، Onboarding، شريط التنقل، بيانات Home من الـAPI، انتهاء الجلسة، Logout |
| `test/models_test.dart` | تحليل JSON للمنتج/التصنيف/المستخدم/السلة/الواجهة |

## ٢. اختبار الـEndpoints يدوياً (cURL)

رتّب التنفيذ بهذا الشكل للتأكد من الترابط:

```bash
BASE=http://127.0.0.1:8000/api
H='-H Content-Type:application/json -H Accept:application/json'

# 1) الكتالوج العام
curl -s $BASE/categories $H | python3 -m json.tool | head -20
curl -s $BASE/home $H | python3 -m json.tool | head -30
curl -s "$BASE/products?q=notebook&sort=price_asc" $H | python3 -m json.tool | head -20

# 2) التسجيل
curl -s -X POST $BASE/auth/register $H -d '{
  "name":"Test Student","email":"test'$RANDOM'@unistore.app",
  "password":"Password123","password_confirmation":"Password123"}' | python3 -m json.tool

# 3) الدخول وحفظ التوكن
TOKEN=$(curl -s -X POST $BASE/auth/login $H \
  -d '{"email":"student@unistore.app","password":"Password123"}' \
  | python3 -c "import sys,json;print(json.load(sys.stdin)['data']['token'])")
echo "TOKEN=$TOKEN"

# 4) الملف الشخصي
curl -s $BASE/profile -H "Authorization: Bearer $TOKEN" -H "Accept: application/json" | python3 -m json.tool

# 5) المفضلة
curl -s -X POST $BASE/favorites -H "Authorization: Bearer $TOKEN" -H "Accept: application/json" \
  -H "Content-Type: application/json" -d '{"product_id":1}'
curl -s $BASE/favorites -H "Authorization: Bearer $TOKEN" -H "Accept: application/json"
curl -s -X DELETE $BASE/favorites/1 -H "Authorization: Bearer $TOKEN" -H "Accept: application/json"

# 6) السلة
curl -s -X POST $BASE/cart -H "Authorization: Bearer $TOKEN" -H "Accept: application/json" \
  -H "Content-Type: application/json" -d '{"product_id":1,"quantity":2}'

# 7) الخروج ثم تأكيد بطلان التوكن
curl -s -X POST $BASE/auth/logout -H "Authorization: Bearer $TOKEN" -H "Accept: application/json"
curl -s $BASE/profile -H "Authorization: Bearer $TOKEN" -H "Accept: application/json"   # يجب أن يعيد 401
```

## ٣. سيناريوهات الاختبار اليدوي في التطبيق

### أ) أول تشغيل
| الخطوة | النتيجة المتوقعة |
|--------|------------------|
| 1. تشغيل التطبيق أول مرة | Splash بالشعار ثم ينتقل إلى **Onboarding** |
| 2. التمرير بين الثلاث شاشات | النقاط تتغير، والزر يعرض `التالي` ثم `ابدأ الآن` |
| 3. الضغط على `Get Started` | ينتقل إلى **Login** |
| 4. إغلاق التطبيق وإعادة فتحه | **يتجاوز** Onboarding → Login مباشرة |

### ب) إنشاء حساب
| الحالة | المتوقع |
|--------|---------|
| ترك الحقول فارغة | رسائل خطأ عربية تحت كل حقل |
| بريد بصيغة خاطئة | "البريد الإلكتروني غير صحيح" |
| كلمة مرور `12345678` | "يجب أن تحتوي أرقاماً وحروفاً" |
| كلمتا مرور مختلفتان | "كلمتا المرور غير متطابقتين" |
| بريد مسجّل مسبقاً | رسالة الخادم: البريد مسجّل بالفعل |
| بيانات صحيحة | إنشاء الحساب والدخول إلى Home مع اسم المستخدم |

### ج) تسجيل الدخول
| الحالة | المتوقع |
|--------|---------|
| كلمة مرور خاطئة | "البريد أو كلمة المرور غير صحيحة" |
| ٦ محاولات خاطئة متتالية | 429 + "حاول لاحقاً" |
| بيانات صحيحة | Home + حفظ التوكن |
| إعادة تشغيل التطبيق | Splash → Home مباشرة |

### د) استعادة كلمة المرور (OTP)
| الخطوة | المتوقع |
|--------|---------|
| `نسيت كلمة المرور؟` → بريد غير موجود | "لم نجد حساباً بهذا البريد" |
| بريد صحيح | انتقال إلى شاشة الرمز + SnackBar "تم إرسال الرمز" |
| التحقق من البريد/السجل | رمز ٦ أرقام يصل فعلياً |
| رمز خاطئ | "الرمز غير صحيح. تبقى N محاولات" |
| ٥ محاولات خاطئة | "تجاوزت عدد المحاولات، اطلب رمزاً جديداً" |
| `إعادة إرسال الرمز` قبل ٦٠ ثانية | الزر معطّل مع عدّاد تنازلي |
| بعد ٦٠ ثانية | يصل رمز جديد ويُبطل القديم |
| رمز صحيح | انتقال إلى شاشة كلمة المرور الجديدة |
| كلمة جديدة قصيرة | منع الحفظ برسالة تحقق |
| كلمة جديدة صحيحة | رسالة نجاح → Login |
| استخدام الرمز نفسه مرة أخرى | مرفوض (`otp.not_requested`) |
| تسجيل الدخول بالكلمة الجديدة | نجاح |
| تسجيل الدخول بالكلمة القديمة | فشل |

### هـ) المنتجات والتصفح
| الحالة | المتوقع |
|--------|---------|
| Home | تصنيفات + مميزة + الأكثر طلباً + الأحدث من الـAPI |
| الضغط على تصنيف | شاشة المنتجات مفلترة بالتصنيف |
| كتابة `حاسبة` في البحث | نتائج فورية بعد ~0.4 ثانية |
| بحث بلا نتائج | حالة فراغ مع زر إعادة المحاولة |
| التمرير للنهاية | تحميل الصفحة التالية تلقائياً |
| تغيير الترتيب من أيقونة الفرز | إعادة جلب مرتبة |
| الضغط على منتج | صفحة التفاصيل بصورة/سعر/وصف/توفّر |

### و) المفضلة والسلة
| الحالة | المتوقع |
|--------|---------|
| الضغط على القلب في بطاقة | يتحول للأحمر + SnackBar تأكيد |
| فتح تبويب المفضلة | المنتج موجود (من MySQL) |
| إعادة تشغيل التطبيق | المفضلة باقية |
| إزالة من المفضلة | يختفي من القائمة ومن الحساب |
| `أضف إلى السلة` في التفاصيل | SnackBar + شارة السلة تتحدث |
| منتج مخزونه 0 | زر السلة معطّل + شارة "غير متوفر" |
| زيادة الكمية فوق المخزون | رسالة "المتوفر N فقط" |
| حذف عنصر من السلة | المجموع الفرعي يتحدث |

### ز) الحساب والخروج
| الحالة | المتوقع |
|--------|---------|
| فتح Profile | الاسم، البريد، عدّادات المفضلة والسلة |
| `تعديل بيانات الحساب` | حفظ ثم عودة مع SnackBar |
| تغيير البريد إلى بريد مستخدم آخر | رسالة "مستخدم من حساب آخر" |
| تبديل اللغة إلى English | الواجهة تنقلب LTR فوراً وتُحفظ |
| تفعيل الوضع الليلي | الثيم يتبدّل ويُحفظ |
| `تسجيل الخروج` | تأكيد → Login |
| المحاولة لاحقاً | التوكن محذوف من الخادم والجهاز |

### ح) معالجة الأخطاء
| السيناريو | المتوقع |
|-----------|---------|
| إيقاف Laravel ثم سحب للتحديث | "تعذّر الاتصال بالخادم" + زر إعادة المحاولة، دون انهيار |
| إيقاف الإنترنت | رسالة شبكة واضحة |
| حذف توكن من الخادم ثم إعادة تشغيل التطبيق | تُنهى الجلسة والعودة إلى Login |
| صورة منتج مفقودة | أيقونة بديلة بدل خطأ |

## ٤. فحص محلي شامل قبل التسليم

```bash
# Backend
cd backend
composer install
php artisan key:generate
php artisan migrate:fresh --seed
php artisan test
php artisan route:list --path=api

# Mobile
cd ../mobile
flutter pub get
flutter analyze
dart run flutter_launcher_icons
dart run flutter_native_splash:create
flutter test
flutter build apk --debug
```

أو من جذر المشروع:

```bash
./scripts/setup-environment.sh
./scripts/setup-backend.sh --fresh
./scripts/setup-mobile.sh
./scripts/run-tests.sh
./scripts/validate-project.sh
```

## ٥. ما تم التحقق منه فعلياً في بيئة الإعداد

| الفحص | النتيجة |
|-------|---------|
| وجود كل ملفات `import` النسبية في Dart | ✅ 35 ملفاً، 0 مفقود |
| تطابق `namespace` في PHP مع مسار الملف | ✅ 40 صنفاً |
| وجود كل مراجع `use App\…` | ✅ 0 غير محلول |
| اتزان الأقواس في PHP وDart | ✅ 0 خلل |
| صحة ملفات JSON و YAML و Android XML | ✅ |
| وجود أصول `pubspec.yaml` وأيقونات `mipmap-*` | ✅ |
| `php artisan test` على SQLite | ✅ **22 ناجحاً / 109 تأكيداً** |
| `php artisan test` على MySQL 8.0 | ✅ **22 ناجحاً / 109 تأكيداً** |
| `php artisan migrate:fresh --seed` على MySQL | ✅ 6 هجرات + 2 بذرة |
| `flutter analyze` | ✅ **No issues found!** |
| `flutter test` | ✅ **60 ناجحاً** |
| `flutter build apk --debug` | ⛔ لم يكتمل: أُعيد تهيئة بيئة البناء أثناء Gradle، فلا يوجد APK في التسليم |
| تشغيل التطبيق على محاكي/جهاز | ❌ لا يوجد جهاز في بيئة البناء |
| تسليم OTP ببريد SMTP حقيقي | ❌ لا يوجد مُرحّل بريد؛ مسار الإرسال مُختبر بـ `Mail::fake()` |