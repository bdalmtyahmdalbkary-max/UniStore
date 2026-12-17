import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:unistore/core/services/api_client.dart';

void main() {
  group('ApiClient', () {
    test('decodes the envelope and keeps pagination meta', () async {
      final client = ApiClient(
        baseUrl: 'http://api.test/api',
        client: MockClient((request) async {
          expect(request.url.path, '/api/products');
          expect(request.url.queryParameters['q'], 'calculator');
          return http.Response(
            jsonEncode({
              'success': true,
              'code': 'list.ok',
              'data': {
                'items': [
                  {'id': 1}
                ]
              },
              'meta': {'current_page': 2, 'last_page': 4, 'total': 30},
            }),
            200,
            headers: {'content-type': 'application/json'},
          );
        }),
      );

      final envelope = await client.getEnvelope('/products', query: {'q': 'calculator', 'category': null});

      expect(envelope.data['items'], hasLength(1));
      expect(envelope.meta['current_page'], 2);
      expect(envelope.meta['last_page'], 4);
    });

    test('attaches the bearer token to authenticated calls', () async {
      late String? authorization;
      final client = ApiClient(
        baseUrl: 'http://api.test/api',
        client: MockClient((request) async {
          authorization = request.headers['Authorization'];
          return http.Response(jsonEncode({'success': true, 'data': {}}), 200);
        }),
      )..setToken('secret-token');

      await client.get('/profile');

      expect(authorization, 'Bearer secret-token');
    });

    test('maps API failures to ApiException with code and field errors', () async {
      final client = ApiClient(
        baseUrl: 'http://api.test/api',
        client: MockClient((request) async => http.Response(
              jsonEncode({
                'success': false,
                'code': 'validation.failed',
                'message': 'The given data was invalid.',
                'errors': {
                  'email': ['The email has already been taken.']
                },
              }),
              422,
            )),
      );

      await expectLater(
        client.post('/auth/register', body: {'email': 'x@y.z'}),
        throwsA(
          isA<ApiException>()
              .having((e) => e.statusCode, 'statusCode', 422)
              .having((e) => e.code, 'code', 'validation.failed')
              .having((e) => e.errorFor('email'), 'field error',
                  'The email has already been taken.')
              .having((e) => e.isNetworkError, 'isNetworkError', isFalse),
        ),
      );
    });

    test('reports a rejected token through onUnauthenticated', () async {
      var expired = 0;
      final client = ApiClient(
        baseUrl: 'http://api.test/api',
        client: MockClient((request) async => http.Response(
              jsonEncode({
                'success': false,
                'code': 'auth.unauthenticated',
                'message': 'Unauthenticated.',
              }),
              401,
            )),
      )
        ..setToken('stale')
        ..onUnauthenticated = () => expired++;

      await expectLater(client.get('/profile'), throwsA(isA<ApiException>()));

      expect(expired, 1);
    });

    test('does not fire onUnauthenticated for a rejected login', () async {
      var expired = 0;
      final client = ApiClient(
        baseUrl: 'http://api.test/api',
        client: MockClient((request) async => http.Response(
              jsonEncode({'success': false, 'code': 'auth.invalid_credentials'}),
              401,
            )),
      )..onUnauthenticated = () => expired++;

      await expectLater(client.post('/auth/login', body: {}), throwsA(isA<ApiException>()));

      expect(expired, 0);
    });

    test('turns transport failures into network errors instead of crashes', () async {
      final client = ApiClient(
        baseUrl: 'http://api.test/api',
        client: MockClient((request) async => throw http.ClientException('connection refused')),
      );

      await expectLater(
        client.get('/home'),
        throwsA(isA<ApiException>().having((e) => e.isNetworkError, 'isNetworkError', isTrue)),
      );
    });

    test('skips empty query values so the API receives clean URLs', () async {
      late Uri called;
      final client = ApiClient(
        baseUrl: 'http://api.test/api',
        client: MockClient((request) async {
          called = request.url;
          return http.Response(jsonEncode({'success': true, 'data': {}}), 200);
        }),
      );

      await client.get('/products', query: {'q': '', 'category': null, 'page': 1});

      expect(called.queryParameters, {'page': '1'});
    });
  });
}