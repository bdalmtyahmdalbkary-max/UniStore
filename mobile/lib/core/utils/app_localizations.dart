import 'package:flutter/material.dart';

/// Minimal AR/EN localisation without code generation.
///
/// Keys are grouped by screen. Arabic is the default locale; English is fully
/// translated so the app can be switched at runtime from the profile screen.
class AppLocalizations {
  const AppLocalizations(this.locale);

  final Locale locale;

  static const LocalizationsDelegate<AppLocalizations> delegate = _AppLocalizationsDelegate();

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  bool get isArabic => locale.languageCode == 'ar';

  String _t(String ar, String en) => isArabic ? ar : en;

  // ── App / shared ────────────────────────────────────────────────────────────
  String get appName => _t('يوني ستور', 'UniStore');
  String get appTagline => _t('متجرك الجامعي الذكي', 'Smart University Store');
  String get retry => _t('إعادة المحاولة', 'Retry');
  String get cancel => _t('إلغاء', 'Cancel');
  String get save => _t('حفظ', 'Save');
  String get search => _t('بحث', 'Search');
  String get seeAll => _t('عرض الكل', 'See all');
  String get loading => _t('جارٍ التحميل…', 'Loading…');
  String get somethingWentWrong => _t('حدث خطأ غير متوقع', 'Something went wrong');
  String get noInternet => _t('لا يوجد اتصال بالإنترنت. تحقق من الشبكة وأعد المحاولة.',
      'No internet connection. Check your network and try again.');
  String get serverUnreachable =>
      _t('تعذّر الاتصال بالخادم. تأكد من تشغيل Laravel.', 'Cannot reach the server. Make sure Laravel is running.');
  String get sessionExpired => _t('انتهت صلاحية الجلسة. سجّل الدخول مرة أخرى.',
      'Your session expired. Please sign in again.');
  String get emptyGeneric => _t('لا توجد بيانات لعرضها.', 'Nothing to show yet.');

  // ── Splash / onboarding ────────────────────────────────────────────────────
  String get onboardingTitle1 => _t('مرحباً بك في يوني ستور', 'Welcome to UniStore');
  String get onboardingBody1 => _t(
        'كل ما تحتاجه لجامعتك في تطبيق واحد: أدوات، أجهزة، قرطاسية وأكثر.',
        'Everything you need for university in one app: tools, devices, stationery and more.',
      );
  String get onboardingTitle2 => _t('تصفّح وابحث بسهولة', 'Browse and search with ease');
  String get onboardingBody2 => _t(
        'صنّفات منظمة، بحث فوري، وتفاصيل واضحة لكل منتج مع حالة التوفّر.',
        'Tidy categories, instant search and clear details for every product with live stock status.',
      );
  String get onboardingTitle3 => _t('ابدأ رحلتك الآن', 'Start your journey now');
  String get onboardingBody3 => _t(
        'احفظ منتجاتك المفضلة، وتابع طلباتك من أي مكان. نحن هنا لخدمتك.',
        'Save your favourite products and keep your orders organised from anywhere.',
      );
  String get next => _t('التالي', 'Next');
  String get skip => _t('تخطي', 'Skip');
  String get getStarted => _t('ابدأ الآن', 'Get Started');
  String get feature1 => _t('منتجات جامعية أصلية', 'Authentic campus products');
  String get feature2 => _t('توصيل سريع داخل الحرم', 'Fast delivery on campus');
  String get feature3 => _t('مفضلة وحفظ سهل', 'Favourites saved for you');

  // ── Auth ───────────────────────────────────────────────────────────────────
  String get welcomeBack => _t('أهلاً بعودتك', 'Welcome back');
  String get loginSubtitle => _t('سجّل الدخول لمتابعة التسوق', 'Sign in to continue shopping');
  String get createAccountTitle => _t('إنشاء حساب جديد', 'Create your account');
  String get createAccountSubtitle =>
      _t('انضم إلى يوني ستور واستمتع بتجربة تسوق أسهل', 'Join UniStore for a smoother campus shopping experience');
  String get name => _t('الاسم الكامل', 'Full name');
  String get email => _t('البريد الإلكتروني', 'Email');
  String get password => _t('كلمة المرور', 'Password');
  String get confirmPassword => _t('تأكيد كلمة المرور', 'Confirm password');
  String get newPassword => _t('كلمة المرور الجديدة', 'New password');
  String get login => _t('تسجيل الدخول', 'Login');
  String get logout => _t('تسجيل الخروج', 'Logout');
  String get createAccount => _t('إنشاء الحساب', 'Create Account');
  String get forgotPassword => _t('نسيت كلمة المرور؟', 'Forgot password?');
  String get noAccount => _t('ليس لديك حساب؟', "Don't have an account?");
  String get haveAccount => _t('لديك حساب بالفعل؟', 'Already have an account?');
  String get signUpLink => _t('إنشاء حساب', 'Sign up');
  String get signInLink => _t('تسجيل الدخول', 'Sign in');
  String get showPassword => _t('إظهار كلمة المرور', 'Show password');
  String get hidePassword => _t('إخفاء كلمة المرور', 'Hide password');

  String get errNameRequired => _t('الرجاء إدخال الاسم', 'Please enter your name');
  String get errNameShort => _t('الاسم يجب أن يكون 3 أحرف على الأقل', 'Name must be at least 3 characters');
  String get errEmailRequired => _t('الرجاء إدخال البريد الإلكتروني', 'Please enter your email');
  String get errEmailInvalid => _t('البريد الإلكتروني غير صحيح', 'Enter a valid email address');
  String get errPasswordRequired => _t('الرجاء إدخال كلمة المرور', 'Please enter your password');
  String get errPasswordWeak =>
      _t('كلمة المرور يجب أن تكون 8 أحرف وتحتوي أرقاماً وحروفاً', 'Use 8+ characters with letters and numbers');
  String get errPasswordMismatch => _t('كلمتا المرور غير متطابقتين', 'Passwords do not match');
  String get errCodeRequired => _t('الرجاء إدخال رمز التحقق', 'Please enter the verification code');
  String get errCodeLength => _t('الرمز يجب أن يكون 6 أرقام', 'The code must be 6 digits');

  // ── Forgot password / OTP ──────────────────────────────────────────────────
  String get forgotTitle => _t('استعادة كلمة المرور', 'Reset your password');
  String get forgotSubtitle => _t(
        'أدخل بريدك الإلكتروني وسنرسل لك رمز تحقق.',
        'Enter your email and we will send you a verification code.',
      );
  String get sendCode => _t('إرسال الرمز', 'Send code');
  String get verifyTitle => _t('رمز التحقق', 'Verification code');
  String get verifySubtitle => _t(
        'أدخل الرمز المكوّن من 6 أرقام المرسل إلى بريدك.',
        'Enter the 6-digit code we sent to your email.',
      );
  String get verificationCode => _t('رمز التحقق', 'Verification code');
  String get verify => _t('تحقق', 'Verify');
  String get resendCode => _t('إعادة إرسال الرمز', 'Resend code');
  String get codeSent => _t('تم إرسال رمز التحقق إلى بريدك الإلكتروني.', 'A verification code was sent to your email.');
  String get codeVerified => _t('تم التحقق بنجاح. أدخل كلمة المرور الجديدة.', 'Verified. Please set a new password.');
  String get resetPassword => _t('إعادة تعيين كلمة المرور', 'Reset password');
  String get resetSuccess =>
      _t('تم تحديث كلمة المرور. يمكنك تسجيل الدخول الآن.', 'Password updated. You can sign in now.');
  String get changeEmail => _t('تغيير البريد', 'Change email');

  // ── Home ───────────────────────────────────────────────────────────────────
  String greeting(String name) => _t('مرحباً، $name 👋', 'Hello, $name 👋');
  String get homeSubtitle => _t('ماذا تحتاج اليوم؟', 'What do you need today?');
  String get searchHint => _t('ابحث عن منتج أو تصنيف…', 'Search products or categories…');
  String get categories => _t('التصنيفات', 'Categories');
  String get featured => _t('منتجات مميزة', 'Featured products');
  String get newest => _t('أحدث المنتجات', 'Newest arrivals');
  String get popular => _t('الأكثر طلباً', 'Best sellers');
  String get allProducts => _t('كل المنتجات', 'All products');
  String get noProducts => _t('لا توجد منتجات مطابقة.', 'No matching products.');
  String get noProductsHint => _t('جرّب كلمة بحث أخرى أو تصنيفاً مختلفاً.', 'Try another keyword or a different category.');

  // ── Product ────────────────────────────────────────────────────────────────
  String get productDetails => _t('تفاصيل المنتج', 'Product details');
  String get description => _t('الوصف', 'Description');
  String get availability => _t('التوفّر', 'Availability');
  String get inStock => _t('متوفر', 'In stock');
  String get outOfStock => _t('غير متوفر', 'Out of stock');
  String get unitsLeft => _t('قطعة متبقية', 'units left');
  String get addToFavorites => _t('أضف إلى المفضلة', 'Add to favourites');
  String get removeFromFavorites => _t('إزالة من المفضلة', 'Remove from favourites');
  String get addToCart => _t('أضف إلى السلة', 'Add to cart');
  String get addedToCart => _t('تمت الإضافة إلى السلة.', 'Added to your cart.');
  String get addedToFavorites => _t('تمت الإضافة إلى المفضلة.', 'Added to favourites.');
  String get removedFromFavorites => _t('تمت الإزالة من المفضلة.', 'Removed from favourites.');
  String get relatedProducts => _t('منتجات مشابهة', 'Related products');
  String get reviews => _t('تقييم', 'reviews');
  String get sold => _t('مبيعة', 'sold');
  String get off => _t('خصم', 'OFF');

  // ── Favorites / cart ───────────────────────────────────────────────────────
  String get favorites => _t('المفضلة', 'Favorites');
  String get favoritesEmpty => _t('لا توجد منتجات في المفضلة بعد.', 'Your favourites list is empty.');
  String get favoritesEmptyHint =>
      _t('اضغط على القلب في أي منتج لحفظه هنا.', 'Tap the heart on any product to save it here.');
  String get browseProducts => _t('تصفّح المنتجات', 'Browse products');
  String get cart => _t('السلة', 'Cart');
  String get cartEmpty => _t('سلتك فارغة.', 'Your cart is empty.');
  String get subtotal => _t('المجموع الفرعي', 'Subtotal');
  String get items => _t('عناصر', 'items');
  String get remove => _t('إزالة', 'Remove');

  // ── Profile ────────────────────────────────────────────────────────────────
  String get profile => _t('حسابي', 'Profile');
  String get editProfile => _t('تعديل بيانات الحساب', 'Edit account details');
  String get editProfileHint => _t('حدّث اسمك وبياناتك الجامعية', 'Update your name and campus details');
  String get settings => _t('إعدادات التطبيق', 'App settings');
  String get language => _t('اللغة', 'Language');
  String get arabic => _t('العربية', 'Arabic');
  String get english => _t('الإنجليزية', 'English');
  String get darkMode => _t('الوضع الليلي', 'Dark mode');
  String get appInfo => _t('معلومات التطبيق', 'App information');
  String get version => _t('الإصدار', 'Version');
  String get phone => _t('رقم الجوال', 'Phone');
  String get studentId => _t('الرقم الجامعي', 'Student ID');
  String get university => _t('الجامعة', 'University');
  String get optional => _t('اختياري', 'Optional');
  String get savedSuccessfully => _t('تم الحفظ بنجاح.', 'Saved successfully.');
  String get logoutConfirmTitle => _t('تسجيل الخروج', 'Logout');
  String get logoutConfirmBody =>
      _t('هل أنت متأكد أنك تريد تسجيل الخروج من حسابك؟', 'Are you sure you want to sign out of your account?');
  String get aboutBody => _t(
        'يوني ستور تطبيق جامعي لعرض وشراء المستلزمات الجامعية، مبني بـ Flutter وواجهة Laravel REST API وقاعدة بيانات MySQL.',
        'UniStore is a campus store app built with Flutter, a Laravel REST API and a MySQL database.',
      );

  // ── Bottom navigation ──────────────────────────────────────────────────────
  String get navHome => _t('الرئيسية', 'Home');
  String get navFavorites => _t('المفضلة', 'Favorites');
  String get navCart => _t('السلة', 'Cart');
  String get navProfile => _t('حسابي', 'Profile');
}

class _AppLocalizationsDelegate extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  bool isSupported(Locale locale) => ['ar', 'en'].contains(locale.languageCode);

  @override
  Future<AppLocalizations> load(Locale locale) async => AppLocalizations(locale);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}