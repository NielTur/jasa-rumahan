import 'package:core/core.dart';

class MitraChatService {
  MitraChatService({ApiClient? apiClient})
    : _apiClient = apiClient ?? ApiClient.instance;

  final ApiClient _apiClient;

  Future<OrderChatThread> getMessages(String orderCode) async {
    final response = await _apiClient.get('/mitra/orders/$orderCode/messages');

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
    final response = await _apiClient.post(
      '/mitra/orders/$orderCode/messages',
      data: {'body': body.trim()},
    );

    final data = response.data;
    if (data is! Map || data['data'] is! Map) {
      throw const ApiException(message: 'Gagal mengirim pesan.');
    }

    return OrderMessageItem.fromJson(
      Map<String, dynamic>.from(data['data'] as Map),
    );
  }
}
