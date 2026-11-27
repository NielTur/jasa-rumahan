// File: apps/customer_app/lib/service/payment_redirect_stub.dart

void openBlankPaymentWindow() {}

Future<void> navigatePaymentWindow(String url) async {}

Future<String> openMidtransPopup({
  required String snapToken,
  required String clientKey,
  required bool isProduction,
  required String fallbackUrl,
}) async {
  return 'unsupported';
}

void closePaymentWindow() {}
