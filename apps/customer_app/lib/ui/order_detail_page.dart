import 'dart:async';

import 'package:core/core.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../service/customer_order_action_service.dart';
import '../service/order_history_service.dart';
import '../service/payment_redirect.dart';
import '../service/payment_service.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import 'midtrans_payment_webview_page.dart';
import 'order_chat_page.dart';
import 'order_tracking_page.dart';
import 'widgets/mitra_rating_widgets.dart';

class OrderDetailPage extends StatefulWidget {
  final String orderCode;
  final OrderHistoryService? orderService;
  final CustomerOrderActionService? actionService;
  final PaymentService? paymentService;
  final Future<bool> Function(Uri uri)? onLaunchUrl;

  const OrderDetailPage({
    super.key,
    required this.orderCode,
    this.orderService,
    this.actionService,
    this.paymentService,
    this.onLaunchUrl,
  });

  @override
  State<OrderDetailPage> createState() => _OrderDetailPageState();
}

class _OrderDetailPageState extends State<OrderDetailPage> {
  late final OrderHistoryService _service;
  late final CustomerOrderActionService _actionService;
  late final PaymentService _paymentService;

  Map<String, dynamic>? _order;

  Timer? _livePollTimer;
  bool _pollInProgress = false;
  bool _paymentActionLoading = false;
  bool _loading = true;
  bool _actionLoading = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _service = widget.orderService ?? OrderHistoryService();
    _actionService = widget.actionService ?? CustomerOrderActionService();
    _paymentService = widget.paymentService ?? PaymentService();
    _loadDetail();
  }

  @override
  void dispose() {
    _livePollTimer?.cancel();
    super.dispose();
  }

  bool get _isTerminalStatus {
    final s = _order?['order_status']?.toString();
    return s == 'completed' || s == 'cancelled';
  }

  void _syncLivePolling() {
    if (_order != null && !_isTerminalStatus) {
      _livePollTimer ??= Timer.periodic(
        const Duration(seconds: 6),
        (_) => _silentRefresh(),
      );
    } else {
      _livePollTimer?.cancel();
      _livePollTimer = null;
    }
  }

  Future<void> _silentRefresh() async {
    if (_pollInProgress || _order == null || _isTerminalStatus) return;
    _pollInProgress = true;

    try {
      if (_order?['order_status'] == 'waiting_payment') {
        await _paymentService.getStatus(widget.orderCode);
      }
      final fresh = await _service.getOrderDetail(widget.orderCode);
      if (!mounted) return;

      setState(() => _order = fresh);
      _syncLivePolling();
    } catch (_) {
      // Abaikan kegagalan jaringan sesaat saat polling.
    } finally {
      _pollInProgress = false;
    }
  }

  Future<void> _startPayment() async {
    if (_paymentActionLoading) return;

    setState(() => _paymentActionLoading = true);

    try {
      final checkout = await _paymentService.createCheckout(widget.orderCode);

      if (!mounted) return;

      if (kIsWeb) {
        // Pada Web: buka Midtrans Snap sebagai popup modal di halaman yang sama (tidak pindah tab).
        final popupResult = await openMidtransPopup(
          snapToken: checkout.snapToken,
          clientKey: checkout.clientKey,
          isProduction: checkout.isProduction,
          fallbackUrl: checkout.redirectUrl,
        );

        if (!mounted) return;

        if (popupResult == 'success' ||
            popupResult == 'pending' ||
            popupResult == 'closed' ||
            popupResult == 'external') {
          await _paymentService.getStatus(widget.orderCode);
          await _loadDetail(silent: true);
        }
      } else {
        final redirectUrl = checkout.redirectUrl.trim();
        if (redirectUrl.isEmpty) {
          throw const ApiException(
            message: 'URL pembayaran Midtrans tidak tersedia.',
          );
        }

        // Pada Android/iOS: buka pembayaran Midtrans di dalam aplikasi via WebView (F-8).
        await Navigator.push<bool>(
          context,
          MaterialPageRoute(
            builder: (_) => MidtransPaymentWebViewPage(
              redirectUrl: redirectUrl,
              orderCode: widget.orderCode,
            ),
          ),
        );

        if (!mounted) return;

        // Wajib sinkronisasi status pembayaran dari backend segera setelah WebView ditutup (F-8).
        await _paymentService.getStatus(widget.orderCode);
        await _loadDetail(silent: true);
      }
    } catch (error) {
      if (!mounted) return;

      final msg = error is ApiException ? error.message : error.toString();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(msg), backgroundColor: AppColors.coralDanger),
      );
    } finally {
      if (mounted) {
        setState(() => _paymentActionLoading = false);
      }
    }
  }

  Future<void> _simulateLocalPayment() async {
    if (_paymentActionLoading) return;
    setState(() => _paymentActionLoading = true);

    try {
      final updated = await _paymentService.simulatePaidDev(widget.orderCode);
      if (!mounted) return;

      setState(() => _order = updated);
      _syncLivePolling();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Pembayaran terverifikasi. Mencari mitra terdekat...'),
        ),
      );
      await _loadDetail(silent: true);
    } catch (error) {
      if (!mounted) return;
      final msg = error is ApiException ? error.message : error.toString();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(msg), backgroundColor: AppColors.coralDanger),
      );
    } finally {
      if (mounted) {
        setState(() => _paymentActionLoading = false);
      }
    }
  }

  Future<void> _loadDetail({bool silent = false}) async {
    if (!silent) {
      setState(() {
        _loading = true;
        _error = null;
      });
    }

    try {
      final result = await _service.getOrderDetail(widget.orderCode);
      if (!mounted) return;

      setState(() {
        _order = result;
        _loading = false;
        _error = null;
      });
      _syncLivePolling();
    } catch (error) {
      if (!mounted) return;
      if (!silent) {
        setState(() {
          _error = error is ApiException ? error.message : error.toString();
          _loading = false;
        });
      }
    }
  }

  bool get _canCancel {
    const allowedStatuses = {
      'waiting_payment',
      'searching_mitra',
      'confirmed',
      'on_the_way',
      'arrived',
    };
    return allowedStatuses.contains(_order?['order_status']?.toString());
  }

  bool get _canConfirmCompletion {
    return _order?['order_status'] == 'mitra_completed';
  }

  Future<void> _cancelOrder() async {
    final controller = TextEditingController();
    final payment = _map(_order?['payment']);
    final isPaid = payment['payment_status'] == 'paid';

    final reason = await showDialog<String>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Batalkan Pesanan'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                isPaid
                    ? 'Pembayaran yang sudah lunas akan masuk antrean refund admin.'
                    : 'Yakin ingin membatalkan pesanan ini?',
              ),
              const SizedBox(height: 14),
              TextField(
                controller: controller,
                maxLength: 255,
                maxLines: 2,
                decoration: const InputDecoration(
                  labelText: 'Alasan pembatalan (opsional)',
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Kembali'),
            ),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.coralDanger,
              ),
              onPressed: () =>
                  Navigator.pop(dialogContext, controller.text.trim()),
              child: const Text('Batalkan'),
            ),
          ],
        );
      },
    );

    controller.dispose();
    if (reason == null || !mounted) return;

    await _runOrderAction(
      action: () => _actionService.cancelOrder(
        orderCode: widget.orderCode,
        reason: reason,
      ),
      successMessage: 'Pesanan berhasil dibatalkan.',
    );
  }

  Future<void> _confirmCompletion() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Konfirmasi Pekerjaan Selesai'),
          content: const Text(
            'Pastikan Anda sudah memeriksa hasil pekerjaan serta laporan foto mitra.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Cek Lagi'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              child: const Text('Ya, Selesai'),
            ),
          ],
        );
      },
    );

    if (confirmed != true || !mounted) return;

    await _runOrderAction(
      action: () =>
          _actionService.confirmCompletion(orderCode: widget.orderCode),
      successMessage: 'Terima kasih! Pesanan resmi selesai.',
    );
  }

  Future<void> _runOrderAction({
    required Future<Map<String, dynamic>> Function() action,
    required String successMessage,
  }) async {
    if (_actionLoading) return;
    setState(() => _actionLoading = true);

    try {
      final updatedOrder = await action();
      if (!mounted) return;

      setState(() => _order = updatedOrder);
      _syncLivePolling();
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(successMessage)));
      await _loadDetail(silent: true);
    } catch (error) {
      if (!mounted) return;
      final msg = error is ApiException ? error.message : error.toString();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(msg), backgroundColor: AppColors.coralDanger),
      );
    } finally {
      if (mounted) {
        setState(() => _actionLoading = false);
      }
    }
  }

  Future<void> _callMitra(String phone) async {
    final dialNumber = phone.trim().replaceAll(RegExp(r'[^0-9+]'), '');
    if (dialNumber.isEmpty) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(
            content: Text('Nomor telepon mitra belum tersedia.'),
          ),
        );
      return;
    }

    final uri = Uri(scheme: 'tel', path: dialNumber);
    try {
      final launched = widget.onLaunchUrl != null
          ? await widget.onLaunchUrl!(uri)
          : await launchUrl(uri, mode: LaunchMode.externalApplication);
      if (!mounted) return;
      if (!launched) {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            const SnackBar(
              content: Text(
                'Perangkat ini tidak mendukung panggilan telepon langsung.',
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
              'Perangkat ini tidak mendukung panggilan telepon langsung.',
            ),
          ),
        );
    }
  }

  void _openReportPhotoZoom(String photoUrl, String? note) {
    showDialog<void>(
      context: context,
      builder: (ctx) => Dialog(
        insetPadding: const EdgeInsets.all(16),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Foto Hasil Pekerjaan Mitra',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  IconButton(
                    onPressed: () => Navigator.pop(ctx),
                    icon: const Icon(Icons.close_rounded),
                  ),
                ],
              ),
              ClipRRect(
                borderRadius: BorderRadius.circular(14),
                child: InteractiveViewer(
                  child: Image.network(
                    photoUrl,
                    headers: ApiClient.imageHeadersFor(photoUrl),
                    fit: BoxFit.contain,
                    errorBuilder: (_, _, _) => const SizedBox(
                      height: 200,
                      child: Center(child: Text('Gagal memuat foto.')),
                    ),
                  ),
                ),
              ),
              if (note != null && note.isNotEmpty) ...[
                const SizedBox(height: 10),
                Text(note, style: Theme.of(context).textTheme.bodyMedium),
              ],
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.canvasCream,
      appBar: AppBar(
        centerTitle: true,
        title: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'Status Pesanan',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: AppColors.mutedStone,
                fontWeight: FontWeight.w600,
              ),
            ),
            Text(
              '#${widget.orderCode}',
              style: AppTheme.mono(
                fontSize: 13,
                fontWeight: FontWeight.w800,
                color: AppColors.forestDeep,
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            onPressed: _loading ? null : () => _loadDetail(),
            icon: const Icon(Icons.refresh_rounded),
            tooltip: 'Muat ulang',
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
          ? _buildError()
          : _buildDetail(),
    );
  }

  Widget _buildError() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.error_outline, size: 44),
            const SizedBox(height: 12),
            Text(_error!, textAlign: TextAlign.center),
            const SizedBox(height: 14),
            FilledButton(
              onPressed: _loadDetail,
              child: const Text('Coba Lagi'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDetail() {
    final order = _order!;
    final status = order['order_status']?.toString() ?? '-';
    final service = _map(order['service']);
    final property = _map(order['property_size']);
    final pricing = _map(order['pricing']);
    final mitra = _map(order['mitra']);
    final payment = _map(order['payment']);
    final report = _map(order['completion_report']);
    final addons = order['addons'] is List ? order['addons'] as List : [];
    final scheduledAt = DateTime.tryParse(
      order['scheduled_at']?.toString() ?? '',
    );

    return RefreshIndicator(
      onRefresh: _loadDetail,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(18, 10, 18, 28),
        children: [
          // 1. Kartu Hero Status Pesanan (Desain AI Studio: Cari Mitra / 3-Step Horizontal Tracker)
          _buildHeroStatusCard(
            order: order,
            status: status,
            serviceName: _text(service['service_name']),
            sizeName: _text(property['size_name']),
            payment: payment,
            scheduledAt: scheduledAt,
          ),
          const SizedBox(height: 14),

          // 2. Pembayaran (hanya saat waiting_payment)
          if (status == 'waiting_payment') _buildPaymentAction(payment),

          // 3. Rating Bintang Mitra (muncul otomatis saat pesanan selesai)
          if (status == 'completed' && mitra.isNotEmpty)
            MitraRatingSection(
              orderCode: widget.orderCode,
              order: order,
              actionService: _actionService,
              guestPhone: _customerPhone(order),
              onOrderUpdated: (updated) {
                setState(() => _order = updated);
                _syncLivePolling();
              },
            ),

          // 4. Laporan Foto Hasil Kerja Mitra (Revisi Dosen #3 / CR-18)
          if (report.isNotEmpty) _buildCompletionReportCard(report),

          // 5. Kartu Mitra Bertugas (Foto Profil + Rating Nyata + Telepon & Chat tanpa nomor mentah)
          if (mitra.isNotEmpty) _buildMitraCard(mitra),

          // 5. Ringkasan Biaya & Lokasi
          _buildSummaryCard(
            order: order,
            pricing: pricing,
            addons: addons,
            scheduledAt: scheduledAt,
          ),

          // 6. Linimasa & Batalkan
          OutlinedButton.icon(
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => OrderTrackingPage(
                    orderCode: widget.orderCode,
                    orderService: widget.orderService,
                    actionService: widget.actionService,
                  ),
                ),
              );
            },
            icon: const Icon(Icons.timeline_rounded, size: 18),
            label: const Text('Lihat Linimasa Riwayat Status'),
          ),
          if (_canCancel) ...[
            const SizedBox(height: 10),
            TextButton.icon(
              onPressed: _actionLoading ? null : _cancelOrder,
              icon: const Icon(
                Icons.cancel_outlined,
                color: AppColors.coralDanger,
                size: 18,
              ),
              label: const Text(
                'Batalkan Pesanan',
                style: TextStyle(color: AppColors.coralDanger),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildHeroStatusCard({
    required Map<String, dynamic> order,
    required String status,
    required String serviceName,
    required String sizeName,
    required Map<String, dynamic> payment,
    required DateTime? scheduledAt,
  }) {
    final paymentStatus = payment['payment_status']?.toString() ?? 'pending';
    final isPaid = paymentStatus == 'paid';
    final isCancelled = status == 'cancelled';
    final payBadgeText = isPaid
        ? 'PAID'
        : paymentStatus == 'refund_pending'
        ? 'REFUND'
        : isCancelled
        ? 'BATAL'
        : 'PENDING';
    final payBg = isPaid
        ? AppColors.mintTint
        : isCancelled
        ? const Color(0xFFFEE2E2)
        : const Color(0xFFFEF3C7);
    final payFg = isPaid
        ? AppColors.forestDeep
        : isCancelled
        ? AppColors.coralDanger
        : AppColors.amberWarning;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Header: LAYANAN UTAMA | STATUS BAYAR
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'LAYANAN UTAMA',
                        style: AppTheme.mono(
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          color: AppColors.mutedStone,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        serviceName,
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                      const SizedBox(height: 3),
                      Text(
                        '#${_text(order['order_code'])} · $sizeName',
                        style: AppTheme.mono(
                          fontSize: 11,
                          fontWeight: FontWeight.w500,
                          color: AppColors.mutedStone,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 10),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      'STATUS BAYAR',
                      style: AppTheme.mono(
                        fontSize: 10,
                        fontWeight: FontWeight.w600,
                        color: AppColors.mutedStone,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: payBg,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        payBadgeText,
                        style: AppTheme.mono(
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                          color: payFg,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
            const Divider(height: 26),

            // Isi Status Visual
            if (status == 'searching_mitra')
              _buildSearchingMitraHero(order)
            else if (status == 'waiting_payment')
              _buildWaitingPaymentHero()
            else if (status == 'cancelled')
              _buildCancelledHero(order)
            else
              _buildHorizontal3StepTracker(
                status: status,
                serviceName: serviceName,
                scheduledAt: scheduledAt,
                address: _text(order['service_address']),
                durationMinutes: order['duration_minutes'] is num
                    ? (order['duration_minutes'] as num).toInt()
                    : 120,
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildSearchingMitraHero(Map<String, dynamic> order) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Column(
        children: [
          Container(
            width: 78,
            height: 78,
            decoration: BoxDecoration(
              color: AppColors.mintTint.withValues(alpha: 0.75),
              shape: BoxShape.circle,
            ),
            alignment: Alignment.center,
            child: Container(
              width: 56,
              height: 56,
              decoration: const BoxDecoration(
                color: AppColors.forestDeep,
                shape: BoxShape.circle,
              ),
              alignment: Alignment.center,
              child: const Icon(
                Icons.search_rounded,
                color: Colors.white,
                size: 28,
              ),
            ),
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
            decoration: BoxDecoration(
              color: AppColors.mintTint,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              'SEDANG MENCARI MITRA',
              style: AppTheme.mono(
                fontSize: 10,
                fontWeight: FontWeight.w800,
                color: AppColors.forestDeep,
              ),
            ),
          ),
          const SizedBox(height: 10),
          Text(
            'Mencari Mitra Terbaik di Sekitar Anda...',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w800,
              color: AppColors.charcoalSlate,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Pembayaran lunas! Sistem sedang mencocokkan pesanan dengan mitra aktif yang tersedia (Maks. 3 percobaan).',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: AppColors.mutedStone,
              height: 1.45,
            ),
          ),
          const SizedBox(height: 14),
          const SizedBox(
            width: 140,
            child: LinearProgressIndicator(
              minHeight: 4,
              borderRadius: BorderRadius.all(Radius.circular(4)),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildWaitingPaymentHero() {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFFFFBEB),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFFDE68A)),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.payments_outlined,
            color: AppColors.amberWarning,
            size: 22,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              'Menunggu pembayaran. Selesaikan pembayaran di bawah agar sistem langsung mencarikan mitra.',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: const Color(0xFF78350F),
                height: 1.4,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCancelledHero(Map<String, dynamic> order) {
    final reason = order['cancel_reason']?.toString();
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFFEF2F2),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFFECACA)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(
            Icons.cancel_outlined,
            color: AppColors.coralDanger,
            size: 22,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Pesanan Dibatalkan',
                  style: Theme.of(context).textTheme.labelLarge?.copyWith(
                    color: AppColors.coralDanger,
                  ),
                ),
                if (reason != null && reason.trim().isNotEmpty) ...[
                  const SizedBox(height: 3),
                  Text(reason, style: Theme.of(context).textTheme.bodySmall),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// Horizontal 3-Step Order Tracker persis Mockup AI Studio (1. Mitra OTW -> 2. Mitra Tiba -> 3. Selesai)
  Widget _buildHorizontal3StepTracker({
    required String status,
    required String serviceName,
    required DateTime? scheduledAt,
    required String address,
    required int durationMinutes,
  }) {
    final step = switch (status) {
      'confirmed' || 'on_the_way' => 1,
      'arrived' || 'in_progress' => 2,
      'mitra_completed' || 'completed' => 3,
      _ => 1,
    };

    final scheduleText = scheduledAt != null
        ? '${AppFormatters.dateTime(scheduledAt)} WIB'
        : '-';

    return Column(
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _stepNode(
              active: step >= 1,
              current: step == 1,
              icon: Icons.near_me_outlined,
              title: '1. Mitra OTW',
              subtitle: 'Menuju Lokasi',
            ),
            _stepConnector(step >= 2),
            _stepNode(
              active: step >= 2,
              current: step == 2,
              icon: Icons.location_on_outlined,
              title: '2. Mitra Tiba',
              subtitle: 'Pengerjaan',
            ),
            _stepConnector(step >= 3),
            _stepNode(
              active: step >= 3,
              current: step == 3,
              icon: Icons.check_circle_outline_rounded,
              title: '3. Selesai',
              subtitle: 'Tugas Tuntas',
            ),
          ],
        ),
        const SizedBox(height: 18),
        // Contextual Warm Cream Box
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: AppColors.canvasCream,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColors.borderHairline),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: Icon(
                      status == 'completed'
                          ? Icons.done_all_rounded
                          : status == 'mitra_completed'
                          ? Icons.error_outline_rounded
                          : step == 2
                          ? Icons.location_on_outlined
                          : Icons.near_me_outlined,
                      size: 19,
                      color: AppColors.emeraldActive,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (status == 'confirmed') ...[
                          Text(
                            'Mitra telah menerima pesanan Anda!',
                            style: Theme.of(context).textTheme.labelLarge,
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Jadwal: $scheduleText · Tujuan: $address',
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ] else if (status == 'on_the_way') ...[
                          Text(
                            'Mitra sedang menuju lokasi Anda (OTW).',
                            style: Theme.of(context).textTheme.labelLarge,
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Jadwal: $scheduleText · Tujuan: $address',
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ] else if (status == 'arrived' ||
                            status == 'in_progress') ...[
                          RichText(
                            text: TextSpan(
                              style: Theme.of(context).textTheme.bodySmall
                                  ?.copyWith(
                                    color: AppColors.charcoalSlate,
                                    height: 1.45,
                                  ),
                              children: [
                                const TextSpan(
                                  text: 'Mitra telah tiba di lokasi: ',
                                  style: TextStyle(fontWeight: FontWeight.w700),
                                ),
                                TextSpan(
                                  text:
                                      'Pengerjaan layanan $serviceName sedang berlangsung. Estimasi durasi: ± $durationMinutes menit.',
                                ),
                              ],
                            ),
                          ),
                        ] else if (status == 'mitra_completed') ...[
                          RichText(
                            text: TextSpan(
                              style: Theme.of(context).textTheme.bodySmall
                                  ?.copyWith(
                                    color: AppColors.charcoalSlate,
                                    height: 1.45,
                                  ),
                              children: const [
                                TextSpan(
                                  text: 'Mitra telah menyelesaikan tugas! ',
                                  style: TextStyle(fontWeight: FontWeight.w700),
                                ),
                                TextSpan(
                                  text:
                                      'Silakan periksa foto laporan hasil kerja di bawah, lalu konfirmasi penyelesaian.',
                                ),
                              ],
                            ),
                          ),
                        ] else if (status == 'completed') ...[
                          RichText(
                            text: TextSpan(
                              style: Theme.of(context).textTheme.bodySmall
                                  ?.copyWith(
                                    color: AppColors.charcoalSlate,
                                    height: 1.45,
                                  ),
                              children: const [
                                TextSpan(
                                  text: 'Pesanan Selesai! ',
                                  style: TextStyle(
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.forestDeep,
                                  ),
                                ),
                                TextSpan(
                                  text:
                                      'Pekerjaan telah diperiksa dan disetujui. Terima kasih telah mempercayai layanan KlikBeres!',
                                ),
                              ],
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
              if (_canConfirmCompletion) ...[
                const SizedBox(height: 14),
                FilledButton.icon(
                  onPressed: _actionLoading ? null : _confirmCompletion,
                  icon: const Icon(Icons.check_circle_outline_rounded, size: 18),
                  label: Text(
                    _actionLoading
                        ? 'Memproses...'
                        : 'Konfirmasi Pekerjaan Selesai',
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }

  Widget _stepNode({
    required bool active,
    required bool current,
    required IconData icon,
    required String title,
    required String subtitle,
  }) {
    return Expanded(
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              color: current
                  ? AppColors.mintTint
                  : active
                  ? AppColors.mintTint.withValues(alpha: 0.45)
                  : Colors.transparent,
              shape: BoxShape.circle,
            ),
            child: Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: active ? AppColors.forestDeep : Colors.white,
                shape: BoxShape.circle,
                border: Border.all(
                  color: active
                      ? AppColors.forestDeep
                      : AppColors.borderHairline,
                  width: 1.5,
                ),
              ),
              alignment: Alignment.center,
              child: Icon(
                icon,
                size: 18,
                color: active ? Colors.white : AppColors.mutedStone,
              ),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            title,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              fontWeight: active ? FontWeight.w700 : FontWeight.w500,
              color: active ? AppColors.charcoalSlate : AppColors.mutedStone,
              fontSize: 11,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            subtitle,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              fontSize: 10,
              color: AppColors.mutedStone,
            ),
          ),
        ],
      ),
    );
  }

  Widget _stepConnector(bool passed) {
    return Padding(
      padding: const EdgeInsets.only(top: 22),
      child: Container(
        width: 26,
        height: 3,
        decoration: BoxDecoration(
          color: passed ? AppColors.emeraldActive : AppColors.borderHairline,
          borderRadius: BorderRadius.circular(3),
        ),
      ),
    );
  }

  Widget _buildPaymentAction(Map<String, dynamic> payment) {
    final paymentStatus = payment['payment_status']?.toString();
    if (paymentStatus == 'paid' ||
        paymentStatus == 'refund_pending' ||
        paymentStatus == 'refunded') {
      return const SizedBox.shrink();
    }

    final buttonLabel = switch (paymentStatus) {
      'pending' => 'Lanjutkan Pembayaran Midtrans',
      'failed' || 'expired' => 'Coba Bayar Ulang',
      _ => 'Bayar Sekarang (Midtrans)',
    };

    return Card(
      margin: const EdgeInsets.only(bottom: 14),
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: const BorderSide(color: AppColors.amberWarning, width: 1.2),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                const Icon(
                  Icons.payments_outlined,
                  color: AppColors.amberWarning,
                  size: 20,
                ),
                const SizedBox(width: 8),
                Text(
                  'Selesaikan Pembayaran',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              'Pencarian mitra otomatis dimulai segera setelah pembayaran terverifikasi.',
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: 14),
            FilledButton.icon(
              onPressed: _paymentActionLoading ? null : _startPayment,
              icon: _paymentActionLoading
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Icon(Icons.lock_outline_rounded, size: 18),
              label: Text(
                _paymentActionLoading ? 'Menyiapkan...' : buttonLabel,
              ),
            ),
            if (_paymentService.isLocalDevBackend) ...[
              const SizedBox(height: 8),
              OutlinedButton.icon(
                onPressed: _paymentActionLoading ? null : _simulateLocalPayment,
                icon: const Icon(Icons.bolt_rounded, size: 18),
                label: const Text('Simulasi Lunas (Mode Demo Lokal)'),
              ),
            ],
          ],
        ),
      ),
    );
  }

  /// Kartu MITRA BERTUGAS (Foto Profil + Rating Nyata + Telepon & Chat tanpa memajang nomor mentah).
  Widget _buildMitraCard(Map<String, dynamic> mitra) {
    final mitraName = _text(mitra['full_name']);
    final rawPhone = mitra['phone']?.toString() ?? '';
    final photoUrl = mitra['photo_url']?.toString();

    return Card(
      margin: const EdgeInsets.only(bottom: 14),
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    'MITRA BERTUGAS',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTheme.mono(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: AppColors.mutedStone,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.mintTint,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Text(
                    'Terverifikasi',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: AppColors.forestDeep,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                MitraAvatar(name: mitraName, photoUrl: photoUrl, size: 50),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        mitraName,
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const SizedBox(height: 3),
                      Text(
                        'Mitra KlikBeres',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: AppColors.mutedStone,
                        ),
                      ),
                      const SizedBox(height: 6),
                      MitraRatingBadge(
                        averageRating: mitra['average_rating'],
                        totalReviews: mitra['total_reviews'],
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const Divider(height: 24),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.charcoalSlate,
                      backgroundColor: Colors.white,
                      side: const BorderSide(color: AppColors.borderHairline),
                      minimumSize: const Size.fromHeight(44),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    onPressed: () => _callMitra(rawPhone),
                    icon: const Icon(Icons.call_outlined, size: 17),
                    label: const Text('Telepon', maxLines: 1, softWrap: false),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: FilledButton.tonalIcon(
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.mintTint,
                      foregroundColor: AppColors.forestDeep,
                      minimumSize: const Size.fromHeight(44),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => OrderChatPage(
                            orderCode: widget.orderCode,
                            mitraName: mitraName,
                          ),
                        ),
                      );
                    },
                    icon: const Icon(
                      Icons.chat_bubble_outline_rounded,
                      size: 17,
                    ),
                    label: const Text('Chat', maxLines: 1, softWrap: false),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSummaryCard({
    required Map<String, dynamic> order,
    required Map<String, dynamic> pricing,
    required List<dynamic> addons,
    required DateTime? scheduledAt,
  }) {
    return Card(
      margin: const EdgeInsets.only(bottom: 14),
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Rincian Pesanan & Lokasi',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 12),
            if (scheduledAt != null) ...[
              Row(
                children: [
                  const Icon(
                    Icons.schedule_rounded,
                    size: 16,
                    color: AppColors.emeraldActive,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    '${AppFormatters.dateTime(scheduledAt)} WIB',
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                ],
              ),
              const SizedBox(height: 8),
            ],
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Padding(
                  padding: EdgeInsets.only(top: 2),
                  child: Icon(
                    Icons.location_on_outlined,
                    size: 16,
                    color: AppColors.emeraldActive,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _text(order['service_address']),
                        style: Theme.of(context).textTheme.bodyMedium,
                      ),
                      if ((order['address_notes']?.toString() ?? '')
                          .isNotEmpty) ...[
                        const SizedBox(height: 3),
                        Text(
                          'Patokan: ${order['address_notes']}',
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ],
                      if ((order['customer_note']?.toString() ?? '')
                          .isNotEmpty) ...[
                        const SizedBox(height: 3),
                        Text(
                          'Catatan: "${order['customer_note']}"',
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
            const Divider(height: 24),
            ...() {
              final rawServices = order['services'];
              final serviceList = rawServices is List
                  ? rawServices
                        .whereType<Map>()
                        .map((e) => Map<String, dynamic>.from(e))
                        .toList()
                  : const <Map<String, dynamic>>[];

              if (serviceList.length > 1) {
                return serviceList
                    .map(
                      (svc) => _priceRow(
                        _text(svc['service_name']),
                        svc['price'],
                      ),
                    )
                    .toList();
              }

              return [_priceRow('Tarif Dasar', pricing['service_price'])];
            }(),
            ...addons.map((item) {
              final addon = _map(item);
              return _priceRow(
                '${_text(addon['name'])} x${addon['quantity'] ?? 1}',
                addon['subtotal'],
              );
            }),
            const Divider(height: 18),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    'Total Pembayaran',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.labelLarge,
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  _rupiah(pricing['total_price']),
                  style: AppTheme.mono(
                    fontSize: 16,
                    color: AppColors.forestDeep,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCompletionReportCard(Map<String, dynamic> report) {
    final photoUrl = report['photo_url']?.toString() ?? '';
    final note = report['note']?.toString();
    if (photoUrl.isEmpty) return const SizedBox.shrink();

    return Card(
      margin: const EdgeInsets.only(bottom: 14),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: const BorderSide(color: AppColors.emeraldActive, width: 1.3),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(
                  Icons.photo_camera_back_outlined,
                  color: AppColors.emeraldActive,
                  size: 20,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Laporan Foto Hasil Kerja Mitra',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            InkWell(
              onTap: () => _openReportPhotoZoom(photoUrl, note),
              borderRadius: BorderRadius.circular(14),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(14),
                child: Image.network(
                  photoUrl,
                  headers: ApiClient.imageHeadersFor(photoUrl),
                  height: 190,
                  width: double.infinity,
                  fit: BoxFit.cover,
                  loadingBuilder: (ctx, child, progress) {
                    if (progress == null) return child;
                    return Container(
                      height: 190,
                      color: AppColors.surfaceSand,
                      alignment: Alignment.center,
                      child: const CircularProgressIndicator(),
                    );
                  },
                  errorBuilder: (_, _, _) => Container(
                    height: 140,
                    color: AppColors.surfaceSand,
                    alignment: Alignment.center,
                    child: const Text('Ketuk untuk memuat ulang foto laporan'),
                  ),
                ),
              ),
            ),
            if (note != null && note.isNotEmpty) ...[
              const SizedBox(height: 10),
              Text(
                'Catatan mitra: "$note"',
                style: Theme.of(context).textTheme.bodyMedium,
              ),
            ],
            const SizedBox(height: 4),
            Text(
              'Ketuk foto untuk memperbesar.',
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ),
      ),
    );
  }

  Widget _priceRow(String label, dynamic amount) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: Text(label, style: Theme.of(context).textTheme.bodyMedium),
          ),
          Text(
            _rupiah(amount),
            style: AppTheme.mono(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: AppColors.charcoalSlate,
            ),
          ),
        ],
      ),
    );
  }

  Map<String, dynamic> _map(dynamic value) {
    if (value is Map) return Map<String, dynamic>.from(value);
    return {};
  }

  String? _customerPhone(Map<String, dynamic> order) {
    final direct = order['customer_phone']?.toString().trim();
    if (direct != null && direct.isNotEmpty) return direct;
    final nested = _map(order['customer'])['phone']?.toString().trim();
    return (nested != null && nested.isNotEmpty) ? nested : null;
  }

  String _text(dynamic value) {
    final text = value?.toString().trim() ?? '';
    return text.isEmpty ? '-' : text;
  }

  String _rupiah(dynamic value) {
    final number = value is num ? value.toInt() : int.tryParse('$value') ?? 0;
    return AppFormatters.currency(number);
  }
}
