import 'package:core/core.dart';
import 'package:flutter/material.dart';

import '../service/mitra_order_service.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import 'order_detail_page.dart';

class OrdersPage extends StatefulWidget {
  final int refreshTick;
  final bool initialShowHistory;

  const OrdersPage({
    super.key,
    this.refreshTick = 0,
    this.initialShowHistory = false,
  });

  @override
  State<OrdersPage> createState() => _OrdersPageState();
}

class _OrdersPageState extends State<OrdersPage> {
  final _service = MitraOrderService();
  List<MitraOrder> _orders = [];
  late bool _showHistory;
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _showHistory = widget.initialShowHistory;
    _loadOrders();
  }

  @override
  void didUpdateWidget(covariant OrdersPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.refreshTick != widget.refreshTick) {
      _loadOrders();
    }
  }

  Future<void> _loadOrders() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final result = await _service.getOrders(history: _showHistory);
      if (!mounted) return;
      setState(() => _orders = result);
    } catch (error) {
      if (!mounted) return;
      setState(
        () => _error = error is ApiException
            ? error.message
            : 'Gagal memuat pesanan.',
      );
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  String _status(String value) =>
      const {
        'waiting_payment': 'Menunggu Bayar',
        'confirmed': 'Siap Berangkat',
        'on_the_way': 'Dalam Perjalanan',
        'arrived': 'Tiba di Lokasi',
        'in_progress': 'Sedang Dikerjakan',
        'mitra_completed': 'Menunggu Konfirmasi Customer',
        'completed': 'Selesai · Lunas',
        'cancelled': 'Dibatalkan',
      }[value] ??
      value;

  @override
  Widget build(BuildContext context) => RefreshIndicator(
    onRefresh: _loadOrders,
    child: ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
      children: [
        Row(
          children: [
            ChoiceChip(
              label: const Text('Tugas Aktif'),
              selected: !_showHistory,
              onSelected: (selected) {
                if (!selected || !_showHistory) return;
                setState(() => _showHistory = false);
                _loadOrders();
              },
            ),
            const SizedBox(width: 8),
            ChoiceChip(
              label: const Text('Riwayat Selesai'),
              selected: _showHistory,
              onSelected: (selected) {
                if (!selected || _showHistory) return;
                setState(() => _showHistory = true);
                _loadOrders();
              },
            ),
          ],
        ),
        const SizedBox(height: 16),
        if (_loading && _orders.isEmpty)
          const Center(
            child: Padding(
              padding: EdgeInsets.all(36),
              child: CircularProgressIndicator(),
            ),
          ),
        if (_error != null && _orders.isEmpty)
          _StateCard(message: _error!, onRetry: _loadOrders),
        if (!_loading && _error == null && _orders.isEmpty)
          _StateCard(
            message: _showHistory
                ? 'Belum ada riwayat pekerjaan selesai.'
                : 'Belum ada tugas aktif.',
          ),
        ..._orders.map(
          (order) => Card(
            margin: const EdgeInsets.only(bottom: 10),
            child: InkWell(
              borderRadius: BorderRadius.circular(18),
              onTap: () async {
                await Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => OrderDetailPage(orderCode: order.orderCode),
                  ),
                );
                if (mounted) _loadOrders();
              },
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            order.scheduledAt != null
                                ? '#${order.orderCode} · ${AppFormatters.dateTime(order.scheduledAt!)} WIB'
                                : '#${order.orderCode}',
                            style: AppTheme.mono(
                              fontSize: 11,
                              fontWeight: FontWeight.w500,
                              color: AppColors.mutedStone,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '${order.serviceName} · ${order.propertySizeName}',
                            style: Theme.of(context).textTheme.labelLarge,
                          ),
                          const SizedBox(height: 2),
                          Text(
                            order.customerName,
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 12),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          AppFormatters.currency(order.totalPrice),
                          style: AppTheme.mono(
                            fontSize: 13,
                            color: AppColors.forestDeep,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          _status(order.orderStatus),
                          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: order.orderStatus == 'cancelled'
                                ? AppColors.coralDanger
                                : AppColors.emeraldActive,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    ),
  );
}

class _StateCard extends StatelessWidget {
  final String message;
  final VoidCallback? onRetry;

  const _StateCard({required this.message, this.onRetry});

  @override
  Widget build(BuildContext context) => Card(
    child: Padding(
      padding: const EdgeInsets.all(22),
      child: Column(
        children: [
          Text(
            message,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodySmall,
          ),
          if (onRetry != null)
            TextButton(onPressed: onRetry, child: const Text('Coba lagi')),
        ],
      ),
    ),
  );
}
