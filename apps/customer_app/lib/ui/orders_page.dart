import 'package:flutter/material.dart';
import 'package:core/core.dart';

import '../service/order_history_service.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import 'order_detail_page.dart';
import 'widgets/service_visuals.dart';

class OrdersPage extends StatefulWidget {
  final int refreshKey;
  final OrderHistoryService? orderHistoryService;

  const OrdersPage({
    super.key,
    this.refreshKey = 0,
    this.orderHistoryService,
  });

  @override
  State<OrdersPage> createState() => _OrdersPageState();
}

class _OrdersPageState extends State<OrdersPage> {
  late final OrderHistoryService _service;

  List<Map<String, dynamic>> _orders = [];
  bool _isLoading = true;
  bool _isLoggedIn = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _service = widget.orderHistoryService ?? OrderHistoryService();
    _loadOrders();
  }

  @override
  void didUpdateWidget(covariant OrdersPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.refreshKey != widget.refreshKey) {
      _loadOrders();
    }
  }

  Future<void> _loadOrders() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final token = await UserInfo.getToken();
      final loggedIn = token != null && token.isNotEmpty;

      final orders = await _service.getOrders();
      if (!mounted) return;

      setState(() {
        _orders = orders;
        _isLoggedIn = loggedIn;
        _isLoading = false;
      });
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() {
        _errorMessage = error.message;
        _isLoading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _errorMessage = 'Terjadi kesalahan saat memuat pesanan.';
        _isLoading = false;
      });
    }
  }

  Future<void> _openTrackGuestDialog() async {
    final codeCtrl = TextEditingController();
    final phoneCtrl = TextEditingController();
    var submitting = false;
    String? dialogError;

    final trackedCode = await showDialog<String>(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: const Text('Lacak Pesanan Tamu'),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(
                    controller: codeCtrl,
                    textCapitalization: TextCapitalization.characters,
                    decoration: const InputDecoration(
                      labelText: 'Kode Pesanan (contoh: JR-7K2M9QXD)',
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: phoneCtrl,
                    keyboardType: TextInputType.phone,
                    decoration: const InputDecoration(
                      labelText: 'Nomor HP Pemesan (08...)',
                    ),
                  ),
                  if (dialogError != null) ...[
                    const SizedBox(height: 10),
                    Text(
                      dialogError!,
                      style: const TextStyle(
                        color: AppColors.coralDanger,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ],
              ),
              actions: [
                TextButton(
                  onPressed: submitting
                      ? null
                      : () => Navigator.pop(dialogContext),
                  child: const Text('Batal'),
                ),
                FilledButton(
                  onPressed: submitting
                      ? null
                      : () async {
                          final code = codeCtrl.text.trim();
                          final phone = phoneCtrl.text.trim();
                          if (code.isEmpty || phone.isEmpty) {
                            setDialogState(() {
                              dialogError = 'Kode pesanan dan nomor HP wajib diisi.';
                            });
                            return;
                          }
                          setDialogState(() {
                            submitting = true;
                            dialogError = null;
                          });
                          try {
                            final order = await _service.trackAndSaveGuestOrder(
                              orderCode: code,
                              phone: phone,
                            );
                            if (!dialogContext.mounted) return;
                            Navigator.pop(
                              dialogContext,
                              order['order_code']?.toString(),
                            );
                          } on ApiException catch (e) {
                            setDialogState(() {
                              submitting = false;
                              dialogError = e.message;
                            });
                          } catch (_) {
                            setDialogState(() {
                              submitting = false;
                              dialogError = 'Gagal mencari pesanan.';
                            });
                          }
                        },
                  child: Text(submitting ? 'Mencari...' : 'Cari Pesanan'),
                ),
              ],
            );
          },
        );
      },
    );

    codeCtrl.dispose();
    phoneCtrl.dispose();

    if (trackedCode == null || trackedCode.isEmpty || !mounted) return;

    await _loadOrders();
    if (!mounted) return;

    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => OrderDetailPage(orderCode: trackedCode),
      ),
    );
    if (mounted) _loadOrders();
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Pesanan Saya',
                        style: Theme.of(context).textTheme.headlineMedium,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        _isLoggedIn
                            ? ' tersinkronisasi dengan akun'
                            : 'Tamu · tersimpan di perangkat ini',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
                if (!_isLoggedIn)
                  OutlinedButton.icon(
                    onPressed: _openTrackGuestDialog,
                    icon: const Icon(Icons.manage_search_rounded, size: 18),
                    label: const Text('Lacak Kode'),
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(0, 40),
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                    ),
                  ),
                IconButton(
                  onPressed: _isLoading ? null : _loadOrders,
                  icon: const Icon(Icons.refresh_rounded),
                  tooltip: 'Muat ulang',
                ),
              ],
            ),
            const SizedBox(height: 16),
            Expanded(child: _buildContent()),
          ],
        ),
      ),
    );
  }

  Widget _buildContent() {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_errorMessage != null) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.wifi_off_outlined, size: 44),
            const SizedBox(height: 12),
            Text(_errorMessage!, textAlign: TextAlign.center),
            const SizedBox(height: 12),
            FilledButton(
              onPressed: _loadOrders,
              child: const Text('Coba lagi'),
            ),
          ],
        ),
      );
    }

    if (_orders.isEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(20),
              decoration: const BoxDecoration(
                color: AppColors.mintTint,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.receipt_long_outlined,
                size: 42,
                color: AppColors.forestDeep,
              ),
            ),
            const SizedBox(height: 14),
            Text(
              'Belum ada pesanan',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 6),
            Text(
              'Pilih layanan di Beranda atau lacak dengan kode pesanan.',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _loadOrders,
      child: ListView.separated(
        itemCount: _orders.length,
        separatorBuilder: (_, _) => const SizedBox(height: 12),
        itemBuilder: (context, index) {
          final order = _orders[index];
          final orderCode = order['order_code']?.toString() ?? '';

          return InkWell(
            borderRadius: BorderRadius.circular(18),
            onTap: orderCode.isEmpty
                ? null
                : () async {
                    await Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => OrderDetailPage(
                          orderCode: orderCode,
                          orderService: widget.orderHistoryService,
                        ),
                      ),
                    );
                    if (mounted) {
                      _loadOrders();
                    }
                  },
            child: _buildOrderCard(order),
          );
        },
      ),
    );
  }

  Widget _buildOrderCard(Map<String, dynamic> order) {
    final service = order['service'] is Map
        ? Map<String, dynamic>.from(order['service'] as Map)
        : <String, dynamic>{};
    final property = order['property_size'] is Map
        ? Map<String, dynamic>.from(order['property_size'] as Map)
        : <String, dynamic>{};
    final pricing = order['pricing'] is Map
        ? Map<String, dynamic>.from(order['pricing'] as Map)
        : <String, dynamic>{};

    final serviceName = service['service_name']?.toString() ?? 'Jasa Rumahan';
    final sizeName = property['size_name']?.toString() ?? '-';
    final orderCode = order['order_code']?.toString() ?? '-';
    final status = order['order_status']?.toString() ?? '-';
    final total = _toInt(pricing['total_price']);
    final scheduledAt = DateTime.tryParse(
      order['scheduled_at']?.toString() ?? '',
    );

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          children: [
            AppIllustration(
              assetPath: ServiceVisuals.assetForServiceName(serviceName),
              width: 66,
              height: 66,
              borderRadius: BorderRadius.circular(12),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          '#$orderCode',
                          style: AppTheme.mono(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: AppColors.mutedStone,
                          ),
                        ),
                      ),
                      _statusIndicator(status),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    serviceName,
                    style: Theme.of(context).textTheme.labelLarge,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    scheduledAt != null
                        ? '$sizeName · ${AppFormatters.dateTime(scheduledAt)}'
                        : sizeName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  const SizedBox(height: 6),
                  Text(
                    AppFormatters.currency(total),
                    style: AppTheme.mono(
                      fontSize: 14,
                      color: AppColors.forestDeep,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _statusIndicator(String status) {
    final color = switch (status) {
      'cancelled' => AppColors.coralDanger,
      'completed' => AppColors.sageFresh,
      'waiting_payment' => AppColors.amberWarning,
      _ => AppColors.emeraldActive,
    };

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 7,
          height: 7,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 5),
        Text(
          _statusLabel(status),
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
            color: color,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
  }

  String _statusLabel(String status) {
    switch (status) {
      case 'pending':
      case 'waiting_payment':
        return 'Menunggu Bayar';
      case 'searching_mitra':
        return 'Mencari Mitra';
      case 'confirmed':
        return 'Dikonfirmasi';
      case 'on_the_way':
        return 'Mitra OTW';
      case 'arrived':
        return 'Mitra Tiba';
      case 'in_progress':
        return 'Dikerjakan';
      case 'mitra_completed':
        return 'Cek Foto & Konfirmasi';
      case 'completed':
        return 'Selesai';
      case 'cancelled':
        return 'Dibatalkan';
      default:
        return status.replaceAll('_', ' ');
    }
  }

  int _toInt(dynamic value) {
    if (value is int) return value;
    if (value is num) return value.toInt();
    return int.tryParse(value?.toString() ?? '') ?? 0;
  }
}
