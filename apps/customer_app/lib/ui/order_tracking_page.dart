import 'dart:async';

import 'package:core/core.dart';
import 'package:flutter/material.dart';

import '../service/customer_order_action_service.dart';
import '../service/order_history_service.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import 'order_tracking_sections.dart';
import 'widgets/mitra_rating_widgets.dart';

class OrderTrackingPage extends StatefulWidget {
  final String orderCode;
  final OrderHistoryService? orderService;
  final CustomerOrderActionService? actionService;

  const OrderTrackingPage({
    super.key,
    required this.orderCode,
    this.orderService,
    this.actionService,
  });

  @override
  State<OrderTrackingPage> createState() => _OrderTrackingPageState();
}

class _OrderTrackingPageState extends State<OrderTrackingPage> {
  late final OrderHistoryService _service;
  late final CustomerOrderActionService _actionService;
  Map<String, dynamic>? _order;
  List<Map<String, dynamic>> _history = [];
  Timer? _timer;
  bool _loading = true;
  bool _refreshing = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _service = widget.orderService ?? OrderHistoryService();
    _actionService = widget.actionService ?? CustomerOrderActionService();
    _refreshTracking(showLoading: true);
    _timer = Timer.periodic(
      const Duration(seconds: 10),
      (_) => _refreshTracking(),
    );
  }

  Future<void> _refreshTracking({bool showLoading = false}) async {
    if (_refreshing) return;
    _refreshing = true;

    if (showLoading && mounted) {
      setState(() {
        _loading = true;
        _error = null;
      });
    }

    try {
      final results = await Future.wait([
        _service.getOrderDetail(widget.orderCode),
        _service.getStatusHistory(widget.orderCode),
      ]);

      if (!mounted) return;

      final order = results[0] as Map<String, dynamic>;
      final history = results[1] as List<Map<String, dynamic>>;

      setState(() {
        _order = order;
        _history = history;
        _loading = false;
        _error = null;
      });

      final status = order['order_status']?.toString();
      if (status == 'completed' || status == 'cancelled') {
        _timer?.cancel();
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e is ApiException ? e.message : e.toString();
        _loading = false;
      });
    } finally {
      _refreshing = false;
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final order = _order;
    final status = order?['order_status']?.toString() ?? '-';
    final mitra = order?['mitra'] is Map
        ? Map<String, dynamic>.from(order!['mitra'] as Map)
        : <String, dynamic>{};

    return Scaffold(
      backgroundColor: AppColors.canvasCream,
      appBar: AppBar(
        title: const Text('Lacak Pesanan'),
        backgroundColor: AppColors.canvasCream,
        foregroundColor: AppColors.forestDeep,
        actions: [
          IconButton(
            onPressed: _refreshing ? null : () => _refreshTracking(),
            icon: const Icon(Icons.refresh),
            tooltip: 'Perbarui status',
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : order == null
          ? _buildError()
          : RefreshIndicator(
              onRefresh: () => _refreshTracking(),
              child: ListView(
                padding: const EdgeInsets.all(20),
                children: [
                  TrackingCurrentStatus(
                    orderCode: widget.orderCode,
                    status: status,
                  ),
                  const SizedBox(height: 16),
                  TrackingProgress(status: status),
                  if (mitra.isNotEmpty) ...[
                    const SizedBox(height: 16),
                    _buildTrackingMitraCard(mitra),
                  ],
                  if (status == 'completed' && mitra.isNotEmpty) ...[
                    const SizedBox(height: 16),
                    MitraRatingSection(
                      orderCode: widget.orderCode,
                      order: order,
                      actionService: _actionService,
                      guestPhone: order['customer_phone']?.toString(),
                      margin: EdgeInsets.zero,
                      onOrderUpdated: (updated) {
                        setState(() => _order = updated);
                      },
                    ),
                  ],
                  const SizedBox(height: 16),
                  TrackingHistory(items: _history),
                  if (_error != null) ...[
                    const SizedBox(height: 12),
                    const Text(
                      'Pembaruan gagal. Data mungkin belum terbaru.',
                      style: TextStyle(color: AppColors.coralDanger),
                    ),
                  ],
                  const SizedBox(height: 12),
                  const Center(
                    child: Text(
                      'Status diperbarui otomatis setiap 10 detik.',
                      style: TextStyle(
                        color: AppColors.mutedStone,
                        fontSize: 12,
                      ),
                    ),
                  ),
                ],
              ),
            ),
    );
  }

  Widget _buildTrackingMitraCard(Map<String, dynamic> mitra) {
    final rawName = mitra['full_name']?.toString().trim() ?? '';
    final mitraName = rawName.isEmpty ? 'Mitra HomeCare' : rawName;
    final phone = mitra['phone']?.toString().trim() ?? '';
    final photoUrl = mitra['photo_url']?.toString();

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            MitraAvatar(name: mitraName, photoUrl: photoUrl, size: 48),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'MITRA BERTUGAS',
                    style: AppTheme.mono(
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                      color: AppColors.mutedStone,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    mitraName,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  if (phone.isNotEmpty) ...[
                    const SizedBox(height: 2),
                    Text(
                      phone,
                      style: AppTheme.mono(
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                        color: AppColors.mutedStone,
                      ),
                    ),
                  ],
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
      ),
    );
  }

  Widget _buildError() => Center(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.wifi_off_outlined, size: 48),
          const SizedBox(height: 12),
          Text(_error ?? 'Gagal memuat pesanan.', textAlign: TextAlign.center),
          const SizedBox(height: 16),
          FilledButton(
            onPressed: () => _refreshTracking(showLoading: true),
            child: const Text('Coba Lagi'),
          ),
        ],
      ),
    ),
  );
}
