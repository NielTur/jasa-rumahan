import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

import '../model/user_info.dart';
import 'api_exception.dart';

class ApiClient {
  ApiClient._internal() : _retryBaseDelay = const Duration(milliseconds: 300) {
    _dio = Dio(
      BaseOptions(
        // Gunakan 127.0.0.1 di Web agar tidak terkena jeda IPv6 ::1 pada Windows Laragon.
        baseUrl: const String.fromEnvironment(
          'API_BASE_URL',
          defaultValue: kIsWeb
              ? 'http://127.0.0.1:8000/api'
              : 'http://10.0.2.2:8000/api',
        ),
        // Pada Flutter Web (dio_web_adapter), connectTimeout dihitung sampai HEADERS_RECEIVED (TTFB),
        // sehingga harus lebih besar dari total timeout MidtransGateway backend (20 detik)
        // agar permintaan Snap tidak terputus prematur saat beban CPU tinggi (mis. merekam OBS).
        connectTimeout: kIsWeb
            ? const Duration(seconds: 25)
            : const Duration(seconds: 15),
        receiveTimeout: const Duration(seconds: 30),
        // Hindari sendTimeout pada Flutter Web (BrowserHttpClientAdapter XHR quirk pada POST).
        sendTimeout: kIsWeb ? null : const Duration(seconds: 25),
        headers: {'Accept': 'application/json'},
      ),
    );

    _dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) async {
          // Lewati halaman peringatan HTML Ngrok gratis (ERR_NGROK_6024) hanya bila memakai domain Ngrok.
          if (isNgrokUrl(options.baseUrl) || isNgrokUrl(options.uri.toString())) {
            options.headers['ngrok-skip-browser-warning'] = 'true';
          }

          // Endpoint katalog publik tidak membutuhkan token; hindari header Authorization
          // agar browser (Flutter Web) tidak memicu preflight CORS OPTIONS tambahan.
          if (_isPublicCatalogRead(options)) {
            options.headers.remove('Authorization');
            handler.next(options);
            return;
          }

          final token = await UserInfo.getToken();

          if (token != null && token.isNotEmpty) {
            options.headers['Authorization'] = 'Bearer $token';
          } else {
            options.headers.remove('Authorization');
          }

          handler.next(options);
        },
        onError: (error, handler) {
          handler.next(error);
        },
      ),
    );
  }

  /// Konstruktor khusus unit test untuk menyuntikkan instance Dio dengan adapter buatan.
  @visibleForTesting
  ApiClient.forTesting(
    Dio dio, {
    Duration retryBaseDelay = Duration.zero,
  }) : _dio = dio,
       _retryBaseDelay = retryBaseDelay;

  static final ApiClient instance = ApiClient._internal();

  late final Dio _dio;
  final Duration _retryBaseDelay;

  String get baseUrl => _dio.options.baseUrl;

  /// Mendeteksi URL tunnel Ngrok agar header bypass warning hanya dikirim saat diperlukan.
  static bool isNgrokUrl(String? url) {
    if (url == null || url.isEmpty) return false;
    final host = Uri.tryParse(url)?.host.toLowerCase() ?? '';
    return host.contains('ngrok') || url.toLowerCase().contains('ngrok');
  }

  /// Header untuk widget `Image.network` agar foto tetap termuat lancar lewat Ngrok gratis.
  static Map<String, String>? imageHeadersFor(String? url) {
    if (isNgrokUrl(url)) {
      return const {'ngrok-skip-browser-warning': 'true'};
    }
    return null;
  }

  bool _isPublicCatalogRead(RequestOptions options) {
    if (options.method.toUpperCase() != 'GET') {
      return false;
    }
    final path = options.path;
    return path == '/service-categories' ||
        path == '/services' ||
        path.startsWith('/services/') ||
        path == '/property-types' ||
        path == '/slots';
  }

  bool _isRetryableReadError(DioException error) {
    return error.type == DioExceptionType.connectionTimeout ||
        error.type == DioExceptionType.receiveTimeout ||
        error.type == DioExceptionType.connectionError ||
        (error.type == DioExceptionType.unknown && error.response == null);
  }

  int _maxRetriesForError(DioException error) {
    // Error koneksi cepat (mis. soket keep-alive terputus saat Wi-Fi mati/nyala atau Apache restart)
    // diulang 2x; timeout penuh cukup diulang 1x agar pengguna tidak menunggu terlalu lama.
    if (error.type == DioExceptionType.connectionError ||
        (error.type == DioExceptionType.unknown && error.response == null)) {
      return 2;
    }
    return 1;
  }

  Future<Response<dynamic>> get(
    String path, {
    Map<String, dynamic>? queryParameters,
  }) async {
    var attempt = 0;

    while (true) {
      try {
        return await _dio.get(path, queryParameters: queryParameters);
      } on DioException catch (error) {
        final maxRetries = _isRetryableReadError(error)
            ? _maxRetriesForError(error)
            : 0;

        if (attempt >= maxRetries) {
          throw ApiException.fromDioException(error);
        }

        attempt++;
        if (_retryBaseDelay > Duration.zero) {
          await Future<void>.delayed(_retryBaseDelay * attempt);
        }
      }
    }
  }

  Future<Response<dynamic>> post(String path, {dynamic data}) async {
    try {
      return await _dio.post(path, data: data);
    } on DioException catch (error) {
      throw ApiException.fromDioException(error);
    }
  }

  Future<Response<dynamic>> put(String path, {dynamic data}) async {
    try {
      return await _dio.put(path, data: data);
    } on DioException catch (error) {
      throw ApiException.fromDioException(error);
    }
  }

  /// Unggah berkas multipart berbasis bytes agar berjalan identik di Flutter Web maupun Android.
  Future<Response<dynamic>> postMultipart(
    String path, {
    required List<int> fileBytes,
    required String fileName,
    String fileField = 'photo',
    Map<String, dynamic>? fields,
  }) async {
    try {
      final map = <String, dynamic>{
        ...?fields,
        fileField: MultipartFile.fromBytes(fileBytes, filename: fileName),
      };
      return await _dio.post(path, data: FormData.fromMap(map));
    } on DioException catch (error) {
      throw ApiException.fromDioException(error);
    }
  }
}
