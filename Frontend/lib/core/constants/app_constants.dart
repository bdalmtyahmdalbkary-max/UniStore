import 'package:flutter/material.dart';

/// Two-letter store configuration. `baseUrl` must point at the Laravel host.
abstract final class AppConstants {
  /// Override at build time:
  ///   flutter run --dart-define=API_BASE_URL=http://192.168.1.10:8000/api
  static const String apiBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://10.0.2.2:8000/api',
  );

  /// How long the animated splash stays before the routing decision. Kept short
  /// so the app feels instant while the brand animation still completes.
  static const Duration splashDuration = Duration(milliseconds: 1600);

  static const Duration requestTimeout = Duration(seconds: 20);

  static const String appName = 'UniStore';
  static const String appTagline = 'Smart University Store';
  static const String appVersion = '1.0.0';

  static const String supportEmail = 'support@unistore.app';

  /// Per-line cart ceiling. Matches `config('unistore.cart.max_quantity')` in
  /// Laravel so the stepper never offers a quantity the API will reject.
  static const int maxCartQuantity = 20;

  static const List<Locale> supportedLocales = [Locale('ar'), Locale('en')];
}