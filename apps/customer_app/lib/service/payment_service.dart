import 'package:core/core.dart';
import 'package:flutter/foundation.dart';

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
  PaymentService({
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

  bool get isLocalDevBackend {
    final url = _apiClient.baseUrl.toLowerCase();
    return url.contains('127.0.0.1') ||
        url.contains('localhost') ||
        url.contains('10.0.2.2');
  }

  // Membuat transaksi Snap Midtrans untuk pesanan yang menunggu pembayaran.
  Future<PaymentCheckout> createCheckout(String orderCode) async {
    final cleanCode = orderCode.trim().toUpperCase();
    final phone = await _guestPhone(cleanCode);

    final responseData = _postRequest != null
        ? await _postRequest(
            '/orders/$cleanCode/payments',
            data: phone == null ? {} : {'phone': phone},
          )
        : (await _apiClient.post(
            '/orders/$cleanCode/payments',
            data: phone == null ? {} : {'phone': phone},
          )).data;

    if (responseData is! Map) {
      throw const ApiException(message: 'Respons pembayaran tidak sesuai.');
    }

    try {
      return PaymentCheckout.fromJson(
        Map<String, dynamic>.from(responseData),
      );
    } on FormatException {
      throw const ApiException(message: 'URL pembayaran tidak tersedia.');
    }
  }

  // Mengambil status pembayaran terbaru dari backend (termasuk fallback Status API Midtrans).
  Future<PaymentStatus> getStatus(String orderCode) async {
    final cleanCode = orderCode.trim().toUpperCase();
    final phone = await _guestPhone(cleanCode);

    final responseData = _getRequest != null
        ? await _getRequest(
            '/orders/$cleanCode/payment',
            queryParameters: phone == null ? null : {'phone': phone},
          )
        : (await _apiClient.get(
            '/orders/$cleanCode/payment',
            queryParameters: phone == null ? null : {'phone': phone},
          )).data;

    if (responseData is! Map) {
      throw const ApiException(
        message: 'Respons status pembayaran tidak sesuai.',
      );
    }

    return PaymentStatus.fromJson(
      Map<String, dynamic>.from(responseData),
    );
  }

  // Khusus mode APP_ENV=local (cadangan demo sesuai DECISIONS §4 bila tunnel tidak aktif).
  Future<Map<String, dynamic>> simulatePaidDev(String orderCode) async {
    final cleanCode = orderCode.trim().toUpperCase();
    final body = _postRequest != null
        ? await _postRequest('/dev/orders/$cleanCode/simulate-paid')
        : (await _apiClient.post('/dev/orders/$cleanCode/simulate-paid')).data;
    if (body is! Map || body['data'] is! Map) {
      throw const ApiException(
        message: 'Respons simulasi pembayaran tidak sesuai.',
      );
    }
    return Map<String, dynamic>.from(body['data'] as Map);
  }

  // Login memakai token; jika pesanan ada di riwayat tamu lokal, nomor HP tetap dikirim
  // agar pembayaran pesanan tamu beda nomor HP tetap lolos tanpa 404/throttle.
  Future<String?> _guestPhone(String orderCode) async {
    final token = await UserInfo.getToken();
    final guestPhone = await _findGuestPhone(orderCode);

    if (token != null && token.isNotEmpty) {
      return guestPhone;
    }

    if (guestPhone != null) {
      return guestPhone;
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

        if (phone.isNotEmpty) return phone;
      }
    }

    return null;
  }
}
