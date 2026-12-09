import 'package:core/core.dart';
import 'package:flutter/foundation.dart';

class OrderHistoryService {
  OrderHistoryService({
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

  // Mengingat kode pesanan tamu yang butuh parameter phone pada status-history
  // agar polling berkala tidak terus memicu 404/throttle di server.
  final Set<String> _guestStatusHistoryCodes = <String>{};

  Future<dynamic> _get(
    String path, {
    Map<String, dynamic>? queryParameters,
  }) async {
    if (_getRequest != null) {
      return _getRequest(path, queryParameters: queryParameters);
    }
    final response = await _apiClient.get(
      path,
      queryParameters: queryParameters,
    );
    return response.data;
  }

  Future<dynamic> _post(String path, {dynamic data}) async {
    if (_postRequest != null) {
      return _postRequest(path, data: data);
    }
    final response = await _apiClient.post(path, data: data);
    return response.data;
  }

  /// Mengambil daftar pesanan customer.
  /// Login: menggabungkan riwayat akun dari server + pesanan tamu lokal yang belum
  /// diklaim (mis. beda nomor HP), dedup per kode pesanan, dan urutkan terbaru dulu.
  /// Guest: mengambil berdasarkan daftar lokal (terbaru di atas).
  Future<List<Map<String, dynamic>>> getOrders() async {
    final token = await UserInfo.getToken();

    if (token != null && token.isNotEmpty) {
      final data = await _get(
        '/customer/orders',
        queryParameters: {'per_page': 50},
      );

      if (data is! Map || data['data'] is! List) {
        throw const ApiException(
          message: 'Format riwayat pesanan tidak sesuai.',
        );
      }

      // Pesanan dari server diproses lebih dulu agar selalu diprioritaskan saat dedup.
      final merged = <Map<String, dynamic>>[];
      final seenCodes = <String>{};

      for (final item in data['data'] as List) {
        final order = Map<String, dynamic>.from(item as Map);
        final code = _normalizeCode(order['order_code']);
        if (code.isNotEmpty && !seenCodes.add(code)) {
          continue;
        }
        merged.add(order);
      }

      // Gabungkan pesanan tamu lokal yang belum ada di daftar akun server.
      final guestOrders = await UserInfo.getGuestOrders();
      for (final entry in guestOrders) {
        final code = _normalizeCode(entry['order_code']);
        final phone = (entry['phone'] ?? '').trim();

        if (code.isEmpty || phone.isEmpty || seenCodes.contains(code)) {
          continue;
        }

        try {
          final trackData = await _post(
            '/orders/track',
            data: {'order_code': code, 'phone': phone},
          );

          final trackedOrder = _extractOrder(trackData);
          final returnedCode = _normalizeCode(trackedOrder['order_code']);
          final effectiveCode = returnedCode.isNotEmpty ? returnedCode : code;

          if (seenCodes.contains(effectiveCode)) {
            continue;
          }

          seenCodes.add(code);
          seenCodes.add(effectiveCode);
          merged.add(trackedOrder);
        } on ApiException {
          // Pesanan tamu lokal yang tidak valid/kedaluwarsa dilewati agar tidak mengganggu daftar akun.
        }
      }

      return _sortOrdersNewestFirst(merged);
    }

    final guestOrders = await UserInfo.getGuestOrders();
    if (guestOrders.isEmpty) return [];

    final results = <Map<String, dynamic>>[];

    for (final entry in guestOrders) {
      final code = entry['order_code'] ?? '';
      final phone = entry['phone'] ?? '';

      if (code.isEmpty || phone.isEmpty) continue;

      try {
        final trackData = await _post(
          '/orders/track',
          data: {'order_code': code, 'phone': phone},
        );

        results.add(_extractOrder(trackData));
      } on ApiException {
        // Pesanan yang tidak ditemukan dilewati.
      }
    }

    // Urutan guestOrders sudah terbaru di indeks 0.
    return results;
  }

  /// Melacak pesanan guest secara manual dengan kode + nomor HP, lalu menyimpannya lokal.
  Future<Map<String, dynamic>> trackAndSaveGuestOrder({
    required String orderCode,
    required String phone,
  }) async {
    final cleanCode = _normalizeCode(orderCode);
    final cleanPhone = phone.trim();

    final data = await _post(
      '/orders/track',
      data: {'order_code': cleanCode, 'phone': cleanPhone},
    );

    final order = _extractOrder(data);

    await UserInfo.saveGuestOrder(orderCode: cleanCode, phone: cleanPhone);
    return order;
  }

  /// Mengambil detail pesanan berdasarkan kode.
  /// Saat login, jika GET /orders/{code} membalas 404 (pesanan tamu belum diklaim),
  /// fallback ke POST /orders/track menggunakan nomor HP tamu lokal.
  Future<Map<String, dynamic>> getOrderDetail(String orderCode) async {
    final cleanCode = _normalizeCode(orderCode);
    final token = await UserInfo.getToken();

    if (token != null && token.isNotEmpty) {
      try {
        final data = await _get('/orders/$cleanCode');
        return _extractOrder(data);
      } on ApiException catch (error) {
        if (error.statusCode != 404) rethrow;

        final phone = await _findGuestPhone(cleanCode);
        if (phone == null) rethrow;

        final fallbackData = await _post(
          '/orders/track',
          data: {'order_code': cleanCode, 'phone': phone},
        );
        return _extractOrder(fallbackData);
      }
    }

    final phone = await _findGuestPhone(cleanCode);

    if (phone == null) {
      throw const ApiException(
        message: 'Identitas pesanan guest tidak ditemukan.',
      );
    }

    final data = await _post(
      '/orders/track',
      data: {'order_code': cleanCode, 'phone': phone},
    );

    return _extractOrder(data);
  }

  /// Mengambil riwayat perubahan status.
  /// Saat login, jika membalas 404 untuk pesanan tamu belum diklaim,
  /// ulangi dengan query phone dari riwayat lokal.
  Future<List<Map<String, dynamic>>> getStatusHistory(String orderCode) async {
    final cleanCode = _normalizeCode(orderCode);
    final token = await UserInfo.getToken();

    if (token != null && token.isNotEmpty) {
      if (_guestStatusHistoryCodes.contains(cleanCode)) {
        final cachedPhone = await _findGuestPhone(cleanCode);
        if (cachedPhone != null) {
          final data = await _get(
            '/orders/$cleanCode/status-history',
            queryParameters: {'phone': cachedPhone},
          );
          return _extractStatusHistory(data);
        }
      }

      try {
        final data = await _get('/orders/$cleanCode/status-history');
        return _extractStatusHistory(data);
      } on ApiException catch (error) {
        if (error.statusCode != 404) rethrow;

        final phone = await _findGuestPhone(cleanCode);
        if (phone == null) rethrow;

        final fallbackData = await _get(
          '/orders/$cleanCode/status-history',
          queryParameters: {'phone': phone},
        );
        _guestStatusHistoryCodes.add(cleanCode);
        return _extractStatusHistory(fallbackData);
      }
    }

    final phone = await _findGuestPhone(cleanCode);

    if (phone == null) {
      throw const ApiException(message: 'Nomor HP guest tidak ditemukan.');
    }

    final data = await _get(
      '/orders/$cleanCode/status-history',
      queryParameters: {'phone': phone},
    );

    return _extractStatusHistory(data);
  }

  /// Mencari nomor HP berdasarkan kode pesanan guest (case-insensitive).
  Future<String?> _findGuestPhone(String orderCode) async {
    final normalizedCode = _normalizeCode(orderCode);
    if (normalizedCode.isEmpty) return null;

    final guestOrders = await UserInfo.getGuestOrders();

    for (final entry in guestOrders) {
      final code = _normalizeCode(entry['order_code']);

      if (code == normalizedCode) {
        final phone = (entry['phone'] ?? '').trim();
        return phone.isEmpty ? null : phone;
      }
    }

    return null;
  }

  String _normalizeCode(dynamic value) {
    return value?.toString().trim().toUpperCase() ?? '';
  }

  /// Mengurutkan daftar pesanan gabungan dari yang terbaru:
  /// prioritas created_at desc -> id desc -> scheduled_at desc -> urutan asal.
  List<Map<String, dynamic>> _sortOrdersNewestFirst(
    List<Map<String, dynamic>> orders,
  ) {
    if (orders.length <= 1) return orders;

    final indexed = orders.asMap().entries.toList();
    indexed.sort((a, b) {
      final byCreated = _compareNullableDateDesc(
        _parseDate(a.value['created_at']),
        _parseDate(b.value['created_at']),
      );
      if (byCreated != 0) return byCreated;

      final byId = _compareNullableIntDesc(
        _parseInt(a.value['id']),
        _parseInt(b.value['id']),
      );
      if (byId != 0) return byId;

      final byScheduled = _compareNullableDateDesc(
        _parseDate(a.value['scheduled_at']),
        _parseDate(b.value['scheduled_at']),
      );
      if (byScheduled != 0) return byScheduled;

      return a.key.compareTo(b.key);
    });

    return indexed.map((entry) => entry.value).toList();
  }

  DateTime? _parseDate(dynamic raw) {
    final text = raw?.toString().trim();
    if (text == null || text.isEmpty) return null;
    return DateTime.tryParse(text)?.toUtc();
  }

  int? _parseInt(dynamic raw) {
    if (raw is int) return raw;
    if (raw is num) return raw.toInt();
    return int.tryParse(raw?.toString().trim() ?? '');
  }

  int _compareNullableDateDesc(DateTime? a, DateTime? b) {
    if (a == null && b == null) return 0;
    if (a == null) return 1;
    if (b == null) return -1;
    return b.compareTo(a);
  }

  int _compareNullableIntDesc(int? a, int? b) {
    if (a == null && b == null) return 0;
    if (a == null) return 1;
    if (b == null) return -1;
    return b.compareTo(a);
  }

  Map<String, dynamic> _extractOrder(dynamic responseData) {
    if (responseData is! Map || responseData['data'] is! Map) {
      throw const ApiException(message: 'Format detail pesanan tidak sesuai.');
    }

    return Map<String, dynamic>.from(responseData['data'] as Map);
  }

  List<Map<String, dynamic>> _extractStatusHistory(dynamic responseData) {
    if (responseData is! Map || responseData['data'] is! List) {
      throw const ApiException(message: 'Format riwayat status tidak sesuai.');
    }

    return (responseData['data'] as List)
        .map((item) => Map<String, dynamic>.from(item as Map))
        .toList();
  }
}
