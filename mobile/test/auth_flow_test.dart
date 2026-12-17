import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:unistore/core/state/app_state.dart';
import 'package:unistore/screens/auth/forgot_password_screen.dart';
import 'package:unistore/screens/auth/login_screen.dart';
import 'package:unistore/screens/auth/reset_password_screen.dart';
import 'package:unistore/screens/auth/sign_up_screen.dart';
import 'package:unistore/screens/auth/verify_code_screen.dart';
import 'package:unistore/screens/home/main_shell.dart';

import 'support/test_harness.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() => SharedPreferences.setMockInitialValues({}));

  const passwordField = 'Password';
  const confirmField = 'Confirm password';

  Future<AppState> pumpLogin(WidgetTester tester, FakeBackend backend) async {
    final state = buildState(backend);
    await state.restorePreferences();
    await tester.pumpWidget(wrapApp(const LoginScreen(), state));
    await tester.pumpAndSettle();
    return state;
  }

  group('Login screen', () {
    testWidgets('validates required credentials before calling the API', (tester) async {
      final backend = FakeBackend();
      await pumpLogin(tester, backend);

      await tester.tap(find.widgetWithText(FilledButton, 'Login'));
      await tester.pumpAndSettle();

      expect(find.text('Please enter your email'), findsOneWidget);
      expect(find.text('Please enter your password'), findsOneWidget);
      expect(backend.calls, isEmpty);
    });

    testWidgets('rejects an invalid email format', (tester) async {
      final backend = FakeBackend();
      await pumpLogin(tester, backend);

      await tester.enterText(find.byType(TextFormField).first, 'not-an-email');
      await tester.enterText(find.byType(TextFormField).last, 'Password123');
      await tester.tap(find.widgetWithText(FilledButton, 'Login'));
      await tester.pumpAndSettle();

      expect(find.text('Enter a valid email address'), findsOneWidget);
      expect(backend.calls, isEmpty);
    });

    testWidgets('toggles password visibility', (tester) async {
      await pumpLogin(tester, FakeBackend());

      TextField field() => tester.widget<TextField>(
            find.descendant(
              of: find.byType(TextFormField).last,
              matching: find.byType(TextField),
            ),
          );

      expect(field().obscureText, isTrue);

      await tester.tap(find.byTooltip('Show password'));
      await tester.pumpAndSettle();

      expect(field().obscureText, isFalse);
      expect(find.byTooltip('Hide password'), findsOneWidget);
    });

    testWidgets('shows the server error for wrong credentials', (tester) async {
      final backend = FakeBackend(loginFails: true);
      await pumpLogin(tester, backend);

      await tester.enterText(find.byType(TextFormField).first, 'student@unistore.app');
      await tester.enterText(find.byType(TextFormField).last, 'Password123');
      await tester.tap(find.widgetWithText(FilledButton, 'Login'));
      await tester.pumpAndSettle();

      expect(find.text('The email or password is incorrect.'), findsOneWidget);
      expect(find.byType(LoginScreen), findsOneWidget);
      expect(backend.calls, contains('POST /auth/login'));
    });

    testWidgets('stores the token and opens the signed-in shell', (tester) async {
      final backend = FakeBackend();
      final state = await pumpLogin(tester, backend);

      await tester.enterText(find.byType(TextFormField).first, 'student@unistore.app');
      await tester.enterText(find.byType(TextFormField).last, 'Password123');
      await tester.tap(find.widgetWithText(FilledButton, 'Login'));
      await tester.pumpAndSettle();

      expect(find.byType(MainShell), findsOneWidget);
      expect(state.isAuthenticated, isTrue);
      expect(state.repository.token, 'demo-token');
      expect(await state.readToken(), 'demo-token');

      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getString('unistore.token'), 'demo-token');
    });

    testWidgets('links to Forgot password, Sign up and back to Login', (tester) async {
      await pumpLogin(tester, FakeBackend());

      await tester.tap(find.text('Forgot password?'));
      await tester.pumpAndSettle();
      expect(find.byType(ForgotPasswordScreen), findsOneWidget);

      await tester.pageBack();
      await tester.pumpAndSettle();

      await tester.tap(find.text('Sign up'));
      await tester.pumpAndSettle();
      expect(find.byType(SignUpScreen), findsOneWidget);

      // The footer link sits below the default 600 px test viewport.
      final signIn = find.widgetWithText(TextButton, 'Sign in');
      await tester.ensureVisible(signIn);
      await tester.pumpAndSettle();
      await tester.tap(signIn);
      await tester.pumpAndSettle();
      expect(find.byType(LoginScreen), findsOneWidget);
    });
  });

  group('Sign up screen', () {
    testWidgets('requires name, valid email and a strong password', (tester) async {
      final backend = FakeBackend();
      await pumpLogin(tester, backend);
      await tester.tap(find.text('Sign up'));
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextFormField).at(0), 'Al');
      await tester.enterText(find.byType(TextFormField).at(1), 'bad-email');
      await tester.enterText(find.widgetWithText(TextFormField, passwordField), 'short');
      await tester.tap(find.widgetWithText(FilledButton, 'Create Account'));
      await tester.pumpAndSettle();

      expect(find.text('Name must be at least 3 characters'), findsOneWidget);
      expect(find.text('Enter a valid email address'), findsOneWidget);
      expect(find.text('Use 8+ characters with letters and numbers'), findsOneWidget);
      expect(backend.calls, isEmpty);
    });

    testWidgets('flags a password confirmation mismatch', (tester) async {
      final backend = FakeBackend();
      await pumpLogin(tester, backend);
      await tester.tap(find.text('Sign up'));
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextFormField).at(0), 'Sara Alharbi');
      await tester.enterText(find.byType(TextFormField).at(1), 'sara@unistore.app');
      await tester.enterText(find.widgetWithText(TextFormField, passwordField), 'Password123');
      await tester.enterText(find.widgetWithText(TextFormField, confirmField), 'Password124');
      await tester.tap(find.widgetWithText(FilledButton, 'Create Account'));
      await tester.pumpAndSettle();

      expect(find.text('Passwords do not match'), findsOneWidget);
      expect(backend.calls, isEmpty);
    });

    testWidgets('registers, persists the session and opens the shell', (tester) async {
      final backend = FakeBackend();
      final state = await pumpLogin(tester, backend);
      await tester.tap(find.text('Sign up'));
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextFormField).at(0), 'Sara Alharbi');
      await tester.enterText(find.byType(TextFormField).at(1), 'sara@unistore.app');
      await tester.enterText(find.widgetWithText(TextFormField, passwordField), 'Password123');
      await tester.enterText(find.widgetWithText(TextFormField, confirmField), 'Password123');
      await tester.tap(find.widgetWithText(FilledButton, 'Create Account'));
      await tester.pumpAndSettle();

      expect(backend.calls, contains('POST /auth/register'));
      expect(find.byType(MainShell), findsOneWidget);
      expect(state.repository.token, 'fresh-token');
    });
  });

  group('Password recovery', () {
    testWidgets('sends the code then opens the OTP screen with the email', (tester) async {
      final backend = FakeBackend();
      await pumpLogin(tester, backend);

      await tester.tap(find.text('Forgot password?'));
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextFormField).first, 'student@unistore.app');
      await tester.tap(find.widgetWithText(FilledButton, 'Send code'));
      await tester.pumpAndSettle();

      expect(backend.calls, contains('POST /auth/forgot-password'));
      expect(find.byType(VerifyCodeScreen), findsOneWidget);
      expect(find.text('student@unistore.app'), findsOneWidget);
    });

    testWidgets('OTP screen validates six digits and shows a wrong-code error', (tester) async {
      final backend = FakeBackend(verifyCodeFails: true);
      final state = buildState(backend);
      await tester.pumpWidget(wrapApp(const VerifyCodeScreen(email: 'student@unistore.app'), state));
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextFormField).first, '12');
      await tester.tap(find.widgetWithText(FilledButton, 'Verify'));
      await tester.pumpAndSettle();
      expect(find.text('The code must be 6 digits'), findsOneWidget);
      expect(backend.calls, isEmpty);

      await tester.enterText(find.byType(TextFormField).first, '111111');
      await tester.tap(find.widgetWithText(FilledButton, 'Verify'));
      await tester.pumpAndSettle();

      expect(find.textContaining('The verification code is incorrect'), findsOneWidget);
      expect(backend.calls, contains('POST /auth/verify-code'));
    });

    testWidgets('resend is rate limited by a visible cooldown', (tester) async {
      final backend = FakeBackend();
      final state = buildState(backend);
      await tester.pumpWidget(wrapApp(const VerifyCodeScreen(email: 'student@unistore.app'), state));
      await tester.pumpAndSettle();

      final resend = find.widgetWithText(TextButton, 'Resend code (60)');
      expect(resend, findsOneWidget);
      expect(tester.widget<TextButton>(resend).onPressed, isNull);

      await tester.pump(const Duration(seconds: 61));
      await tester.pumpAndSettle();

      expect(find.widgetWithText(TextButton, 'Resend code'), findsOneWidget);
    });

    testWidgets('a verified code continues to Reset password and resets it', (tester) async {
      final backend = FakeBackend();
      final state = buildState(backend);
      await tester.pumpWidget(wrapApp(const VerifyCodeScreen(email: 'student@unistore.app'), state));
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextFormField).first, '482913');
      await tester.tap(find.widgetWithText(FilledButton, 'Verify'));
      await tester.pumpAndSettle();

      expect(find.byType(ResetPasswordScreen), findsOneWidget);

      await tester.enterText(find.widgetWithText(TextFormField, 'New password'), 'Password123');
      await tester.enterText(find.widgetWithText(TextFormField, confirmField), 'Password123');
      await tester.tap(find.widgetWithText(FilledButton, 'Reset password'));

      // The button keeps an animated spinner while the success dialog is open,
      // so the frame loop never settles: pump in steps and close the dialog.
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));

      expect(find.text('Password updated. You can sign in now.'), findsOneWidget);
      expect(backend.calls, contains('POST /auth/reset-password'));

      await tester.tap(find.widgetWithText(FilledButton, 'OK'));
      await tester.pumpAndSettle();

      expect(find.byType(LoginScreen), findsOneWidget);
    });

    testWidgets('Reset password rejects a weak or mismatched password', (tester) async {
      final backend = FakeBackend();
      final state = buildState(backend);
      await tester.pumpWidget(
        wrapApp(const ResetPasswordScreen(email: 'student@unistore.app', resetToken: 'reset-token'), state),
      );
      await tester.pumpAndSettle();

      await tester.enterText(find.widgetWithText(TextFormField, 'New password'), 'weak');
      await tester.enterText(find.widgetWithText(TextFormField, confirmField), 'weaker');
      await tester.tap(find.widgetWithText(FilledButton, 'Reset password'));
      await tester.pumpAndSettle();

      expect(find.text('Use 8+ characters with letters and numbers'), findsOneWidget);
      expect(backend.calls, isEmpty);
    });
  });
}