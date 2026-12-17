import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

import '../constants/app_constants.dart';

/// Error type surfaced by [ApiClient] so the UI can react consistently.
class ApiException implements Exception {
  ApiException({
    required this.message,
    this.code,
    this.statusCode,
    this.errors = const {},
    this.isNetworkError = false,
  });

  final String message;
  final String? code;
  final int? statusCode;

  /// Field-level validation messages keyed by field name.
  final Map<String, List<String>> errors;

  final bool isNetworkError;

  bool get isUnauthenticated => statusCode == 401;

  /// First validation message for [field], if the server rejected that field.
  String? errorFor(String field) {
    final messages = errors[field];
    if (messages == null || messages.isEmpty) return null;
    return messages.first;
  }

  /// Builds a network-level failure with a message the UI can show directly.
  /// Kept in one place so every transport error reads the same way.
  factory ApiException.network({required String code, required String message}) {
    return ApiException(message: message, code: code, isNetworkError: true);
  }

  @override
  String toString() => 'ApiException($statusCode, $code): $message';
}

/// A decoded API response: the `data` payload plus the `meta` block used by
/// paginated list endpoints.
class ApiEnvelope {
  const ApiEnvelope({required this.data, this.meta = const {}});

  final dynamic data;
  final Map<String, dynamic> meta;
}

/// Thin JSON client around `package:http`.
///
/// Responsibilities: attach the bearer token, decode the uniform
/// `{success, code, message, data}` envelope and translate transport failures
/// into [ApiException]s that never crash the widget tree.
class ApiClient {
  ApiClient({http.Client? client, String? baseUrl})
      : _client = client ?? http.Client(),
        _baseUrl = baseUrl ?? AppConstants.apiBaseUrl;

  final http.Client _client;
  final String _baseUrl;
  String? _token;

  /// Invoked when an authenticated request comes back 401, so the app can drop
  /// the stale token and return the student to the Login screen.
  void Function()? onUnauthenticated;

  void setToken(String? token) => _token = token;

  String? get token => _token;

  Future<dynamic> get(String path, {Map<String, dynamic>? query}) {
    return _send('GET', path, query: query);
  }

  /// Like [get] but returns the whole envelope so callers can read `meta`
  /// (pagination) alongside `data`. The API puts page numbers in `meta`.
  Future<ApiEnvelope> getEnvelope(String path, {Map<String, dynamic>? query}) {
    return _sendEnvelope('GET', path, query: query);
  }

  Future<dynamic> post(String path, {Map<String, dynamic>? body}) {
    return _send('POST', path, body: body);
  }

  Future<dynamic> patch(String path, {Map<String, dynamic>? body}) {
    return _send('PATCH', path, body: body);
  }

  Future<dynamic> delete(String path, {Map<String, dynamic>? body}) {
    return _send('DELETE', path, body: body);
  }

  Uri _buildUri(String path, Map<String, dynamic>? query) {
    final uri = Uri.parse('$_baseUrl$path');

    if (query == null || query.isEmpty) return uri;

    final params = <String, String>{};
    query.forEach((key, value) {
      if (value == null) return;
      final stringValue = value.toString();
      if (stringValue.isEmpty) return;
      params[key] = stringValue;
    });

    return uri.replace(queryParameters: {...uri.queryParameters, ...params});
  }

  Future<dynamic> _send(
    String method,
    String path, {
    Map<String, dynamic>? query,
    Map<String, dynamic>? body,
  }) async {
    final envelope = await _sendEnvelope(method, path, query: query, body: body);
    return envelope.data;
  }

  Future<ApiEnvelope> _sendEnvelope(
    String method,
    String path, {
    Map<String, dynamic>? query,
    Map<String, dynamic>? body,
  }) async {
    final uri = _buildUri(path, query);
    final headers = <String, String>{
      'Accept': 'application/json',
      'Content-Type': 'application/json',
    };

    if (_token != null && _token!.isNotEmpty) {
      headers['Authorization'] = 'Bearer $_token';
    }

    http.Response response;

    try {
      final request = http.Request(method, uri)..headers.addAll(headers);
      if (body != null) request.body = jsonEncode(body);

      final streamed = await _client.send(request).timeout(AppConstants.requestTimeout);
      response = await http.Response.fromStream(streamed);
    } on TimeoutException {
      throw ApiException.network(
        code: 'network.timeout',
        message: 'The request timed out. Please try again.',
      );
    } on SocketException {
      throw ApiException.network(
        code: 'network.unreachable',
        message: 'Cannot reach the server. Check your connection and that the Laravel API is running.',
      );
    } on http.ClientException {
      throw ApiException.network(
        code: 'network.failed',
        message: 'The network request failed. Please try again.',
      );
    }

    return _decode(response, path);
  }

  ApiEnvelope _decode(http.Response response, String path) {
    final raw = response.body;

    Map<String, dynamic>? json;
    if (raw.isNotEmpty) {
      try {
        final decoded = jsonDecode(raw);
        if (decoded is Map<String, dynamic>) json = decoded;
      } on FormatException {
        json = null;
      }
    }

    if (response.statusCode >= 200 && response.statusCode < 300) {
      if (json == null) return const ApiEnvelope(data: null);

      final meta = json['meta'];

      return ApiEnvelope(
        data: json['data'],
        meta: meta is Map<String, dynamic> ? meta : const {},
      );
    }

    if (json == null) {
      throw ApiException(
        message: 'The server returned an unexpected response (HTTP ${response.statusCode}).',
        statusCode: response.statusCode,
        code: 'server.unexpected_response',
      );
    }

    // A rejected bearer token means the stored session is dead: let AppState
    // clear it. Unauthenticated requests (login, OTP) carry no token and are
    // left to their own screens.
    if (response.statusCode == 401 && _token != null && _token!.isNotEmpty) {
      onUnauthenticated?.call();
    }

    throw ApiException(
      message: (json['message'] as String?)?.trim().isNotEmpty == true
          ? json['message'] as String
          : 'The request could not be completed.',
      code: json['code'] as String?,
      statusCode: response.statusCode,
      errors: _parseErrors(json['errors']),
    );
  }

  Map<String, List<String>> _parseErrors(dynamic raw) {
    if (raw is! Map) return const {};

    final result = <String, List<String>>{};

    raw.forEach((key, value) {
      if (value is List) {
        result[key.toString()] = value.map((item) => item.toString()).toList();
      } else if (value != null) {
        result[key.toString()] = [value.toString()];
      }
    });

    return result;
  }

  void close() => _client.close();
}