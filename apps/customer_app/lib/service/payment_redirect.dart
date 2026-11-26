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

void closePaymentWindow() {
  platform.closePaymentWindow();
}
