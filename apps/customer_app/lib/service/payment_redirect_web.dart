// File: apps/customer_app/lib/service/payment_redirect_web.dart

import 'package:web/web.dart' as web;

web.Window? _paymentWindow;

void openBlankPaymentWindow() {
  // Tab dibuka langsung ketika tombol pembayaran diklik.
  _paymentWindow = web.window.open('about:blank', '_blank');
}

Future<void> navigatePaymentWindow(String url) async {
  final target = _paymentWindow;
  _paymentWindow = null;

  if (target != null) {
    target.location.href = url;
  } else {
    // Jika popup diblokir, gunakan tab aktif.
    web.window.location.href = url;
  }
}

void closePaymentWindow() {
  _paymentWindow?.close();
  _paymentWindow = null;
}
