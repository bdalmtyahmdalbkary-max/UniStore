# إعداد SMTP والبريد (رمز OTP)

استعادة كلمة المرور تعتمد على إرسال رمز تحقق من ٦ أرقام إلى بريد المستخدم عبر **Laravel Notifications / Mail**. هذا الدليل يشرح ضبط SMTP والتحقق من وصول الرمز.

## ١. كيف تعمل السلسلة

```
Flutter: POST /api/auth/forgot-password
   ↓
PasswordResetService::sendCode()
   ├─ يولّد 6 أرقام عشوائية (random_int)
   ├─ يخزّن sha256(code) + expires_at (10 دقائق)
   ├─ يُبطل أي رمز سابق غير مستهلك
   └─ user->notify(PasswordResetCodeNotification)
          ↓
      Laravel Mail → SMTP → صندوق المستخدم
   ↓
Flutter: POST /api/auth/verify-code  → reset_token
Flutter: POST /api/auth/reset-password → كلمة مرور جديدة
```

## ٢. الوضع السريع للتطوير (بدون SMTP)

```env
MAIL_MAILER=log
```

كل رسالة تُكتب في `storage/logs/laravel.log`. لقراءة الرمز:

```bash
tail -f storage/logs/laravel.log | grep "verification code"
```

أو ابحث مباشرة:

```bash
grep -n "verification code" storage/logs/laravel.log | tail -5
```

مثال على ما ستجده:

```
Your UniStore password reset verification code is shown above…
**482913**
```

مفيد للاختبار والعرض دون إعداد مزوّد بريد.

## ٣. Gmail (الأكثر استخداماً للعروض)

1. فعّل **التحقق بخطوتين** على حساب Google.
2. افتح <https://myaccount.google.com/apppasswords>.
3. أنشئ App Password باسم `UniStore` فيظهر كلمة مرور من ١٦ حرفاً.
4. ضعها في `.env`:

```env
MAIL_MAILER=smtp
MAIL_HOST=smtp.gmail.com
MAIL_PORT=587
MAIL_ENCRYPTION=tls
MAIL_USERNAME=your-account@gmail.com
MAIL_PASSWORD=abcdefghijklmnop
MAIL_FROM_ADDRESS="your-account@gmail.com"
MAIL_FROM_NAME="UniStore"
```

> **لا تستخدم كلمة مرور حسابك الأصلية** — Google يرفضها. يجب أن تكون App Password.

## ٤. مزوّدات أخرى

### Mailtrap (أفضل للتجربة — لا يرسل فعلياً)

```env
MAIL_MAILER=smtp
MAIL_HOST=sandbox.smtp.mailtrap.io
MAIL_PORT=2525
MAIL_USERNAME=<mailtrap-user>
MAIL_PASSWORD=<mailtrap-pass>
MAIL_ENCRYPTION=tls
```

تظهر الرسائل في صندوق Mailtrap الوهمي — مثالي للتصوير والعرض دون بريد حقيقي.

### Outlook / Office 365

```env
MAIL_HOST=smtp.office365.com
MAIL_PORT=587
MAIL_ENCRYPTION=tls
```

### SMTP خاص بالجامعة أو استضافة

```env
MAIL_HOST=mail.yourdomain.com
MAIL_PORT=465
MAIL_ENCRYPTION=ssl
```

### SendGrid / Mailgun (SMTP)

```env
MAIL_HOST=smtp.sendgrid.net
MAIL_PORT=587
MAIL_USERNAME=apikey          # حرفياً "apikey"
MAIL_PASSWORD=SG.xxxxxxxx
```

## ٥. مسح الكاش بعد التعديل

```bash
php artisan config:clear
php artisan config:cache    # في الإنتاج فقط
```

## ٦. اختبار الإرسال

### أ) أمر مباشر عبر tinker

```bash
php artisan tinker
```

```php
Mail::raw('Test from UniStore', function ($message) {
    $message->to('your-email@gmail.com')->subject('UniStore SMTP test');
});
```

### ب) عبر الـAPI

```bash
curl -X POST http://127.0.0.1:8000/api/auth/forgot-password \
  -H "Content-Type: application/json" -H "Accept: application/json" \
  -d '{"email":"student@unistore.app"}'
```

استجابة ناجحة:

```json
{
  "success": true,
  "code": "otp.sent",
  "message": "A verification code was sent to your email.",
  "data": { "email": "student@unistore.app", "expires_in_minutes": 10 }
}
```

## ٧. محتوى الرسالة

`app/Notifications/PasswordResetCodeNotification.php` يرسل رسالة ثنائية اللغة:

```
الموضوع: UniStore | رمز استعادة كلمة المرور 482913

مرحباً Sara،
رمز التحقق الخاص بك لإعادة تعيين كلمة المرور في UniStore هو:
482913
ينتهي هذا الرمز خلال 10 دقيقة ولا يمكن استخدامه أكثر من مرة.
Your UniStore password reset verification code is shown above…
إذا لم تطلب إعادة تعيين كلمة المرور، تجاهل هذه الرسالة.
— UniStore – Smart University Store
```

للتخصيص: عدّل `toMail()` في نفس الملف.

## ٨. سياسة الرمز (قابلة للضبط)

`config/unistore.php` / `.env`:

| المتغير | الافتراضي | الأثر |
|---------|-----------|-------|
| `OTP_LENGTH` | 6 | عدد الأرقام |
| `OTP_EXPIRES_MINUTES` | 10 | صلاحية الرمز |
| `OTP_MAX_ATTEMPTS` | 5 | محاولات خاطئة قبل القفل |
| `OTP_RESET_TOKEN_MINUTES` | 15 | صلاحية `reset_token` بعد التحقق |
| `OTP_RESEND_COOLDOWN` | 60 | ثوانٍ قبل إعادة الإرسال |

## ٩. أخطاء SMTP الشائعة

| الخطأ | السبب | الحل |
|-------|-------|------|
| `Connection could not be established with host` | منفذ محجوب/جدار ناري | جرّب 465 مع `ssl` |
| `Username and Password not accepted` (Gmail) | استُخدمت كلمة مرور الحساب | استخدم App Password |
| `Expected response code 250 but got 550` | عنوان المرسل غير مطابق للمزوّد | اجعل `MAIL_FROM_ADDRESS` = `MAIL_USERNAME` |
| `stream_socket_enable_crypto(): SSL operation failed` | شهادة أو منفذ خاطئ | 587+tls أو 465+ssl |
| `Swift_TransportException: Too many concurrent` | حد المزوّد | انتظر أو استخدم Mailtrap |
| الرسالة في Spam | سمعة نطاق جديد | استخدم SPF/DKIM أو Mailtrap للتجربة |
| `Call to undefined function` بعد تعديل `.env` | كاش الإعدادات | `php artisan config:clear` |

## ١٠. للاختبار الآلي دون بريد

الاختبارات تستخدم `MAIL_MAILER=array` (في `phpunit.xml`) وتلتقط الرمز من الإشعار:

```php
Notification::fake();
// ...
Notification::assertSentTo($user, PasswordResetCodeNotification::class, function ($n) use (&$code) {
    $code = $n->code;
    return true;
});
```

هذا يتحقق من الإرسال والرمز **دون** الحاجة إلى SMTP حقيقي — وهو ما ينفّذه `tests/Feature/PasswordResetTest.php`.