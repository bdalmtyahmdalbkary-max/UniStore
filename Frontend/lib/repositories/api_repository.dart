import 'package:http/http.dart' as http;

import '../core/services/api_client.dart';
import '../models/cart.dart';
import '../models/category.dart';
import '../models/home_feed.dart';
import '../models/product.dart';
import '../models/user.dart';

/// Session payload returned by register/login.
class AuthResult {
  const AuthResult({required this.token, required this.user});

  final String token;
  final AppUser user;
}

/// Single gateway to every UniStore endpoint.
///
/// Screens talk to repositories only; no widget ever builds a URL or parses JSON.
class ApiRepository {
  ApiRepository({ApiClient? client}) : _api = client ?? ApiClient();

  final ApiClient _api;

  ApiClient get client => _api;

  void attachToken(String? token) => _api.setToken(token);

  /// Forwarded to [ApiClient] so a 401 can end the local session.
  set onUnauthenticated(void Function()? handler) => _api.onUnauthenticated = handler;

  String? get token => _api.token;

  // ── Auth ───────────────────────────────────────────────────────────────────
  Future<AuthResult> register({
    required String name,
    required String email,
    required String password,
  }) async {
    final data = await _api.post('/auth/register', body: {
      'name': name,
      'email': email,
      'password': password,
      'password_confirmation': password,
      'device_name': 'flutter-app',
    });

    return _authFrom(data);
  }

  Future<AuthResult> login({required String email, required String password}) async {
    final data = await _api.post('/auth/login', body: {
      'email': email,
      'password': password,
      'device_name': 'flutter-app',
    });

    return _authFrom(data);
  }

  Future<void> logout() async {
    await _api.post('/auth/logout');
  }

  Future<void> requestPasswordCode(String email) async {
    await _api.post('/auth/forgot-password', body: {'email': email});
  }

  Future<void> resendPasswordCode(String email) async {
    await _api.post('/auth/resend-code', body: {'email': email});
  }

  /// Returns the single-use reset token issued after a successful verification.
  Future<String> verifyCode({required String email, required String code}) async {
    final data = await _api.post('/auth/verify-code', body: {
      'email': email,
      'code': code,
    });

    final token = (data is Map<String, dynamic>) ? data['reset_token'] as String? : null;

    if (token == null || token.isEmpty) {
      throw ApiException(
        message: 'The server did not return a reset token. Please verify the code again.',
        code: 'reset.missing_token',
      );
    }

    return token;
  }

  Future<void> resetPassword({
    required String email,
    required String resetToken,
    required String password,
  }) async {
    await _api.post('/auth/reset-password', body: {
      'email': email,
      'reset_token': resetToken,
      'password': password,
      'password_confirmation': password,
    });
  }

  // ── Profile ────────────────────────────────────────────────────────────────
  Future<AppUser> profile() async {
    final data = await _api.get('/profile');
    return AppUser.fromJson(_map(data));
  }

  Future<AppUser> updateProfile(Map<String, dynamic> payload) async {
    final data = await _api.patch('/profile', body: payload);
    return AppUser.fromJson(_map(data));
  }

  // ── Catalogue ──────────────────────────────────────────────────────────────
  Future<HomeFeed> home() async {
    final data = await _api.get('/home');
    return HomeFeed.fromJson(_map(data));
  }

  Future<List<ProductCategory>> categories() async {
    final data = await _api.get('/categories');
    return _asList(data).map(ProductCategory.fromJson).toList();
  }

  Future<ProductPage> products({
    String? query,
    String? categorySlug,
    String sort = 'newest',
    int page = 1,
    int perPage = 12,
    bool featuredOnly = false,
  }) async {
    // Pagination metadata lives in the envelope's `meta` block, next to `data`.
    final envelope = await _api.getEnvelope('/products', query: {
      'q': query,
      'category': categorySlug,
      'sort': sort,
      'page': page,
      'per_page': perPage,
      if (featuredOnly) 'featured': 1,
    });

    final map = _map(envelope.data);
    final meta = envelope.meta;

    return ProductPage(
      items: _asList(map['items']).map(Product.fromJson).toList(),
      currentPage: _asInt(meta['current_page']) ?? page,
      lastPage: _asInt(meta['last_page']) ?? page,
      total: _asInt(meta['total']) ?? 0,
    );
  }

  Future<ProductDetail> productDetail(String slugOrId) async {
    final data = await _api.get('/products/$slugOrId');
    final map = _map(data);

    return ProductDetail(
      product: Product.fromJson(_map(map['product'])),
      related: _asList(map['related']).map(Product.fromJson).toList(),
    );
  }

  // ── Favorites ──────────────────────────────────────────────────────────────
  Future<List<Product>> favorites() async {
    final data = await _api.get('/favorites');
    return _asList(_map(data)['items']).map(Product.fromJson).toList();
  }

  Future<bool> addFavorite(int productId) async {
    final data = await _api.post('/favorites', body: {'product_id': productId});
    return _map(data)['is_favorite'] == true;
  }

  Future<void> removeFavorite(int productId) async {
    await _api.delete('/favorites/$productId');
  }

  // ── Cart ───────────────────────────────────────────────────────────────────
  Future<CartSummary> cart() async {
    final data = await _api.get('/cart');
    return CartSummary.fromJson(_map(data));
  }

  Future<CartSummary> addToCart({required int productId, int quantity = 1}) async {
    final data = await _api.post('/cart', body: {
      'product_id': productId,
      'quantity': quantity,
    });
    return CartSummary.fromJson(_map(data));
  }

  Future<CartSummary> updateCartQuantity({required int productId, required int quantity}) async {
    final data = await _api.patch('/cart/$productId', body: {'quantity': quantity});
    return CartSummary.fromJson(_map(data));
  }

  Future<CartSummary> removeFromCart(int productId) async {
    final data = await _api.delete('/cart/$productId');
    return CartSummary.fromJson(_map(data));
  }

  void dispose() => _api.close();

  AuthResult _authFrom(dynamic data) {
    final map = _map(data);
    final token = map['token'] as String?;
    final userJson = map['user'];

    if (token == null || token.isEmpty || userJson is! Map<String, dynamic>) {
      throw ApiException(
        message: 'The server response was incomplete. Please try again.',
        code: 'auth.incomplete_response',
      );
    }

    return AuthResult(token: token, user: AppUser.fromJson(userJson));
  }

  Map<String, dynamic> _map(dynamic data) {
    if (data is Map<String, dynamic>) return data;
    return const {};
  }

  List<Map<String, dynamic>> _asList(dynamic value) {
    if (value is! List) return const [];
    return value.whereType<Map<String, dynamic>>().toList();
  }

  int? _asInt(dynamic value) {
    if (value is int) return value;
    if (value is num) return value.toInt();
    if (value is String) return int.tryParse(value);
    return null;
  }
}

class ProductPage {
  const ProductPage({
    required this.items,
    required this.currentPage,
    required this.lastPage,
    required this.total,
  });

  final List<Product> items;
  final int currentPage;
  final int lastPage;
  final int total;

  bool get hasMore => currentPage < lastPage;
}

class ProductDetail {
  const ProductDetail({required this.product, required this.related});

  final Product product;
  final List<Product> related;
}