import 'package:core/core.dart';
import 'package:flutter/foundation.dart';

class CustomerOrderActionService {
  CustomerOrderActionService({
    ApiClient? apiClient,
    @visibleForTesting
    Future<dynamic> Function(String path, {dynamic data})? postRequest,
  }) : _apiClient = apiClient ?? ApiClient.instance,
       _postRequest = postRequest;

  final ApiClient _apiClient;
  final Future<dynamic> Function(String path, {dynamic data})? _postRequest;

  Future<Map<String, dynamic>> cancelOrder({
    required String orderCode,
    String? reason,
  }) async {
    final cleanCode = orderCode.trim().toUpperCase();
    final data = await _guestIdentity(cleanCode);

    if (reason != null && reason.trim().isNotEmpty) {
      data['reason'] = reason.trim();
    }

    return _sendAction('/orders/$cleanCode/cancel', data);
  }

  Future<Map<String, dynamic>> confirmCompletion({
    required String orderCode,
  }) async {
    final cleanCode = orderCode.trim().toUpperCase();
    final data = await _guestIdentity(cleanCode);

    return _sendAction('/orders/$cleanCode/confirm-completion', data);
  }

  /// Mengirim rating bintang (1..5) dan ulasan opsional untuk mitra pada pesanan selesai.
  Future<Map<String, dynamic>> submitRating(
    String orderCode, {
    required int rating,
    String? review,
    String? phone,
  }) async {
    final cleanCode = orderCode.trim().toUpperCase();
    final token = await UserInfo.getToken();
    final data = <String, dynamic>{'rating': rating};
    final explicitPhone = phone?.trim();

    if (token != null && token.isNotEmpty) {
      // Saat login, sertakan nomor HP lokal (atau dari detail pesanan) bila ada
      // agar pesanan tamu beda nomor HP yang belum diklaim tetap lolos akses di server.
      final fallbackPhone =
          await _findGuestPhone(cleanCode) ??
          ((explicitPhone != null && explicitPhone.isNotEmpty)
              ? explicitPhone
              : null);
      if (fallbackPhone != null) {
        data['phone'] = fallbackPhone;
      }
    } else if (explicitPhone != null && explicitPhone.isNotEmpty) {
      data['phone'] = explicitPhone;
    } else {
      data.addAll(await _guestIdentity(cleanCode));
    }

    if (review != null && review.trim().isNotEmpty) {
      data['review'] = review.trim();
    }

    return _sendAction('/orders/$cleanCode/rating', data);
  }

  /// Menyiapkan payload phone untuk verifikasi akses pesanan tamu.
  /// Saat login, nomor HP lokal tetap dikirim bila pesanan ada di riwayat tamu
  /// (aman untuk pesanan yang sudah diklaim dan mencegah 404 pada pesanan beda nomor HP).
  Future<Map<String, dynamic>> _guestIdentity(String orderCode) async {
    final token = await UserInfo.getToken();
    final guestPhone = await _findGuestPhone(orderCode);

    if (token != null && token.isNotEmpty) {
      return guestPhone != null ? {'phone': guestPhone} : {};
    }

    if (guestPhone != null) {
      return {'phone': guestPhone};
    }

    throw const ApiException(
      message: 'Identitas pesanan guest tidak ditemukan.',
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

        if (phone.isNotEmpty) {
          return phone;
        }
      }
    }

    return null;
  }

  Future<Map<String, dynamic>> _sendAction(
    String path,
    Map<String, dynamic> data,
  ) async {
    final responseData = _postRequest != null
        ? await _postRequest(path, data: data)
        : (await _apiClient.post(path, data: data)).data;

    if (responseData is! Map || responseData['data'] is! Map) {
      throw const ApiException(
        message: 'Format respons tindakan pesanan tidak sesuai.',
      );
    }

    return Map<String, dynamic>.from(responseData['data'] as Map);
  }
}
