// File: apps/customer_app/lib/service/payment_redirect_io.dart

import 'package:url_launcher/url_launcher.dart';

void openBlankPaymentWindow() {
  // Tidak diperlukan untuk Android.
}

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

void closePaymentWindow() {
  // Browser eksternal tidak dikendalikan oleh aplikasi.
}
