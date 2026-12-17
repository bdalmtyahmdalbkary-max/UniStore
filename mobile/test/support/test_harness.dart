import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:unistore/core/services/api_client.dart';
import 'package:unistore/core/services/session_storage.dart';
import 'package:unistore/core/state/app_state.dart';
import 'package:unistore/core/theme/app_theme.dart';
import 'package:unistore/core/utils/app_localizations.dart';
import 'package:unistore/repositories/api_repository.dart';

/// A scripted stand-in for the Laravel API.
///
/// Every request is matched on its path so the tests exercise the real
/// [ApiClient] decoding, the real [ApiRepository] mapping and the real widget
/// behaviour without any network access.
class FakeBackend {
  FakeBackend({
    this.loginFails = false,
    this.verifyCodeFails = false,
    this.staleToken = false,
  });

  final bool loginFails;
  final bool verifyCodeFails;

  /// When true every authenticated call answers 401, emulating a revoked token.
  final bool staleToken;

  final List<String> calls = <String>[];

  MockClient get client => MockClient((http.Request request) async {
        final route = request.url.path.replaceFirst(RegExp(r'^/api'), '');
        calls.add('${request.method} $route');

        if (staleToken && route != '/auth/login' && route != '/auth/register') {
          return _json(401, {
            'success': false,
            'code': 'auth.unauthenticated',
            'message': 'Unauthenticated.',
          });
        }

        if (route == '/auth/login') {
          if (loginFails) {
            return _json(401, {
              'success': false,
              'code': 'auth.invalid_credentials',
              'message': 'The email or password is incorrect.',
            });
          }
          return _json(200, _authPayload('demo-token'));
        }

        if (route == '/auth/register') {
          return _json(201, _authPayload('fresh-token'));
        }

        if (route == '/auth/logout') {
          return _json(200, {'success': true, 'code': 'auth.logged_out', 'data': null});
        }

        if (route == '/auth/forgot-password' || route == '/auth/resend-code') {
          return _json(200, {
            'success': true,
            'code': 'otp.sent',
            'message': 'We sent a verification code to your email.',
            'data': {'expires_in_minutes': 10},
          });
        }

        if (route == '/auth/verify-code') {
          if (verifyCodeFails) {
            return _json(422, {
              'success': false,
              'code': 'otp.invalid',
              'message': 'The verification code is incorrect. 4 attempt(s) remaining.',
              'errors': {
                'code': ['The verification code is incorrect.']
              },
            });
          }
          return _json(200, {
            'success': true,
            'code': 'otp.verified',
            'data': {'reset_token': 'reset-token', 'expires_in_minutes': 15},
          });
        }

        if (route == '/auth/reset-password') {
          return _json(200, {'success': true, 'code': 'password.reset', 'data': null});
        }

        if (route == '/profile' || route == '/home' || route.startsWith('/products') ||
            route == '/categories' || route == '/favorites' || route.startsWith('/cart')) {
          return _json(200, {'success': true, 'code': 'ok', 'data': _dataFor(route)});
        }

        return _json(404, {
          'success': false,
          'code': 'not_found',
          'message': 'No route matched ${request.url.path}.',
        });
      });

  /// Returns the `data` payload for [route]; list endpoints answer with a list,
  /// exactly like the Laravel `data` key.
  dynamic _dataFor(String route) {
    if (route == '/profile') return userJson();

    if (route == '/home') {
      return {
        'categories': [categoryJson()],
        'featured': [productJson()],
        'newest': [productJson()],
        'popular': <Map<String, dynamic>>[],
      };
    }

    if (route == '/categories') return <Map<String, dynamic>>[];

    if (route == '/favorites') {
      return {'items': <Map<String, dynamic>>[]};
    }

    if (route.startsWith('/cart')) {
      return {
        'items': <Map<String, dynamic>>[],
        'summary': {'items_count': 0, 'subtotal': 0, 'currency': 'SAR'},
      };
    }

    if (route.startsWith('/products')) {
      return {'items': [productJson()]};
    }

    return <String, dynamic>{};
  }

  Map<String, dynamic> _authPayload(String token) => {
        'success': true,
        'code': 'auth.ok',
        'data': {'token': token, 'user': userJson()},
      };

  static http.Response _json(int status, Map<String, dynamic> body) => http.Response(
        jsonEncode(body),
        status,
        headers: {'content-type': 'application/json'},
      );
}

/// A user payload shaped exactly like `UserResource` on the API.
Map<String, dynamic> userJson({
  int id = 1,
  String name = 'Sara Alharbi',
  String email = 'student@unistore.app',
  int favorites = 2,
  int cartItems = 3,
}) =>
    {
      'id': id,
      'name': name,
      'email': email,
      'phone': '+966500000000',
      'student_id': '44100123',
      'university': 'King Saud University',
      'avatar_url': null,
      'locale': 'en',
      'stats': {'favorites': favorites, 'cart_items': cartItems},
    };

Map<String, dynamic> categoryJson() => {
      'id': 3,
      'slug': 'electronics',
      'name': 'Electronics',
      'name_ar': 'الأجهزة الإلكترونية',
      'icon': 'laptop',
      'color': '#2F6FED',
      'products_count': 6,
    };

Map<String, dynamic> productJson({int id = 7, bool isFavorite = false}) => {
      'id': id,
      'slug': 'graphing-calculator-cx',
      'name': 'Graphing Calculator CX',
      'name_ar': 'آلة حاسبة بيانية CX',
      'description': 'Exam-ready graphing calculator.',
      'description_ar': 'آلة حاسبة بيانية جاهزة للاختبارات.',
      'price': 649,
      'old_price': 749,
      'currency': 'SAR',
      'image_url': 'http://localhost:8000/products/product-graphing-calculator.png',
      'stock': 24,
      'in_stock': true,
      'rating': 4.8,
      'reviews_count': 214,
      'sold_count': 512,
      'is_featured': true,
      'discount_percent': 13,
      'is_favorite': isFavorite,
      'category': categoryJson(),
    };

/// [AppState] wired to [backend] instead of the real network.
AppState buildState(FakeBackend backend, {SessionStorage? storage}) {
  final client = ApiClient(client: backend.client);
  return AppState(
    repository: ApiRepository(client: client),
    storage: storage ?? SessionStorage(),
  );
}

/// Wraps [home] in the same MaterialApp configuration the app ships with, in
/// English so assertions stay readable.
Widget wrapApp(Widget home, AppState state) {
  return AppScope(
    state: state,
    child: MaterialApp(
      locale: const Locale('en'),
      supportedLocales: const [Locale('ar'), Locale('en')],
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      theme: AppTheme.light(Brightness.light),
      home: home,
    ),
  );
}