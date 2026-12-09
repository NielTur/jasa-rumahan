import 'dart:convert';
import 'dart:typed_data';

import 'package:core/core.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

class _ScriptedHttpClientAdapter implements HttpClientAdapter {
  _ScriptedHttpClientAdapter(this._handler);

  final Future<ResponseBody> Function(RequestOptions options, int attempt)
      _handler;
  int callCount = 0;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) {
    callCount++;
    return _handler(options, callCount);
  }

  @override
  void close({bool force = false}) {}
}

ResponseBody _jsonResponse(Map<String, dynamic> body, {int statusCode = 200}) {
  return ResponseBody.fromString(
    jsonEncode(body),
    statusCode,
    headers: {
      Headers.contentTypeHeader: ['application/json'],
    },
  );
}

void main() {
  group('ApiClient retry & resilience', () {
    test('GET otomatis retry 2x pada connectionError lalu berhasil di percobaan ke-3', () async {
      final adapter = _ScriptedHttpClientAdapter((options, attempt) async {
        if (attempt <= 2) {
          throw DioException.connectionError(
            requestOptions: options,
            reason: 'Simulated keep-alive reset',
          );
        }
        return _jsonResponse({'data': []});
      });

      final dio = Dio(BaseOptions(baseUrl: 'http://127.0.0.1:8000/api'))
        ..httpClientAdapter = adapter;
      final client = ApiClient.forTesting(dio);

      final response = await client.get('/service-categories');

      expect(adapter.callCount, 3);
      expect(response.statusCode, 200);
    });

    test('GET retry 1x pada connectionTimeout lalu lempar ApiException lokal', () async {
      final adapter = _ScriptedHttpClientAdapter((options, attempt) async {
        throw DioException.connectionTimeout(
          requestOptions: options,
          timeout: const Duration(seconds: 12),
        );
      });

      final dio = Dio(BaseOptions(baseUrl: 'http://127.0.0.1:8000/api'))
        ..httpClientAdapter = adapter;
      final client = ApiClient.forTesting(dio);

      await expectLater(
        () => client.get('/service-categories'),
        throwsA(
          isA<ApiException>().having(
            (e) => e.message,
            'message',
            contains('127.0.0.1:8000'),
          ),
        ),
      );
      expect(adapter.callCount, 2);
    });

    test('GET tidak me-retry respons HTTP 500 dari server', () async {
      final adapter = _ScriptedHttpClientAdapter((options, attempt) async {
        return _jsonResponse(
          {'message': 'SQLSTATE[HY000] [2002] Connection refused'},
          statusCode: 500,
        );
      });

      final dio = Dio(BaseOptions(baseUrl: 'http://127.0.0.1:8000/api'))
        ..httpClientAdapter = adapter;
      final client = ApiClient.forTesting(dio);

      await expectLater(
        () => client.get('/service-categories'),
        throwsA(
          isA<ApiException>()
              .having((e) => e.statusCode, 'statusCode', 500)
              .having((e) => e.message, 'message', contains('MySQL lokal')),
        ),
      );
      expect(adapter.callCount, 1);
    });

    test('POST tidak pernah retry otomatis agar mencegah double submit', () async {
      final adapter = _ScriptedHttpClientAdapter((options, attempt) async {
        throw DioException.connectionError(
          requestOptions: options,
          reason: 'Simulated disconnect',
        );
      });

      final dio = Dio(BaseOptions(baseUrl: 'http://127.0.0.1:8000/api'))
        ..httpClientAdapter = adapter;
      final client = ApiClient.forTesting(dio);

      await expectLater(
        () => client.post('/orders', data: {'service_id': 1}),
        throwsA(isA<ApiException>()),
      );
      expect(adapter.callCount, 1);
    });

    test('imageHeadersFor hanya menambahkan ngrok-skip-browser-warning untuk URL Ngrok', () {
      expect(
        ApiClient.imageHeadersFor(
          'https://bunkbed-grub-flame.ngrok-free.dev/api/service-categories/1/photo',
        ),
        equals(const {'ngrok-skip-browser-warning': 'true'}),
      );
      expect(
        ApiClient.imageHeadersFor('http://127.0.0.1:8000/api/service-categories/1/photo'),
        isNull,
      );
      expect(ApiClient.imageHeadersFor(null), isNull);
    });
  });
}
