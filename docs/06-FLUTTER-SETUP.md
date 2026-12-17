# تشغيل Flutter والأيقونة

## ١. المتطلبات

```bash
flutter --version     # 3.19+ (Dart 3.4+)
flutter doctor        # يجب أن تظهر ✓ لأدوات Android
flutter devices       # محاكي أو جهاز متصل
```

## ٢. التثبيت

```bash
cd Frontend
flutter pub get
```

الحزم الأساسية المطلوبة في `pubspec.yaml`:

```yaml
dependencies:
  http: ^1.2.2
  shared_preferences: ^2.3.2
  flutter_localizations:
    sdk: flutter

dev_dependencies:
  flutter_launcher_icons: ^0.14.1
  flutter_native_splash: ^2.4.1
```

## ٣. عنوان الـAPI (مهم)

العنوان يُمرَّر وقت البناء ولا يُخزَّن في الكود:

```bash
# محاكي Android
flutter run --dart-define=API_BASE_URL=http://10.0.2.2:8000/api

# جهاز حقيقي على نفس الشبكة
flutter run --dart-define=API_BASE_URL=http://192.168.1.10:8000/api
```

> `localhost` على الهاتف يشير إلى الهاتف نفسه، لا إلى حاسوبك. استخدم `10.0.2.2` في محاكي Android أو IP حاسوبك على الجهاز الحقيقي.

بديل دائم — ملف `android/app/src/main/res/values/strings.xml` غير مطلوب؛ يكفي تعديل القيمة الافتراضية في:

`lib/core/constants/app_constants.dart`

```dart
static const String apiBaseUrl = String.fromEnvironment(
  'API_BASE_URL',
  defaultValue: 'http://10.0.2.2:8000/api',
);
```

### السماح بـ HTTP (للتطوير)

`android/app/src/main/AndroidManifest.xml` داخل `<application …>` مضبوط مسبقاً على:

```xml
android:usesCleartextTraffic="true"
```

> في الإنتاج استخدم HTTPS واحذف هذا السماح.

## ٤. أيقونة التطبيق (إلزامي)

الأيقونة الجاهزة: `assets/icon/app_icon.png` (مولّدة خاصة بـUniStore، وليست أيقونة Flutter الافتراضية).

```bash
dart run flutter_launcher_icons
```

مخرجات متوقعة:

```
✓ Overwriting default launcher icons with your own!
✓ Creating adaptive launcher icons for Android
```

> الأيقونات مولّدة بالفعل داخل `android/app/src/main/res/mipmap-*`، لذا يعمل التطبيق حتى قبل تشغيل الأمر.

الإعداد في `pubspec.yaml`:

```yaml
flutter_launcher_icons:
  android: "launcher_icon"
  ios: false
  image_path: "assets/icon/app_icon.png"
  min_sdk_android: 21
  adaptive_icon_background: "#1F2A6B"
  adaptive_icon_foreground: "assets/icon/app_icon.png"
```

التحقق من عدم بقاء الأيقونة الافتراضية:

```bash
grep -r "ic_launcher" android/app/src/main/AndroidManifest.xml
# android:icon="@mipmap/launcher_icon"
```

## ٥. Splash الأصلي

```bash
dart run flutter_native_splash:create
```

يُنشئ شاشة إقلاع بلون الهوية قبل تحميل Flutter، ثم تظهر شاشة `SplashScreen` المتحركة داخل التطبيق.

## ٦. التشغيل

```bash
flutter run
```

> مجلد `android/` مضمّن كاملاً في المشروع (Gradle Wrapper + Manifest + `MainActivity.kt` + الموارد + الأيقونات)، فلا حاجة إلى `flutter create` إطلاقاً. تشغيل `flutter create .` قد يستبدل ملفات المنصّة الموجودة — تجنّبه.

### مصفوفة الإصدارات في `android/`

| المكوّن | الإصدار | ملاحظة |
|---------|---------|--------|
| Gradle | 8.7 | `gradle/wrapper/gradle-wrapper.properties` |
| Android Gradle Plugin | 8.3.2 | يتطلب Gradle ≥ 8.4 و JDK 17 |
| Kotlin | 1.9.24 | `settings.gradle` |
| Java / jvmTarget | 17 | AGP 8.x يرفض ما دونه |
| compileSdk / targetSdk | من Flutter SDK | `flutter.compileSdkVersion` |
| minSdk | 21 | `app/build.gradle` |
| applicationId | `com.unistore.app` | مطابق لـ`namespace` وحزمة `MainActivity.kt` |

**ملفات الـWrapper مضمّنة ومتتبَّعة في Git:** `gradlew` و`gradlew.bat` و`gradle/wrapper/gradle-wrapper.jar` (تم التحقق من بصمتها SHA-256 مقابل `services.gradle.org`). لا تحذفها من `.gitignore`.

## ٧. البناء

```bash
# APK للتجربة (غير موقّع للنشر)
flutter build apk --debug --dart-define=API_BASE_URL=http://192.168.1.10:8000/api

# APK release محلي
flutter build apk --release --dart-define=API_BASE_URL=https://api.yourhost.com/api

# App Bundle (يتطلب توقيعاً عبر Play Console)
flutter build appbundle --release
```

> نشر التطبيق على Google Play أو توقيع نسخة متجر غير مضمّن في هذا التسليم.

**التحقق من بيئة البناء أولاً:**

```bash
flutter doctor -v      # يجب أن تظهر ✓ لـ Flutter و Android toolchain
java -version          # يجب أن يكون 17
```

## ٨. هيكل التنقّل

```
SplashScreen
 ├─ لم يكتمل Onboarding → OnboardingScreen → LoginScreen
 ├─ أكمل Onboarding وليس مسجلاً → LoginScreen
 └─ مسجّل الدخول (توكن محفوظ) → MainShell
                                  ├── HomeScreen
                                  ├── FavoritesScreen
                                  ├── CartScreen
                                  └── ProfileScreen
```

## ٩. الأصول والصور

- أيقونة التطبيق: `assets/icon/app_icon.png` (مدرجة في `pubspec.yaml`).
- صور المنتجات تأتي من الـAPI (`image_url`) وتُخزَّن في `backend/public/products/` — لا صور منتجات ثابتة في التطبيق.

## ١٠. مشاكل شائعة

| المشكلة | الحل |
|---------|------|
| `SocketException: Connection refused` | الـBackend غير مشغّل أو `API_BASE_URL` خاطئ (استخدم `10.0.2.2` من المحاكي) |
| الصور لا تظهر | تأكد من `APP_URL` في `.env` وأن الصور موجودة في `backend/public/products` |
| `ClientException: Cleartext HTTP not permitted` | أضف `usesCleartextTraffic` أو استخدم HTTPS |
| الأيقونة لم تتغير | أعد `dart run flutter_launcher_icons` و`flutter clean` ثم أعد البناء |
| خط عربي غير واضح | أضف ملف `Cairo.ttf` إلى `assets/fonts` وسجّله في `pubspec.yaml: fonts:` |
| Gradle sync يفشل | تأكد من JDK 17: `flutter doctor -v`، ثم `flutter clean && flutter pub get` |
| `Unsupported class file major version` | JDK أعلى/أدنى من 17 — اضبط `JAVA_HOME` على JDK 17 |
| `Could not find gradle-wrapper.jar` | الملف مضمّن؛ تأكد أن `android/gradle/wrapper/gradle-wrapper.jar` موجود وليس متجاهَلاً في Git |
| `MinSdkVersion` / `compileSdk` قديم | استخدم Flutter 3.27+ (المشروع يتطلب Dart ≥ 3.6) |