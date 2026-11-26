import 'dart:async';

import 'package:core/core.dart';
import 'package:flutter/material.dart';

import '../service/customer_order_action_service.dart';
import '../service/order_history_service.dart';
import '../service/payment_redirect.dart';
import '../service/payment_service.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import 'order_chat_page.dart';
import 'order_tracking_page.dart';
import 'order_tracking_sections.dart';

class OrderDetailPage extends StatefulWidget {
  final String orderCode;

  const OrderDetailPage({super.key, required this.orderCode});

  @override
  State<OrderDetailPage> createState() => _OrderDetailPageState();
}

class _OrderDetailPageState extends State<OrderDetailPage> {
  final OrderHistoryService _service = OrderHistoryService();
  final CustomerOrderActionService _actionService =
      CustomerOrderActionService();
  final PaymentService _paymentService = PaymentService();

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

  // Polling 6 detik selama pesanan masih berjalan (F-8 & F-9).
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
      // Saat waiting_payment, panggil endpoint payment dulu agar fallback Status API Midtrans ikut jalan.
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

      // Buka Midtrans Snap sebagai popup modal di halaman yang sama (tidak pindah tab).
      final popupResult = await openMidtransPopup(
        snapToken: checkout.snapToken,
        clientKey: checkout.clientKey,
        isProduction: checkout.isProduction,
        fallbackUrl: checkout.redirectUrl,
      );

      if (!mounted) return;

      // Segera sinkronkan status pembayaran dengan backend (fallback Status API Midtrans).
      if (popupResult == 'success' ||
          popupResult == 'pending' ||
          popupResult == 'closed' ||
          popupResult == 'external') {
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
            'Pastikan Anda sudah memeriksa foto bukti hasil kerja mitra.',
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
        title: const Text('Detail Pesanan'),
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
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
        children: [
          // Header kode pesanan + tahap progres visual
          TrackingProgress(status: status),
          const SizedBox(height: 14),

          // Aksi utama sesuai tahap pesanan (zona mudah dijangkau)
          _buildPaymentAction(status, payment),
          if (report.isNotEmpty) _buildCompletionReportCard(report),
          if (_canConfirmCompletion) _buildConfirmCompletionCard(),

          // Kartu Mitra + Tombol Chat di Aplikasi (Revisi Dosen #2: Tanpa WA!)
          if (mitra.isNotEmpty) _buildMitraCard(mitra, status),

          // Ringkasan Layanan & Biaya (tabular figures)
          Card(
            margin: const EdgeInsets.only(bottom: 14),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        '#${_text(order['order_code'])}',
                        style: AppTheme.mono(
                          fontSize: 12,
                          color: AppColors.mutedStone,
                        ),
                      ),
                      Text(
                        statusLabel(status),
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: status == 'cancelled'
                              ? AppColors.coralDanger
                              : status == 'waiting_payment'
                              ? AppColors.amberWarning
                              : AppColors.emeraldActive,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    _text(service['service_name']),
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    scheduledAt != null
                        ? '${_text(property['size_name'])} · ${AppFormatters.dateTime(scheduledAt)} WIB'
                        : _text(property['size_name']),
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  const Divider(height: 24),
                  _priceRow('Tarif Dasar', pricing['service_price']),
                  ...addons.map((item) {
                    final addon = _map(item);
                    return _priceRow(
                      '${_text(addon['name'])} x${addon['quantity'] ?? 1}',
                      addon['subtotal'],
                    );
                  }),
                  const Divider(height: 20),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Total Pembayaran',
                        style: Theme.of(context).textTheme.labelLarge,
                      ),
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
          ),

          // Lokasi & Catatan
          Card(
            margin: const EdgeInsets.only(bottom: 14),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Lokasi Pengerjaan',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    _text(order['service_address']),
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                  if ((order['address_notes']?.toString() ?? '').isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text(
                      'Patokan: ${order['address_notes']}',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                  if ((order['customer_note']?.toString() ?? '').isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text(
                      'Catatan: "${order['customer_note']}"',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ],
              ),
            ),
          ),

          // Lacak Riwayat & Batalkan
          OutlinedButton.icon(
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) =>
                      OrderTrackingPage(orderCode: widget.orderCode),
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

  Widget _buildPaymentAction(String status, Map<String, dynamic> payment) {
    if (status != 'waiting_payment') {
      if (status == 'searching_mitra') {
        return Container(
          margin: const EdgeInsets.only(bottom: 14),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppColors.mintTint.withValues(alpha: 0.65),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.sageFresh),
          ),
          child: Row(
            children: [
              const SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(
                  strokeWidth: 2.2,
                  color: AppColors.forestDeep,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Text(
                  'Pembayaran lunas! Sistem sedang mencarikan mitra terdekat untuk pesananmu.',
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: AppColors.forestDeep,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        );
      }
      return const SizedBox.shrink();
    }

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

  Widget _buildMitraCard(Map<String, dynamic> mitra, String status) {
    final mitraName = _text(mitra['full_name']);
    return Card(
      margin: const EdgeInsets.only(bottom: 14),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Row(
              children: [
                CircleAvatar(
                  radius: 22,
                  backgroundColor: AppColors.forestDeep,
                  child: Text(
                    mitraName.isNotEmpty ? mitraName[0].toUpperCase() : 'M',
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Flexible(
                            child: Text(
                              mitraName,
                              style: Theme.of(context).textTheme.titleMedium,
                            ),
                          ),
                          const SizedBox(width: 6),
                          const Icon(
                            Icons.verified_rounded,
                            size: 16,
                            color: AppColors.sageFresh,
                          ),
                        ],
                      ),
                      Text(
                        'Mitra Terverifikasi · ${_text(mitra['phone'])}',
                        style: AppTheme.mono(
                          fontSize: 11,
                          fontWeight: FontWeight.w500,
                          color: AppColors.mutedStone,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: FilledButton.tonalIcon(
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.mintTint,
                  foregroundColor: AppColors.forestDeep,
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
                icon: const Icon(Icons.chat_bubble_outline_rounded, size: 18),
                label: Text(
                  status == 'completed' || status == 'cancelled'
                      ? 'Lihat Riwayat Chat Aplikasi'
                      : 'Chat Mitra di Aplikasi',
                ),
              ),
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
                    child: const Text(' Ketuk untuk memuat ulang foto laporan'),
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

  Widget _buildConfirmCompletionCard() {
    return Card(
      margin: const EdgeInsets.only(bottom: 14),
      color: AppColors.mintTint.withValues(alpha: 0.45),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Pekerjaan Selesai Dikerjakan',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 4),
            Text(
              'Periksa laporan foto di atas, lalu konfirmasi penyelesaian pesanan.',
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: 12),
            FilledButton.icon(
              onPressed: _actionLoading ? null : _confirmCompletion,
              icon: const Icon(Icons.check_circle_outline_rounded),
              label: Text(
                _actionLoading ? 'Memproses...' : 'Konfirmasi Pekerjaan Selesai',
              ),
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

  String _text(dynamic value) {
    if (value == null || value.toString().isEmpty) return '-';
    return value.toString();
  }

  String _rupiah(dynamic value) {
    final amount = value is num
        ? value.toInt()
        : int.tryParse(value?.toString() ?? '') ?? 0;
    return AppFormatters.currency(amount);
  }
}
