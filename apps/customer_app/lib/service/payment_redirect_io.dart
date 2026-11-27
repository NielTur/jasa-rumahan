// File: apps/customer_app/lib/service/payment_redirect_io.dart

import 'package:url_launcher/url_launcher.dart';

void openBlankPaymentWindow() {}

Future<void> navigatePaymentWindow(String url) async {
  final uri = Uri.tryParse(url);

  if (uri == null || !uri.hasScheme || !uri.hasAuthority) {
    throw const FormatException('URL pembayaran tidak valid.');
  }

  final opened = await launchUrl(uri, mode: LaunchMode.externalApplication);

  if (!opened) {
    throw Exception('Tidak dapat membuka halaman pembayaran.');
  }
}

Future<String> openMidtransPopup({
  required String snapToken,
  required String clientKey,
  required bool isProduction,
  required String fallbackUrl,
}) async {
  await navigatePaymentWindow(fallbackUrl);
  return 'external';
}

void closePaymentWindow() {}
