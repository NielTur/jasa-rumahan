import 'package:core/core.dart';

class CustomerChatService {
  final ApiClient _apiClient = ApiClient.instance;

  Future<OrderChatThread> getMessages(String orderCode) async {
    final phone = await _guestPhoneOrNull(orderCode);

    final response = await _apiClient.get(
      '/orders/$orderCode/messages',
      queryParameters: phone == null ? null : {'phone': phone},
    );

    if (response.data is! Map) {
      throw const ApiException(message: 'Format pesan chat tidak sesuai.');
    }

    return OrderChatThread.fromJson(
      Map<String, dynamic>.from(response.data as Map),
    );
  }

  Future<OrderMessageItem> sendMessage({
    required String orderCode,
    required String body,
  }) async {
    final phone = await _guestPhoneOrNull(orderCode);

    final response = await _apiClient.post(
      '/orders/$orderCode/messages',
      data: {
        'body': body.trim(),
        'phone': ?phone,
      },
    );

    final data = response.data;
    if (data is! Map || data['data'] is! Map) {
      throw const ApiException(message: 'Gagal memproses pesan terkirim.');
    }

    return OrderMessageItem.fromJson(
      Map<String, dynamic>.from(data['data'] as Map),
    );
  }

  Future<String?> _guestPhoneOrNull(String orderCode) async {
    final token = await UserInfo.getToken();
    if (token != null && token.isNotEmpty) {
      return null;
    }

    final guestOrders = await UserInfo.getGuestOrders();
    for (final entry in guestOrders) {
      final code = entry['order_code'] ?? '';
      if (code.toUpperCase() == orderCode.toUpperCase()) {
        final phone = entry['phone'] ?? '';
        if (phone.isNotEmpty) return phone;
      }
    }

    throw const ApiException(
      message: 'Identitas pesanan tamu tidak ditemukan.',
    );
  }
}
