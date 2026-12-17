import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:unistore/core/constants/app_constants.dart';
import 'package:unistore/core/services/api_client.dart';
import 'package:unistore/core/services/session_storage.dart';
import 'package:unistore/core/state/app_state.dart';
import 'package:unistore/core/utils/app_localizations.dart';
import 'package:unistore/repositories/api_repository.dart';
import 'package:unistore/screens/auth/login_screen.dart';
import 'package:unistore/screens/onboarding/onboarding_screen.dart';

/// Tests run without a Laravel server: every HTTP call goes through
/// `MockClient` and every preference through the in-memory SharedPreferences.
const Map<String, String> _jsonHeaders = {'content-type': 'application/json'};

Map<String, dynamic> _userJson({String email = 'student@unistore.app'}) => {
      'id': 1,
      'name': 'Sara AlQahtani',
      'email': email,
      'phone': '0555123456',
      'student_id': 'ST2026001',
      'university': 'King Saud University',
      'avatar_url': null,
      'locale': 'ar',
      'stats': {'favorites': 2, 'cart_items': 1},
    };

http.Response _success(dynamic data) => http.Response(
      jsonEncode({'success': true, 'code': 'ok', 'message': '', 'data': data}),
      200,
      headers: _jsonHeaders,
    );

http.Response _failure(int status, String code, String message, [Map<String, dynamic>? errors]) =>
    http.Response(
      jsonEncode({
        'success': false,
        'code': code,
        'message': message,
        if (errors != null) 'errors': errors,
      }),
      status,
      headers: _jsonHeaders,
    );

ApiClient _client(Future<http.Response> Function(http.Request) handler) =>
    ApiClient(client: MockClient(handler), baseUrl: 'http://api.test/api');

/// Responses a signed-in shell needs right after login.
Future<http.Response> Function(http.Request) _sessionHandler({
  Map<String, dynamic>? cart,
  Map<String, dynamic>? home,
}) {
  return (http.Request request) async {
    switch (request.url.path) {
      case '/api/auth/login':
        return _success({'token': 'token-1', 'token_type': 'Bearer', 'user': _userJson()});
      case '/api/cart':
        return _success(cart ?? {'items': [], 'summary': {'items_count': 0, 'subtotal': 0, 'currency': 'SAR'}});
      case '/api/home':
        return _success(home ?? {'categories': [], 'featured': [], 'newest': [], 'popular': []});
      case '/api/profile':
        return _success(_userJson());
      default:
        return _success(null);
    }
  };
}

Widget _wrap(AppState state, Widget child) => AppScope(
      state: state,
      child: MaterialApp(
        locale: const Locale('en'),
        supportedLocales: AppConstants.supportedLocales,
        localizationsDelegates: const [
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        home: child,
      ),
    );

/// The auth forms are taller than the default 800x600 test surface.
void _useTallSurface(WidgetTester tester) {
  tester.view.physicalSize = const Size(1200, 2400);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

Future<AppState> _stateWith(ApiClient client, {Map<String, Object> prefs = const {}}) async {
  SharedPreferences.setMockInitialValues(prefs);
  return AppState(
    repository: ApiRepository(client: client),
    storage: SessionStorage(),
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('ApiClient', () {
    test('unwraps data and meta from the Laravel envelope', () async {
      final client = _client((request) async => http.Response(
            jsonEncode({
              'success': true,
              'code': 'list.ok',
              'data': {'items': [], 'total': 0},
              'meta': {'current_page': 2, 'last_page': 3, 'total': 24},
            }),
            200,
            headers: _jsonHeaders,
          ));

      final envelope = await client.getEnvelope('/products', query: {'page': 2});

      expect(envelope.data, isA<Map<String, dynamic>>());
      expect(envelope.meta['current_page'], 2);
      expect(envelope.meta['last_page'], 3);
    });

    test('turns a 422 into field-level errors the forms can display', () async {
      final client = _client((request) async => _failure(
            422,
            'validation.failed',
            'The submitted data is invalid.',
            {
              'email': ['The email has already been taken.'],
            },
          ));

      await expectLater(
        client.post('/auth/register', body: {'email': 'taken@unistore.app'}),
        throwsA(isA<ApiException>()
            .having((e) => e.statusCode, 'statusCode', 422)
            .having((e) => e.errorFor('email'), 'field message', 'The email has already been taken.')
            .having((e) => e.isNetworkError, 'isNetworkError', isFalse)),
      );
    });

    test('attaches the bearer token to authenticated calls', () async {
      String? authorization;
      final client = _client((request) async {
        authorization = request.headers['Authorization'];
        return _success(_userJson());
      });

      client.setToken('token-42');
      await client.get('/profile');

      expect(authorization, 'Bearer token-42');
    });

    test('flags transport failures as network errors', () async {
      final client = _client((request) async => throw http.ClientException('offline'));

      await expectLater(
        client.get('/home'),
        throwsA(isA<ApiException>()
            .having((e) => e.isNetworkError, 'isNetworkError', isTrue)
            .having((e) => e.code, 'code', 'network.failed')),
      );
    });
  });

  group('LoginScreen', () {
    testWidgets('rejects empty fields before any network call', (tester) async {
      _useTallSurface(tester);
      var requests = 0;
      final client = _client((request) async {
        requests++;
        return _success(null);
      });
      final state = await _stateWith(client);

      await tester.pumpWidget(_wrap(state, const LoginScreen()));
      await tester.tap(find.byType(FilledButton).first);
      await tester.pump();

      expect(find.text('Please enter your email'), findsOneWidget);
      expect(find.text('Please enter your password'), findsOneWidget);
      expect(requests, 0);
      expect(state.isAuthenticated, isFalse);
    });

    testWidgets('password eye toggles the obscure flag', (tester) async {
      _useTallSurface(tester);
      final state = await _stateWith(_client(_sessionHandler()));

      await tester.pumpWidget(_wrap(state, const LoginScreen()));

      expect(find.byTooltip('Show password'), findsOneWidget);
      await tester.tap(find.byTooltip('Show password'));
      await tester.pump();

      expect(find.byTooltip('Hide password'), findsOneWidget);
    });

    testWidgets('a successful login stores the token and opens the shell', (tester) async {
      _useTallSurface(tester);
      final state = await _stateWith(_client(_sessionHandler()));

      await tester.pumpWidget(_wrap(state, const LoginScreen()));

      await tester.enterText(find.byType(TextFormField).at(0), 'student@unistore.app');
      await tester.enterText(find.byType(TextFormField).at(1), 'Password123');
      await tester.tap(find.byType(FilledButton).first);

      // Bounded pumps: the skeleton placeholders animate forever, so
      // `pumpAndSettle` would never settle once the shell is on screen.
      await tester.pump();
      for (var i = 0; i < 4; i++) {
        await tester.pump(const Duration(milliseconds: 250));
      }

      expect(state.isAuthenticated, isTrue);
      expect(state.repository.token, 'token-1');
      expect(await state.readToken(), 'token-1');
      expect(await state.hasCompletedOnboarding(), isFalse);
      expect(find.byType(NavigationBar), findsOneWidget);
    });

    testWidgets('a 422 from Laravel is shown above the form', (tester) async {
      _useTallSurface(tester);
      var calls = 0;
      final client = _client((request) async {
        calls++;
        return _failure(422, 'validation.failed', 'The submitted data is invalid.', {
          'email': ['The email is incorrect.'],
        });
      });
      final state = await _stateWith(client);

      await tester.pumpWidget(_wrap(state, const LoginScreen()));

      await tester.enterText(find.byType(TextFormField).at(0), 'student@unistore.app');
      await tester.enterText(find.byType(TextFormField).at(1), 'Password123');
      await tester.tap(find.byType(FilledButton).first);
      await tester.pumpAndSettle();

      expect(calls, 1);
      expect(find.text('The email is incorrect.'), findsOneWidget);
      expect(state.isAuthenticated, isFalse);
    });
  });

  group('AppState session', () {
    test('restores a cached session so the splash can route to Home', () async {
      final state = await _stateWith(
        _client((request) async => _success(_userJson())),
        prefs: {
          'unistore.token': 'token-9',
          'unistore.user': jsonEncode(_userJson()),
          'unistore.onboarding_completed': true,
        },
      );

      await state.restorePreferences();

      expect(state.isAuthenticated, isTrue);
      expect(state.repository.token, 'token-9');
      expect(await state.hasCompletedOnboarding(), isTrue);
    });

    test('ignores a corrupt cached user instead of crashing', () async {
      final state = await _stateWith(
        _client((request) async => _success(null)),
        prefs: {'unistore.token': 'token-9', 'unistore.user': '{not-json'},
      );

      await state.restorePreferences();

      expect(state.isAuthenticated, isFalse);
    });

    test('logout revokes the server token and wipes the local session', () async {
      String? authorization;
      final client = _client((request) async {
        if (request.url.path == '/api/auth/logout') {
          authorization = request.headers['Authorization'];
          return _success(null);
        }
        return _success(_userJson());
      });
      final state = await _stateWith(
        client,
        prefs: {
          'unistore.token': 'token-3',
          'unistore.user': jsonEncode(_userJson()),
          'unistore.onboarding_completed': true,
        },
      );

      await state.restorePreferences();
      await state.logout();

      expect(authorization, 'Bearer token-3');
      expect(state.isAuthenticated, isFalse);
      expect(state.repository.token, isNull);
      expect(await state.readToken(), isNull);
      // Onboarding must not replay after a logout.
      expect(await state.hasCompletedOnboarding(), isTrue);
    });

    test('a 401 on a guarded call ends the session', () async {
      final client = _client((request) async {
        if (request.url.path == '/api/profile') {
          return _failure(401, 'auth.unauthenticated', 'Authentication is required.');
        }
        return _success(_userJson());
      });
      final state = await _stateWith(
        client,
        prefs: {'unistore.token': 'stale', 'unistore.user': jsonEncode(_userJson())},
      );

      await state.restorePreferences();
      await state.validateSession();

      expect(state.isAuthenticated, isFalse);
      expect(await state.readToken(), isNull);
    });
  });

  group('Password reset API', () {
    test('verify-code returns the single-use reset token', () async {
      final client = _client((request) async {
        expect(request.url.path, '/api/auth/verify-code');
        expect(jsonDecode(request.body)['code'], '482913');
        return _success({'reset_token': 'reset-token-abc', 'expires_in_minutes': 15});
      });
      final repository = ApiRepository(client: client);

      final token = await repository.verifyCode(email: 'student@unistore.app', code: '482913');

      expect(token, 'reset-token-abc');
    });

    test('reset-password sends the new password twice for confirmation', () async {
      final client = _client((request) async {
        expect(request.url.path, '/api/auth/reset-password');
        final body = jsonDecode(request.body) as Map<String, dynamic>;
        expect(body['reset_token'], 'reset-token-abc');
        expect(body['password'], 'NewPassword123');
        expect(body['password_confirmation'], 'NewPassword123');
        expect(request.headers['Authorization'], isNull);
        return _success(null);
      });
      final repository = ApiRepository(client: client);

      await repository.resetPassword(
        email: 'student@unistore.app',
        resetToken: 'reset-token-abc',
        password: 'NewPassword123',
      );
    });

    test('a missing reset token is reported instead of silently ignored', () async {
      final repository = ApiRepository(
        client: _client((request) async => _success({'expires_in_minutes': 15})),
      );

      await expectLater(
        repository.verifyCode(email: 'student@unistore.app', code: '482913'),
        throwsA(isA<ApiException>().having((e) => e.code, 'code', 'reset.missing_token')),
      );
    });
  });

  group('OnboardingScreen', () {
    testWidgets('three pages then Get Started persists the flag', (tester) async {
      _useTallSurface(tester);
      final state = await _stateWith(_client((request) async => _success(null)));

      await tester.pumpWidget(_wrap(state, const OnboardingScreen()));

      expect(find.text('Welcome to UniStore'), findsOneWidget);
      await tester.tap(find.byType(FilledButton).first);
      await tester.pumpAndSettle();
      expect(find.text('Browse and search with ease'), findsOneWidget);

      await tester.tap(find.byType(FilledButton).first);
      await tester.pumpAndSettle();
      expect(find.text('Get Started'), findsWidgets);

      await tester.tap(find.byType(FilledButton).first);
      await tester.pumpAndSettle();

      expect(await state.hasCompletedOnboarding(), isTrue);
      expect(find.byType(LoginScreen), findsOneWidget);
    });

    testWidgets('skip finishes the walkthrough immediately', (tester) async {
      _useTallSurface(tester);
      final state = await _stateWith(_client((request) async => _success(null)));

      await tester.pumpWidget(_wrap(state, const OnboardingScreen()));
      await tester.tap(find.text('Skip'));
      await tester.pumpAndSettle();

      expect(await state.hasCompletedOnboarding(), isTrue);
    });
  });
}
