import 'payment_redirect_stub.dart'
    if (dart.library.js_interop) 'payment_redirect_web.dart'
    if (dart.library.io) 'payment_redirect_io.dart'
    as platform;

void openBlankPaymentWindow() {
  platform.openBlankPaymentWindow();
}

Future<void> navigatePaymentWindow(String url) {
  return platform.navigatePaymentWindow(url);
}

Future<String> openMidtransPopup({
  required String snapToken,
  required String clientKey,
  required bool isProduction,
  required String fallbackUrl,
}) {
  return platform.openMidtransPopup(
    snapToken: snapToken,
    clientKey: clientKey,
    isProduction: isProduction,
    fallbackUrl: fallbackUrl,
  );
}

void closePaymentWindow() {
  platform.closePaymentWindow();
}
