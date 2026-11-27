import 'package:flutter/foundation.dart';
import 'package:dio/dio.dart';

import '../model/user_info.dart';
import 'api_exception.dart';

class ApiClient {
  ApiClient._internal() {
    _dio = Dio(
      BaseOptions(
        // Gunakan 127.0.0.1 di Web agar tidak terkena jeda IPv6 ::1 pada Windows Laragon.
        baseUrl: const String.fromEnvironment(
          'API_BASE_URL',
          defaultValue: kIsWeb
              ? 'http://127.0.0.1:8000/api'
              : 'http://10.0.2.2:8000/api',
        ),
        connectTimeout: const Duration(seconds: 25),
        receiveTimeout: const Duration(seconds: 30),
        // Hindari sendTimeout pada Flutter Web (BrowserHttpClientAdapter XHR quirk pada POST).
        sendTimeout: kIsWeb ? null : const Duration(seconds: 30),
        headers: {'Accept': 'application/json'},
      ),
    );

    _dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) async {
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

  static final ApiClient instance = ApiClient._internal();

  late final Dio _dio;

  String get baseUrl => _dio.options.baseUrl;

  bool _isRetryableReadError(DioException error) {
    return error.type == DioExceptionType.connectionTimeout ||
        error.type == DioExceptionType.receiveTimeout ||
        error.type == DioExceptionType.connectionError;
  }

  Future<Response<dynamic>> get(
    String path, {
    Map<String, dynamic>? queryParameters,
  }) async {
    try {
      return await _dio.get(path, queryParameters: queryParameters);
    } on DioException catch (error) {
      // Retry otomatis 1x khusus pembacaan GET jika soket cold-start sempat lambat/timeout.
      if (_isRetryableReadError(error)) {
        await Future<void>.delayed(const Duration(milliseconds: 250));
        try {
          return await _dio.get(path, queryParameters: queryParameters);
        } on DioException catch (retryError) {
          throw ApiException.fromDioException(retryError);
        }
      }
      throw ApiException.fromDioException(error);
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
