import 'package:core/core.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('ApiException', () {
    test('mengubah status 401 menjadi pesan sesi berakhir', () {
      final exception = ApiException.fromDioException(
        DioException(
          requestOptions: RequestOptions(path: '/auth/me'),
          response: Response(
            requestOptions: RequestOptions(path: '/auth/me'),
            statusCode: 401,
          ),
        ),
      );

      expect(exception.statusCode, 401);
      expect(exception.message, 'Sesi berakhir. Silakan login kembali.');
    });

    test('mengubah status 422 generik menjadi pesan validasi Indonesia', () {
      final exception = ApiException.fromDioException(
        DioException(
          requestOptions: RequestOptions(path: '/orders'),
          response: Response(
            requestOptions: RequestOptions(path: '/orders'),
            statusCode: 422,
            data: {
              'message': 'Validation failed',
              'errors': {
                'full_name': ['Nama wajib diisi.'],
                'address.label': ['Label alamat tidak valid.'],
              },
            },
          ),
        ),
      );

      expect(exception.statusCode, 422);
      expect(exception.message, 'Data yang dikirim tidak valid.');
      expect(exception.errors['full_name'], ['Nama wajib diisi.']);
      expect(exception.errors['address.label'], ['Label alamat tidak valid.']);
    });

    test('mempertahankan pesan bisnis 422 berbahasa Indonesia dari server', () {
      final exception = ApiException.fromDioException(
        DioException(
          requestOptions: RequestOptions(path: '/orders/quote'),
          response: Response(
            requestOptions: RequestOptions(path: '/orders/quote'),
            statusCode: 422,
            data: {
              'message': 'Jasa ini belum tersedia untuk ukuran properti tersebut.',
            },
          ),
        ),
      );

      expect(exception.statusCode, 422);
      expect(
        exception.message,
        'Jasa ini belum tersedia untuk ukuran properti tersebut.',
      );
    });

    test('mengubah status 500 menjadi pesan gangguan server', () {
      final exception = ApiException.fromDioException(
        DioException(
          requestOptions: RequestOptions(path: '/orders'),
          response: Response(
            requestOptions: RequestOptions(path: '/orders'),
            statusCode: 500,
          ),
        ),
      );

      expect(exception.statusCode, 500);
      expect(exception.message, 'Server sedang mengalami gangguan.');
    });

    test('menerjemahkan error SQLSTATE 2002 menjadi pesan MySQL lokal mati', () {
      final exception = ApiException.fromDioException(
        DioException(
          requestOptions: RequestOptions(
            baseUrl: 'http://127.0.0.1:8000/api',
            path: '/service-categories',
          ),
          response: Response(
            requestOptions: RequestOptions(path: '/service-categories'),
            statusCode: 500,
            data: {
              'message':
                  'SQLSTATE[HY000] [2002] No connection could be made because the target machine actively refused it',
            },
          ),
        ),
      );

      expect(exception.statusCode, 500);
      expect(exception.message, contains('MySQL lokal (port 3306)'));
    });

    test('menerjemahkan error SQLSTATE 1045 menjadi pesan akses DB ditolak', () {
      final exception = ApiException.fromDioException(
        DioException(
          requestOptions: RequestOptions(
            baseUrl: 'http://127.0.0.1:8000/api',
            path: '/auth/me',
          ),
          response: Response(
            requestOptions: RequestOptions(path: '/auth/me'),
            statusCode: 500,
            data: {
              'message':
                  "SQLSTATE[HY000] [1045] Access denied for user 'forge'@'localhost'",
            },
          ),
        ),
      );

      expect(exception.statusCode, 500);
      expect(exception.message, contains('config:clear'));
    });

    test('mengubah connectionError server lokal menjadi panduan Laragon', () {
      final exception = ApiException.fromDioException(
        DioException(
          requestOptions: RequestOptions(
            baseUrl: 'http://127.0.0.1:8000/api',
            path: '/service-categories',
          ),
          type: DioExceptionType.connectionError,
        ),
      );

      expect(exception.message, contains('127.0.0.1:8000'));
      expect(exception.message, contains('Backend Laravel'));
      expect(exception.message, contains('MySQL Laragon'));
    });

    test('mengubah connectionError server non-lokal menjadi pesan jaringan', () {
      final exception = ApiException.fromDioException(
        DioException(
          requestOptions: RequestOptions(
            baseUrl: 'https://api.example.com',
            path: '/orders',
          ),
          type: DioExceptionType.connectionError,
        ),
      );

      expect(
        exception.message,
        'Tidak dapat terhubung ke server. Periksa jaringan atau pastikan server aktif.',
      );
    });

    test('mengubah timeout server lokal tanpa menyalahkan koneksi internet', () {
      final exception = ApiException.fromDioException(
        DioException(
          requestOptions: RequestOptions(
            baseUrl: 'http://127.0.0.1:8000/api',
            path: '/service-categories',
          ),
          type: DioExceptionType.connectionTimeout,
        ),
      );

      expect(exception.message, contains('127.0.0.1:8000'));
      expect(exception.message, contains('tidak membutuhkan internet'));
      expect(exception.message, contains('Backend Laravel'));
    });

    test('mengubah timeout server non-lokal menjadi pesan timeout server', () {
      final exception = ApiException.fromDioException(
        DioException(
          requestOptions: RequestOptions(
            baseUrl: 'https://api.example.com',
            path: '/orders',
          ),
          type: DioExceptionType.connectionTimeout,
        ),
      );

      expect(
        exception.message,
        'Koneksi ke server timeout. Periksa jaringan atau status server, lalu coba lagi.',
      );
    });

    test('toString mengembalikan pesan exception', () {
      const exception = ApiException(message: 'Terjadi kesalahan.');

      expect(exception.toString(), 'Terjadi kesalahan.');
    });
  });
}
