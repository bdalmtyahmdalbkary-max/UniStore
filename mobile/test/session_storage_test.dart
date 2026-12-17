import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:unistore/core/services/session_storage.dart';
import 'package:unistore/models/user.dart';

import 'support/test_harness.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() => SharedPreferences.setMockInitialValues({}));

  final storage = SessionStorage();
  final user = AppUser.fromJson(userJson());

  test('persists and restores the session token and user', () async {
    await storage.saveSession(token: 'token-123', user: user);

    expect(await storage.readToken(), 'token-123');

    final restored = await storage.readUser();
    expect(restored, isNotNull);
    expect(restored!.email, 'student@unistore.app');
    expect(restored.favoritesCount, 2);
    expect(restored.cartItemsCount, 3);
  });

  test('clearing the session keeps preferences but drops the credentials', () async {
    await storage.saveSession(token: 'token-123', user: user);
    await storage.completeOnboarding();
    await storage.saveLocale('en');

    await storage.clearSession();

    expect(await storage.readToken(), isNull);
    expect(await storage.readUser(), isNull);
    expect(await storage.hasCompletedOnboarding(), isTrue);
    expect(await storage.readLocale(), 'en');
  });

  test('onboarding is opt-in and survives a restart', () async {
    expect(await storage.hasCompletedOnboarding(), isFalse);

    await storage.completeOnboarding();

    expect(await SessionStorage().hasCompletedOnboarding(), isTrue);
  });

  test('a corrupt cached user behaves like a signed-out user', () async {
    SharedPreferences.setMockInitialValues({'unistore.user': '{not json'});

    expect(await SessionStorage().readUser(), isNull);
  });

  test('defaults are Arabic locale and light theme', () async {
    expect(await storage.readLocale(), 'ar');
    expect(await storage.readDarkMode(), isFalse);
  });

  test('saves the persisted user after a profile update', () async {
    await storage.saveUser(user.copyWith(name: 'Noura', university: 'KFUPM'));

    final restored = await storage.readUser();

    expect(restored!.name, 'Noura');
    expect(restored.university, 'KFUPM');
    expect(jsonDecode(
      (await SharedPreferences.getInstance()).getString('unistore.user')!,
    )['name'], 'Noura');
  });
}