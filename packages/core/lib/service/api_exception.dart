import 'package:dio/dio.dart';

class ApiException implements Exception {
  final String message;
  final int? statusCode;
  final Map<String, List<String>> errors;

  const ApiException({
    required this.message,
    this.statusCode,
    this.errors = const {},
  });

  factory ApiException.fromDioException(DioException exception) {
    final statusCode = exception.response?.statusCode;
    final responseData = exception.response?.data;
    final uri = exception.requestOptions.uri;
    final isLocalTarget = _isLocalHost(uri.host);
    final targetLabel = _serverTargetLabel(uri);

    String? serverMessage;
    Map<String, List<String>> errors = {};

    if (responseData is Map) {
      final responseMessage = responseData['message'];

      if (responseMessage is String && responseMessage.trim().isNotEmpty) {
        serverMessage = responseMessage.trim();
      }

      final responseErrors = responseData['errors'];

      if (responseErrors is Map) {
        errors = responseErrors.map((key, value) {
          if (value is List) {
            return MapEntry(
              key.toString(),
              value.map((item) => item.toString()).toList(),
            );
          }

          return MapEntry(key.toString(), [value.toString()]);
        });
      }
    }

    // Pesan backend diprioritaskan agar detail kesalahan bisnis tidak hilang,
    // kecuali pesan validasi generik berbahasa Inggris atau error mentah SQL.
    String message = _resolveHttpMessage(
      statusCode: statusCode,
      serverMessage: serverMessage,
    );

    if (exception.type == DioExceptionType.connectionTimeout ||
        exception.type == DioExceptionType.receiveTimeout ||
        exception.type == DioExceptionType.sendTimeout) {
      message = isLocalTarget
          ? 'Server lokal ($targetLabel) terlalu lama merespons (timeout). '
                'Fitur lokal tidak membutuhkan internet — pastikan Backend Laravel dan MySQL Laragon aktif.'
          : 'Koneksi ke server timeout. Periksa jaringan atau status server, lalu coba lagi.';
    } else if (exception.type == DioExceptionType.connectionError) {
      message = isLocalTarget
          ? 'Tidak dapat terhubung ke server lokal ($targetLabel). '
                'Pastikan Backend Laravel dan MySQL Laragon sudah menyala.'
          : 'Tidak dapat terhubung ke server. Periksa jaringan atau pastikan server aktif.';
    } else if (exception.type == DioExceptionType.cancel) {
      message = 'Permintaan dibatalkan.';
    } else if (exception.type == DioExceptionType.unknown &&
        statusCode == null) {
      message = isLocalTarget
          ? 'Gangguan koneksi ke server lokal ($targetLabel). '
                'Pastikan Backend Laravel dan MySQL Laragon sedang berjalan.'
          : 'Gangguan koneksi ke server. Periksa jaringan lalu coba lagi.';
    }

    return ApiException(
      message: message,
      statusCode: statusCode,
      errors: errors,
    );
  }

  static bool _isLocalHost(String host) {
    final normalized = host.toLowerCase();
    return normalized == '127.0.0.1' ||
        normalized == 'localhost' ||
        normalized == '::1' ||
        normalized == '10.0.2.2' ||
        normalized == '10.0.3.2';
  }

  static String _serverTargetLabel(Uri uri) {
    if (uri.host.isEmpty) {
      return 'server lokal';
    }
    return uri.hasPort ? '${uri.host}:${uri.port}' : uri.host;
  }

  static String _resolveHttpMessage({
    required int? statusCode,
    required String? serverMessage,
  }) {
    if (statusCode != null && statusCode >= 500) {
      final lower = (serverMessage ?? '').toLowerCase();
      if (lower.contains('sqlstate[hy000] [2002]') ||
          lower.contains('actively refused it') ||
          (lower.contains('connection refused') && lower.contains('mysql'))) {
        return 'Database MySQL lokal (port 3306) belum menyala. '
            'Nyalakan MySQL di Laragon lalu coba lagi.';
      }
      if (lower.contains('sqlstate[hy000] [1045]')) {
        return 'Koneksi database MySQL lokal ditolak. '
            'Periksa konfigurasi DB di backend/.env atau jalankan php artisan config:clear.';
      }
      return serverMessage ?? 'Server sedang mengalami gangguan.';
    }

    if (statusCode == 422 && serverMessage != null) {
      final lower = serverMessage.toLowerCase();
      if (lower == 'validation failed' ||
          lower == 'the given data was invalid.') {
        return _fallbackMessage(422);
      }
    }

    return serverMessage ?? _fallbackMessage(statusCode);
  }

  static String _fallbackMessage(int? statusCode) {
    switch (statusCode) {
      case 401:
        return 'Sesi berakhir. Silakan login kembali.';
      case 403:
        return 'Kamu tidak memiliki akses untuk tindakan ini.';
      case 404:
        return 'Data yang dicari tidak ditemukan.';
      case 409:
        return 'Permintaan tidak dapat diproses karena konflik data.';
      case 422:
        return 'Data yang dikirim tidak valid.';
      case 429:
        return 'Terlalu banyak permintaan. Silakan tunggu.';
      default:
        return 'Terjadi kesalahan. Silakan coba lagi.';
    }
  }

  @override
  String toString() => message;
}
