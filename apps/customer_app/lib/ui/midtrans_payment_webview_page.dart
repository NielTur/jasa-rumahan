import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:webview_flutter/webview_flutter.dart';

import '../theme/app_colors.dart';
import '../theme/app_theme.dart';

/// Klasifikasi keputusan navigasi URL di dalam WebView Midtrans Snap.
enum MidtransNavigationAction {
  /// Lanjutkan navigasi di dalam WebView (Midtrans Snap, 3DS bank, QRIS, VA).
  allow,

  /// Skema aplikasi eksternal (gojek://, shopeeid://, dana://, intent://, dll.).
  externalApp,

  /// URL callback/finish kembali ke merchant -> tutup WebView & cek status ke backend (F-8).
  finishAndClose,
}

/// Menentukan tindakan aman untuk setiap URL yang diminta di WebView pembayaran Midtrans.
MidtransNavigationAction classifyMidtransNavigation(String url) {
  final uri = Uri.tryParse(url.trim());
  if (uri == null || !uri.hasScheme) {
    return MidtransNavigationAction.allow;
  }

  final scheme = uri.scheme.toLowerCase();
  if (scheme == 'about') {
    return MidtransNavigationAction.allow;
  }

  if (scheme != 'http' && scheme != 'https') {
    return MidtransNavigationAction.externalApp;
  }

  final host = uri.host.toLowerCase();
  final isMidtransHost =
      host == 'midtrans.com' ||
      host.endsWith('.midtrans.com') ||
      host.endsWith('.veritrans.co.id');

  if (!isMidtransHost) {
    final txStatus = uri.queryParameters['transaction_status']?.toLowerCase();
    final statusCode = uri.queryParameters['status_code'];
    final pathLower = uri.path.toLowerCase();

    if (txStatus == 'settlement' ||
        txStatus == 'capture' ||
        statusCode == '200' ||
        pathLower.endsWith('/finish')) {
      return MidtransNavigationAction.finishAndClose;
    }
  }

  return MidtransNavigationAction.allow;
}

/// Halaman pembayaran Midtrans di dalam aplikasi (Android/iOS) menggunakan `webview_flutter`.
/// Sesuai F-8: penutupan halaman tidak menyimpulkan lunas; pemanggil wajib cek status ke backend.
class MidtransPaymentWebViewPage extends StatefulWidget {
  final String redirectUrl;
  final String orderCode;

  const MidtransPaymentWebViewPage({
    super.key,
    required this.redirectUrl,
    required this.orderCode,
  });

  @override
  State<MidtransPaymentWebViewPage> createState() =>
      _MidtransPaymentWebViewPageState();
}

class _MidtransPaymentWebViewPageState
    extends State<MidtransPaymentWebViewPage> {
  late final WebViewController _controller;

  int _progress = 0;
  String? _errorMessage;
  bool _closing = false;

  @override
  void initState() {
    super.initState();

    final initialUri = Uri.tryParse(widget.redirectUrl.trim());
    _controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setBackgroundColor(Colors.white)
      ..setNavigationDelegate(
        NavigationDelegate(
          onProgress: (progress) {
            if (!mounted) return;
            setState(() => _progress = progress);
          },
          onPageStarted: (_) {
            if (!mounted) return;
            if (_errorMessage != null) {
              setState(() => _errorMessage = null);
            }
          },
          onNavigationRequest: (request) {
            final action = classifyMidtransNavigation(request.url);
            switch (action) {
              case MidtransNavigationAction.externalApp:
                _openExternalDeepLink(request.url);
                return NavigationDecision.prevent;
              case MidtransNavigationAction.finishAndClose:
                _closeAndCheckStatus();
                return NavigationDecision.prevent;
              case MidtransNavigationAction.allow:
                return NavigationDecision.navigate;
            }
          },
          onWebResourceError: (error) {
            // Abaikan error sub-resource (ikon/tracker) agar halaman utama tetap tampil.
            if (error.isForMainFrame != true || !mounted) return;
            final description = error.description.trim();
            setState(() {
              _errorMessage = description.isNotEmpty
                  ? description
                  : 'Gagal memuat halaman pembayaran Midtrans.';
            });
          },
        ),
      );

    if (initialUri != null &&
        (initialUri.scheme == 'http' || initialUri.scheme == 'https')) {
      _controller.loadRequest(initialUri);
    } else {
      _errorMessage = 'URL halaman pembayaran Midtrans tidak valid.';
    }
  }

  void _closeAndCheckStatus() {
    if (_closing || !mounted) return;
    _closing = true;
    Navigator.of(context).pop(true);
  }

  Future<void> _openExternalDeepLink(String rawUrl) async {
    final uri = Uri.tryParse(rawUrl);
    if (uri == null) return;

    try {
      final launched = await launchUrl(
        uri,
        mode: LaunchMode.externalApplication,
      );
      if (!mounted) return;
      if (!launched) {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            const SnackBar(
              content: Text(
                'Aplikasi pembayaran terkait tidak ditemukan di perangkat ini.',
              ),
            ),
          );
      }
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(
            content: Text(
              'Tidak dapat membuka aplikasi pembayaran eksternal dari perangkat ini.',
            ),
          ),
        );
    }
  }

  Future<void> _reload() async {
    final uri = Uri.tryParse(widget.redirectUrl.trim());
    setState(() {
      _errorMessage = null;
      _progress = 0;
    });
    if (uri != null && (uri.scheme == 'http' || uri.scheme == 'https')) {
      await _controller.loadRequest(uri);
    }
  }

  Future<void> _openInExternalBrowser() async {
    final uri = Uri.tryParse(widget.redirectUrl.trim());
    if (uri == null) return;

    try {
      final launched = await launchUrl(
        uri,
        mode: LaunchMode.externalApplication,
      );
      if (!mounted) return;
      if (!launched) {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            const SnackBar(
              content: Text('Tidak dapat membuka browser di perangkat ini.'),
            ),
          );
      }
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(
            content: Text('Tidak dapat membuka browser di perangkat ini.'),
          ),
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final showProgress = _progress < 100 && _errorMessage == null;

    return Scaffold(
      backgroundColor: AppColors.canvasCream,
      appBar: AppBar(
        leading: IconButton(
          onPressed: _closeAndCheckStatus,
          icon: const Icon(Icons.close_rounded),
          tooltip: 'Tutup',
        ),
        title: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Pembayaran Midtrans'),
            Text(
              '#${widget.orderCode}',
              style: AppTheme.mono(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: AppColors.mutedStone,
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: _closeAndCheckStatus,
            child: const Text('Cek Status'),
          ),
        ],
        bottom: showProgress
            ? PreferredSize(
                preferredSize: const Size.fromHeight(3),
                child: LinearProgressIndicator(
                  value: _progress > 0 ? _progress / 100 : null,
                  minHeight: 3,
                  backgroundColor: AppColors.mintTint,
                  valueColor: const AlwaysStoppedAnimation<Color>(
                    AppColors.forestDeep,
                  ),
                ),
              )
            : null,
      ),
      body: _errorMessage != null
          ? _buildErrorState()
          : WebViewWidget(controller: _controller),
    );
  }

  Widget _buildErrorState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Card(
          child: Padding(
            padding: const EdgeInsets.all(22),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Icon(
                  Icons.wifi_off_outlined,
                  size: 44,
                  color: AppColors.mutedStone,
                ),
                const SizedBox(height: 12),
                Text(
                  'Halaman Pembayaran Gagal Dimuat',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 6),
                Text(
                  _errorMessage ?? 'Periksa koneksi internet Anda lalu coba lagi.',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: AppColors.mutedStone,
                  ),
                ),
                const SizedBox(height: 18),
                FilledButton.icon(
                  onPressed: _reload,
                  icon: const Icon(Icons.refresh_rounded, size: 18),
                  label: const Text('Muat Ulang'),
                ),
                const SizedBox(height: 10),
                OutlinedButton.icon(
                  onPressed: _openInExternalBrowser,
                  icon: const Icon(Icons.open_in_browser_rounded, size: 18),
                  label: const Text('Buka di Browser'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
