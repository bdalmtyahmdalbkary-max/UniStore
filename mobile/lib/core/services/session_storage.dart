import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../../models/user.dart';

/// Persists the session (token + user) and one-time flags in SharedPreferences.
///
/// Every read is defensive: a corrupt cache simply behaves like "not signed in"
/// instead of crashing the app on launch.
class SessionStorage {
  static const _kToken = 'unistore.token';
  static const _kUser = 'unistore.user';
  static const _kOnboardingDone = 'unistore.onboarding_completed';
  static const _kLocale = 'unistore.locale';
  static const _kDarkMode = 'unistore.dark_mode';

  Future<SharedPreferences> get _prefs => SharedPreferences.getInstance();

  // ── Session ────────────────────────────────────────────────────────────────
  Future<void> saveSession({required String token, required AppUser user}) async {
    final prefs = await _prefs;
    await prefs.setString(_kToken, token);
    await prefs.setString(_kUser, jsonEncode(user.toJson()));
  }

  Future<void> saveUser(AppUser user) async {
    final prefs = await _prefs;
    await prefs.setString(_kUser, jsonEncode(user.toJson()));
  }

  Future<String?> readToken() async {
    final prefs = await _prefs;
    return prefs.getString(_kToken);
  }

  Future<AppUser?> readUser() async {
    final prefs = await _prefs;
    final raw = prefs.getString(_kUser);
    if (raw == null || raw.isEmpty) return null;

    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map<String, dynamic>) return AppUser.fromJson(decoded);
    } on FormatException {
      return null;
    }

    return null;
  }

  Future<void> clearSession() async {
    final prefs = await _prefs;
    await prefs.remove(_kToken);
    await prefs.remove(_kUser);
  }

  // ── Onboarding ─────────────────────────────────────────────────────────────
  Future<bool> hasCompletedOnboarding() async {
    final prefs = await _prefs;
    return prefs.getBool(_kOnboardingDone) ?? false;
  }

  Future<void> completeOnboarding() async {
    final prefs = await _prefs;
    await prefs.setBool(_kOnboardingDone, true);
  }

  // ── Preferences ────────────────────────────────────────────────────────────
  Future<String> readLocale() async {
    final prefs = await _prefs;
    return prefs.getString(_kLocale) ?? 'ar';
  }

  Future<void> saveLocale(String code) async {
    final prefs = await _prefs;
    await prefs.setString(_kLocale, code);
  }

  Future<bool> readDarkMode() async {
    final prefs = await _prefs;
    return prefs.getBool(_kDarkMode) ?? false;
  }

  Future<void> saveDarkMode(bool value) async {
    final prefs = await _prefs;
    await prefs.setBool(_kDarkMode, value);
  }
}