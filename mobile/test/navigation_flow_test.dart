import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:unistore/core/state/app_state.dart';
import 'package:unistore/screens/auth/login_screen.dart';
import 'package:unistore/screens/home/main_shell.dart';
import 'package:unistore/screens/onboarding/onboarding_screen.dart';
import 'package:unistore/screens/splash/splash_screen.dart';

import 'support/test_harness.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() => SharedPreferences.setMockInitialValues({}));

  /// Splash waits 1600 ms by design, so the test advances the clock.
  Future<void> settleSplash(WidgetTester tester) async {
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 1700));
    await tester.pumpAndSettle();
  }

  group('Splash routing (SharedPreferences state)', () {
    testWidgets('first launch goes to onboarding', (tester) async {
      final state = buildState(FakeBackend());
      await state.restorePreferences();

      await tester.pumpWidget(wrapApp(const SplashScreen(), state));
      await settleSplash(tester);

      expect(find.byType(OnboardingScreen), findsOneWidget);
    });

    testWidgets('completed onboarding without a session goes to login', (tester) async {
      SharedPreferences.setMockInitialValues({'unistore.onboarding_completed': true});
      final state = buildState(FakeBackend());
      await state.restorePreferences();

      await tester.pumpWidget(wrapApp(const SplashScreen(), state));
      await settleSplash(tester);

      expect(find.byType(LoginScreen), findsOneWidget);
    });

    testWidgets('a stored session goes straight to the shell', (tester) async {
      final bootstrap = buildState(FakeBackend());
      await bootstrap.restorePreferences();
      await bootstrap.login(email: 'student@unistore.app', password: 'Password123');
      await bootstrap.completeOnboarding();

      // A new AppState reading the same SharedPreferences simulates a relaunch.
      final relaunched = buildState(FakeBackend());
      await relaunched.restorePreferences();

      await tester.pumpWidget(wrapApp(const SplashScreen(), relaunched));
      await settleSplash(tester);

      expect(find.byType(MainShell), findsOneWidget);
    });
  });

  group('Onboarding', () {
    testWidgets('walks three pages and persists completion', (tester) async {
      final state = buildState(FakeBackend());
      await state.restorePreferences();

      await tester.pumpWidget(wrapApp(const OnboardingScreen(), state));
      await tester.pumpAndSettle();

      expect(find.text('Welcome to UniStore'), findsOneWidget);
      expect(await state.hasCompletedOnboarding(), isFalse);

      await tester.tap(find.widgetWithText(FilledButton, 'Next'));
      await tester.pumpAndSettle();
      expect(find.text('Browse and search with ease'), findsOneWidget);

      await tester.tap(find.widgetWithText(FilledButton, 'Next'));
      await tester.pumpAndSettle();
      expect(find.text('Start your journey now'), findsOneWidget);

      await tester.tap(find.widgetWithText(FilledButton, 'Get Started'));
      await tester.pumpAndSettle();

      expect(await state.hasCompletedOnboarding(), isTrue);
      expect(find.byType(LoginScreen), findsOneWidget);
    });

    testWidgets('skip also records completion', (tester) async {
      final state = buildState(FakeBackend());
      await state.restorePreferences();

      await tester.pumpWidget(wrapApp(const OnboardingScreen(), state));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Skip'));
      await tester.pumpAndSettle();

      expect(await state.hasCompletedOnboarding(), isTrue);
      expect(find.byType(LoginScreen), findsOneWidget);
    });
  });

  group('Signed-in shell', () {
    Future<AppState> pumpShell(WidgetTester tester, FakeBackend backend) async {
      final state = buildState(backend);
      await state.restorePreferences();
      await state.login(email: 'student@unistore.app', password: 'Password123');

      await tester.pumpWidget(wrapApp(const MainShell(), state));
      await tester.pumpAndSettle();
      return state;
    }

    testWidgets('exposes four bottom navigation destinations with API data on Home',
        (tester) async {
      final backend = FakeBackend();
      await pumpShell(tester, backend);

      final nav = find.byType(NavigationBar);
      expect(nav, findsOneWidget);
      expect(find.descendant(of: nav, matching: find.text('Home')), findsOneWidget);
      expect(find.descendant(of: nav, matching: find.text('Favorites')), findsOneWidget);
      expect(find.descendant(of: nav, matching: find.text('Cart')), findsOneWidget);
      expect(find.descendant(of: nav, matching: find.text('Profile')), findsOneWidget);

      expect(backend.calls, contains('GET /home'));
      expect(find.text('Graphing Calculator CX'), findsWidgets);
    });

    testWidgets('switches tabs without losing the session', (tester) async {
      final backend = FakeBackend();
      final state = await pumpShell(tester, backend);

      await tester.tap(find.descendant(
        of: find.byType(NavigationBar),
        matching: find.text('Profile'),
      ));
      await tester.pumpAndSettle();

      expect(find.text('Sara Alharbi'), findsWidgets);
      expect(state.isAuthenticated, isTrue);
    });

    testWidgets('a revoked token returns the student to Login', (tester) async {
      // Signed in, then the API starts rejecting the token.
      final state = buildState(FakeBackend());
      await state.restorePreferences();
      await state.login(email: 'student@unistore.app', password: 'Password123');

      final staleState = buildState(FakeBackend(staleToken: true));
      await staleState.restorePreferences();

      await tester.pumpWidget(wrapApp(const MainShell(), staleState));
      await tester.pumpAndSettle();

      expect(find.byType(LoginScreen), findsOneWidget);
      expect(staleState.isAuthenticated, isFalse);
    });

    testWidgets('logout clears the token from SharedPreferences', (tester) async {
      final backend = FakeBackend();
      final state = await pumpShell(tester, backend);

      expect((await SharedPreferences.getInstance()).getString('unistore.token'), 'demo-token');

      await state.logout();
      await tester.pumpAndSettle();

      expect(state.isAuthenticated, isFalse);
      expect(backend.calls, contains('POST /auth/logout'));
      expect((await SharedPreferences.getInstance()).getString('unistore.token'), isNull);
      expect(await state.readToken(), isNull);
    });
  });
}