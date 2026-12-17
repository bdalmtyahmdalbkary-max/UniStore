import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../models/user.dart';
import '../../repositories/api_repository.dart';
import '../services/api_client.dart';
import '../services/session_storage.dart';

/// Global authentication + preference state.
///
/// Held in an [InheritedNotifier] so screens can `context.watch` it without a
/// third-party state package, which keeps the graduation project dependency-free
/// beyond the packages required by the course.
class AppState extends ChangeNotifier {
  AppState({ApiRepository? repository, SessionStorage? storage})
      : repository = repository ?? ApiRepository(),
        _storage = storage ?? SessionStorage() {
    // Any authenticated 401 clears the session so guarded screens bounce to Login.
    this.repository.onUnauthenticated = () {
      expireSession();
    };
  }

  final ApiRepository repository;
  final SessionStorage _storage;

  AppUser? _user;
  bool _darkMode = false;
  Locale _locale = const Locale('ar');

  AppUser? get user => _user;

  bool get isAuthenticated => _user != null;

  bool get darkMode => _darkMode;

  Locale get locale => _locale;

  bool get isArabic => _locale.languageCode == 'ar';

  /// Fast, network-free restoration used before the first frame: theme, locale,
  /// onboarding flag, token and the cached user profile.
  Future<void> restorePreferences() async {
    _darkMode = await _storage.readDarkMode();
    final storedLocale = await _storage.readLocale();
    _locale = Locale(storedLocale == 'en' ? 'en' : 'ar');

    final token = await _storage.readToken();
    final cachedUser = await _storage.readUser();

    if (token != null && token.isNotEmpty) {
      repository.attachToken(token);
      _user = cachedUser;
    }

    notifyListeners();
  }

  /// Revalidates a cached session against `GET /api/profile`. A 401 ends the
  /// session; network failures keep the cached user so the app still opens
  /// offline.
  Future<void> validateSession() async {
    if (_user == null || repository.token == null) return;

    try {
      final fresh = await repository.profile();
      _user = fresh;
      await _storage.saveUser(fresh);
      notifyListeners();
    } on ApiException catch (error) {
      if (error.isUnauthenticated) {
        await expireSession();
      }
    }
  }

  /// Drops the local session after the server rejected the token so guarded
  /// screens can send the student back to Login.
  Future<void> expireSession() async {
    repository.attachToken(null);
    _user = null;
    await _storage.clearSession();
    notifyListeners();
  }

  Future<bool> hasCompletedOnboarding() => _storage.hasCompletedOnboarding();

  Future<void> completeOnboarding() => _storage.completeOnboarding();

  Future<AppUser> login({required String email, required String password}) async {
    final result = await repository.login(email: email, password: password);
    await _persist(result);
    return result.user;
  }

  Future<AppUser> register({
    required String name,
    required String email,
    required String password,
  }) async {
    final result = await repository.register(name: name, email: email, password: password);
    await _persist(result);
    return result.user;
  }

  Future<void> logout() async {
    try {
      await repository.logout();
    } catch (_) {
      // The local session is cleared even when the server is unreachable.
    }

    repository.attachToken(null);
    _user = null;
    await _storage.clearSession();
    notifyListeners();
  }

  Future<void> refreshProfile() async {
    final fresh = await repository.profile();
    _user = fresh;
    await _storage.saveUser(fresh);
    notifyListeners();
  }

  Future<AppUser> updateProfile(Map<String, dynamic> payload) async {
    final updated = await repository.updateProfile(payload);
    _user = updated;
    await _storage.saveUser(updated);
    notifyListeners();
    return updated;
  }

  /// Keeps the profile counters in sync after favourite / cart mutations.
  ///
  /// Adjusting them locally avoids a `GET /profile` round trip on every tap;
  /// the next `refreshProfile()` still reconciles with the server.
  void adjustCounters({int favoritesDelta = 0, int cartDelta = 0}) {
    final current = _user;
    if (current == null) return;

    final favorites = current.favoritesCount + favoritesDelta;
    final cartItems = current.cartItemsCount + cartDelta;

    applyUser(
      current.copyWith(
        favoritesCount: favorites < 0 ? 0 : favorites,
        cartItemsCount: cartItems < 0 ? 0 : cartItems,
      ),
    );
  }

  /// Replaces the cached user after a profile edit or a fresh API read.
  void applyUser(AppUser updated) {
    _user = updated;
    _storage.saveUser(updated);
    notifyListeners();
  }

  Future<String> readToken() => _storage.readToken();

  Future<void> setLocale(Locale locale) async {
    _locale = locale;
    await _storage.saveLocale(locale.languageCode);
    notifyListeners();
  }

  Future<void> setDarkMode(bool value) async {
    _darkMode = value;
    await _storage.saveDarkMode(value);
    notifyListeners();
  }

  Future<void> _persist(AuthResult result) async {
    repository.attachToken(result.token);
    _user = result.user;
    await _storage.saveSession(token: result.token, user: result.user);
    notifyListeners();
  }

  @override
  void dispose() {
    repository.dispose();
    super.dispose();
  }
}

/// Exposes [AppState] to the widget tree and rebuilds listeners on change.
class AppScope extends InheritedNotifier<AppState> {
  const AppScope({super.key, required AppState state, required super.child})
      : super(notifier: state);

  static AppState of(BuildContext context, {bool listen = true}) {
    final scope = listen
        ? context.dependOnInheritedWidgetOfExactType<AppScope>()
        : context.getInheritedWidgetOfExactType<AppScope>();

    assert(scope?.notifier != null, 'AppScope was not found in the widget tree.');
    return scope!.notifier!;
  }
}