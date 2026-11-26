import 'package:core/core.dart';

class PaymentCheckout {
  final String snapToken;
  final String redirectUrl;
  final String gatewayOrderId;
  final String clientKey;
  final bool isProduction;
  final DateTime? expiredAt;

  const PaymentCheckout({
    required this.snapToken,
    required this.redirectUrl,
    required this.gatewayOrderId,
    this.clientKey = '',
    this.isProduction = false,
    this.expiredAt,
  });

  factory PaymentCheckout.fromJson(Map<String, dynamic> json) {
    final data = json['data'] is Map
        ? Map<String, dynamic>.from(json['data'] as Map)
        : json;

    final redirectUrl = data['redirect_url']?.toString() ?? '';

    if (redirectUrl.isEmpty) {
      throw const FormatException('URL pembayaran tidak tersedia.');
    }

    return PaymentCheckout(
      snapToken: data['snap_token']?.toString() ?? '',
      redirectUrl: redirectUrl,
      gatewayOrderId: data['gateway_order_id']?.toString() ?? '',
      clientKey: data['client_key']?.toString() ?? '',
      isProduction: data['is_production'] == true,
      expiredAt: DateTime.tryParse(data['expired_at']?.toString() ?? ''),
    );
  }
}

class PaymentStatus {
  final String orderCode;
  final String orderStatus;
  final String trackingStage;
  final Map<String, dynamic>? payment;

  const PaymentStatus({
    required this.orderCode,
    required this.orderStatus,
    required this.trackingStage,
    this.payment,
  });

  factory PaymentStatus.fromJson(Map<String, dynamic> json) {
    final data = json['data'] is Map
        ? Map<String, dynamic>.from(json['data'] as Map)
        : json;

    final paymentData = data['payment'];

    return PaymentStatus(
      orderCode: data['order_code']?.toString() ?? '',
      orderStatus: data['order_status']?.toString() ?? '',
      trackingStage: data['tracking_stage']?.toString() ?? '',
      payment: paymentData is Map
          ? Map<String, dynamic>.from(paymentData)
          : null,
    );
  }
}

class PaymentService {
  final ApiClient _apiClient = ApiClient.instance;

  bool get isLocalDevBackend {
    final url = _apiClient.baseUrl.toLowerCase();
    return url.contains('127.0.0.1') ||
        url.contains('localhost') ||
        url.contains('10.0.2.2');
  }

  // Membuat transaksi Snap Midtrans untuk pesanan yang menunggu pembayaran.
  Future<PaymentCheckout> createCheckout(String orderCode) async {
    final phone = await _guestPhone(orderCode);

    final response = await _apiClient.post(
      '/orders/$orderCode/payments',
      data: phone == null ? {} : {'phone': phone},
    );

    if (response.data is! Map) {
      throw const ApiException(message: 'Respons pembayaran tidak sesuai.');
    }

    try {
      return PaymentCheckout.fromJson(
        Map<String, dynamic>.from(response.data as Map),
      );
    } on FormatException {
      throw const ApiException(message: 'URL pembayaran tidak tersedia.');
    }
  }

  // Mengambil status pembayaran terbaru dari backend (termasuk fallback Status API Midtrans).
  Future<PaymentStatus> getStatus(String orderCode) async {
    final phone = await _guestPhone(orderCode);

    final response = await _apiClient.get(
      '/orders/$orderCode/payment',
      queryParameters: phone == null ? null : {'phone': phone},
    );

    if (response.data is! Map) {
      throw const ApiException(
        message: 'Respons status pembayaran tidak sesuai.',
      );
    }

    return PaymentStatus.fromJson(
      Map<String, dynamic>.from(response.data as Map),
    );
  }

  // Khusus mode APP_ENV=local (cadangan demo sesuai DECISIONS §4 bila tunnel tidak aktif).
  Future<Map<String, dynamic>> simulatePaidDev(String orderCode) async {
    final response = await _apiClient.post('/dev/orders/$orderCode/simulate-paid');
    final body = response.data;
    if (body is! Map || body['data'] is! Map) {
      throw const ApiException(message: 'Respons simulasi pembayaran tidak sesuai.');
    }
    return Map<String, dynamic>.from(body['data'] as Map);
  }

  // Login memakai token; guest memakai nomor HP dari penyimpanan lokal.
  Future<String?> _guestPhone(String orderCode) async {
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
      message: 'Identitas pesanan guest tidak ditemukan.',
    );
  }
}
