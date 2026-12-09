import 'package:core/core.dart';
import 'package:flutter/foundation.dart';

class CustomerChatService {
  CustomerChatService({
    ApiClient? apiClient,
    @visibleForTesting
    Future<dynamic> Function(
      String path, {
      Map<String, dynamic>? queryParameters,
    })?
    getRequest,
    @visibleForTesting
    Future<dynamic> Function(String path, {dynamic data})? postRequest,
  }) : _apiClient = apiClient ?? ApiClient.instance,
       _getRequest = getRequest,
       _postRequest = postRequest;

  final ApiClient _apiClient;
  final Future<dynamic> Function(
    String path, {
    Map<String, dynamic>? queryParameters,
  })?
  _getRequest;
  final Future<dynamic> Function(String path, {dynamic data})? _postRequest;

  Future<OrderChatThread> getMessages(String orderCode) async {
    final cleanCode = orderCode.trim().toUpperCase();
    final phone = await _guestPhoneOrNull(cleanCode);

    final responseData = _getRequest != null
        ? await _getRequest(
            '/orders/$cleanCode/messages',
            queryParameters: phone == null ? null : {'phone': phone},
          )
        : (await _apiClient.get(
            '/orders/$cleanCode/messages',
            queryParameters: phone == null ? null : {'phone': phone},
          )).data;

    if (responseData is! Map) {
      throw const ApiException(message: 'Format pesan chat tidak sesuai.');
    }

    return OrderChatThread.fromJson(
      Map<String, dynamic>.from(responseData),
    );
  }

  Future<OrderMessageItem> sendMessage({
    required String orderCode,
    required String body,
  }) async {
    final cleanCode = orderCode.trim().toUpperCase();
    final phone = await _guestPhoneOrNull(cleanCode);

    final data = _postRequest != null
        ? await _postRequest(
            '/orders/$cleanCode/messages',
            data: {'body': body.trim(), 'phone': ?phone},
          )
        : (await _apiClient.post(
            '/orders/$cleanCode/messages',
            data: {'body': body.trim(), 'phone': ?phone},
          )).data;

    if (data is! Map || data['data'] is! Map) {
      throw const ApiException(message: 'Gagal memproses pesan terkirim.');
    }

    return OrderMessageItem.fromJson(
      Map<String, dynamic>.from(data['data'] as Map),
    );
  }

  /// Saat login, tetap kirim nomor HP lokal bila pesanan tercatat di riwayat tamu
  /// agar chat pesanan tamu beda nomor HP tidak 404 atau terkena throttle polling.
  Future<String?> _guestPhoneOrNull(String orderCode) async {
    final token = await UserInfo.getToken();
    final guestPhone = await _findGuestPhone(orderCode);

    if (token != null && token.isNotEmpty) {
      return guestPhone;
    }

    if (guestPhone != null) {
      return guestPhone;
    }

    throw const ApiException(
      message: 'Identitas pesanan tamu tidak ditemukan.',
    );
  }

  Future<String?> _findGuestPhone(String orderCode) async {
    final normalizedCode = orderCode.trim().toUpperCase();
    if (normalizedCode.isEmpty) return null;

    final guestOrders = await UserInfo.getGuestOrders();
    for (final entry in guestOrders) {
      final code = (entry['order_code'] ?? '').trim().toUpperCase();
      if (code == normalizedCode) {
        final phone = (entry['phone'] ?? '').trim();
        if (phone.isNotEmpty) return phone;
      }
    }

    return null;
  }
}
