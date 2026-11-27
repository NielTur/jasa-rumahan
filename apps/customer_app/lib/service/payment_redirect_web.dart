// File: apps/customer_app/lib/service/payment_redirect_web.dart

import 'dart:async';
import 'dart:js_interop';

import 'package:web/web.dart' as web;

@JS('openMidtransSnapPopup')
external void _openMidtransSnapPopup(
  JSString snapToken,
  JSString clientKey,
  JSBoolean isProduction,
  JSString fallbackUrl,
  JSFunction onDone,
);

web.Window? _paymentWindow;

void openBlankPaymentWindow() {
  // Tidak membuka tab kosong karena pembayaran Web memakai Midtrans Snap Popup di tab yang sama.
}

Future<void> navigatePaymentWindow(String url) async {
  web.window.open(url, '_blank');
}

/// Membuka modal popup resmi Midtrans Snap (window.snap.pay) langsung di atas aplikasi Web.
Future<String> openMidtransPopup({
  required String snapToken,
  required String clientKey,
  required bool isProduction,
  required String fallbackUrl,
}) {
  final completer = Completer<String>();

  void handleDone(JSString status) {
    if (!completer.isCompleted) {
      completer.complete(status.toDart);
    }
  }

  _openMidtransSnapPopup(
    snapToken.toJS,
    clientKey.toJS,
    isProduction.toJS,
    fallbackUrl.toJS,
    handleDone.toJS,
  );

  return completer.future;
}

void closePaymentWindow() {
  _paymentWindow?.close();
  _paymentWindow = null;
}
