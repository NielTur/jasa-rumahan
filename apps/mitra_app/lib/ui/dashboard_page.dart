import 'dart:async';

import 'package:core/core.dart';
import 'package:flutter/material.dart';

import '../service/dashboard_service.dart';
import '../service/mitra_profile_service.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import 'mitra_chat_page.dart';
import 'order_detail_page.dart';

class DashboardPage extends StatefulWidget {
  final AuthUser user;
  final int refreshTick;
  final bool isActive;
  final VoidCallback? onOpenOffersTab;

  const DashboardPage({
    super.key,
    required this.user,
    this.refreshTick = 0,
    this.isActive = true,
    this.onOpenOffersTab,
  });

  @override
  State<DashboardPage> createState() => _DashboardPageState();
}

class _DashboardPageState extends State<DashboardPage> {
  final DashboardService _service = DashboardService();
  final MitraProfileService _profileService = MitraProfileService();

  DashboardData? _data;
  Timer? _pollTimer;
  bool _isLoading = true;
  bool _isAvailable = true;
  bool _togglingAvailability = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadDashboard();
    _loadAvailabilityStatus();
    _pollTimer = Timer.periodic(
      const Duration(seconds: 8),
      (_) {
        if (widget.isActive) {
          _loadDashboard(silent: true);
        }
      },
    );
  }

  @override
  void didUpdateWidget(covariant DashboardPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isActive && oldWidget.refreshTick != widget.refreshTick) {
      _loadDashboard(silent: true);
      _loadAvailabilityStatus();
    }
  }

  Future<void> _loadAvailabilityStatus() async {
    try {
      final profile = await _profileService.getProfile();
      if (!mounted) return;
      setState(() => _isAvailable = profile.isAvailable);
    } catch (_) {}
  }

  Future<void> _toggleAvailability() async {
    if (_togglingAvailability) return;
    final target = !_isAvailable;
    setState(() => _togglingAvailability = true);

    try {
      final updated = await _profileService.updateProfile(isAvailable: target);
      if (!mounted) return;
      setState(() => _isAvailable = updated.isAvailable);
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(
              updated.isAvailable
                  ? 'Status Mitra: Aktif menerima pesanan.'
                  : 'Status Mitra: Nonaktif sementara.',
            ),
          ),
        );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            e is ApiException ? e.message : 'Gagal mengubah status aktif.',
          ),
        ),
      );
    } finally {
      if (mounted) setState(() => _togglingAvailability = false);
    }
  }

  @override
  void dispose() {
    _pollTimer?.cancel();
    super.dispose();
  }

  Future<void> _loadDashboard({bool silent = false}) async {
    if (!silent) {
      setState(() {
        _isLoading = true;
        _error = null;
      });
    }

    try {
      final result = await _service.getDashboardData();
      if (!mounted) return;
      setState(() {
        _data = result;
        _error = null;
      });
    } catch (error) {
      if (!mounted || silent) return;
      setState(
        () => _error = error is ApiException
            ? error.message
            : 'Gagal mengambil data dashboard.',
      );
    } finally {
      if (mounted && !silent) setState(() => _isLoading = false);
    }
  }

  String _initials(String fullName) {
    final parts = fullName.trim().split(RegExp(r'\s+'));
    if (parts.isEmpty || parts.first.isEmpty) return 'M';
    if (parts.length == 1) return parts.first[0].toUpperCase();
    return '${parts.first[0]}${parts[1][0]}'.toUpperCase();
  }

  Map<String, dynamic> _map(dynamic value) =>
      value is Map ? Map<String, dynamic>.from(value) : {};

  String _statusLabel(String status) {
    const labels = {
      'waiting_payment': 'Menunggu Bayar',
      'confirmed': 'Siap Berangkat',
      'on_the_way': 'Dalam Perjalanan',
      'arrived': 'Tiba di Lokasi',
      'in_progress': 'Sedang Dikerjakan',
      'mitra_completed': 'Menunggu Konfirmasi Customer',
      'completed': 'Selesai',
      'cancelled': 'Dibatalkan',
    };
    return labels[status] ?? status;
  }

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      onRefresh: _loadDashboard,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
        children: [
          _buildMitraIdentityHeader(),
          const SizedBox(height: 18),
          if (_isLoading && _data == null)
            const Padding(
              padding: EdgeInsets.all(48),
              child: Center(child: CircularProgressIndicator()),
            )
          else if (_error != null && _data == null)
            _ErrorView(message: _error!, onRetry: _loadDashboard)
          else if (_data != null) ...[
            Row(
              children: [
                Expanded(
                  child: _SummaryCard(
                    title: 'Tawaran Baru',
                    value: '${_data!.offers.length}',
                    highlight: _data!.offers.isNotEmpty,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _SummaryCard(
                    title: 'Tugas Aktif',
                    value: '${_data!.orders.length}',
                  ),
                ),
              ],
            ),
            if (_data!.offers.isNotEmpty) ...[
              const SizedBox(height: 16),
              _buildIncomingOffersBanner(_data!.offers.length),
            ],
            const SizedBox(height: 22),
            Text(
              'Tugas Aktif Saat Ini',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 10),
            if (_data!.orders.isEmpty)
              const _EmptyView(
                message: 'Belum ada tugas aktif. Pantau tab Tawaran untuk order baru.',
              )
            else
              ..._data!.orders.map(_buildActiveTaskCard),
          ],
        ],
      ),
    );
  }

  Widget _buildMitraIdentityHeader() {
    return Row(
      children: [
        Container(
          width: 48,
          height: 48,
          decoration: BoxDecoration(
            color: AppColors.forestDeep,
            borderRadius: BorderRadius.circular(14),
          ),
          alignment: Alignment.center,
          child: Text(
            _initials(widget.user.fullName),
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w800,
              fontSize: 16,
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
                      widget.user.fullName,
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                  ),
                  const SizedBox(width: 6),
                  const Icon(
                    Icons.verified_outlined,
                    size: 18,
                    color: AppColors.emeraldActive,
                  ),
                ],
              ),
              Text(
                'Mitra HomeCare · ${widget.user.phone}',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
          ),
        ),
        InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: _togglingAvailability ? null : _toggleAvailability,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: _isAvailable ? AppColors.mintTint : AppColors.surfaceSand,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: _isAvailable
                    ? AppColors.emeraldActive
                    : AppColors.borderHairline,
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (_togglingAvailability)
                  const SizedBox(
                    width: 13,
                    height: 13,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                else
                  Icon(
                    Icons.power_settings_new_rounded,
                    size: 15,
                    color: _isAvailable
                        ? AppColors.forestDeep
                        : AppColors.mutedStone,
                  ),
                const SizedBox(width: 5),
                Text(
                  _isAvailable ? 'Aktif' : 'Nonaktif',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: _isAvailable
                        ? AppColors.forestDeep
                        : AppColors.mutedStone,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildIncomingOffersBanner(int count) {
    return InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: widget.onOpenOffersTab,
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppColors.mintTint.withValues(alpha: 0.7),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.emeraldActive),
        ),
        child: Row(
          children: [
            const Icon(
              Icons.notifications_active_rounded,
              color: AppColors.forestDeep,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                'Ada $count penawaran order baru siap diambil!',
                style: Theme.of(context).textTheme.labelLarge?.copyWith(
                  color: AppColors.forestDeep,
                ),
              ),
            ),
            const Icon(
              Icons.arrow_forward_ios_rounded,
              size: 15,
              color: AppColors.forestDeep,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildActiveTaskCard(Map<String, dynamic> raw) {
    final order = MitraOrder.fromJson(raw);
    final payment = _map(raw['payment']);
    final isPaid = payment['payment_status'] == 'paid';

    final stageIdx = switch (order.orderStatus) {
      'confirmed' => 0,
      'on_the_way' || 'arrived' => 1,
      'in_progress' => 2,
      'mitra_completed' || 'completed' => 3,
      _ => 0,
    };

    return Card(
      margin: const EdgeInsets.only(bottom: 14),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: () async {
          await Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => OrderDetailPage(orderCode: order.orderCode),
            ),
          );
          if (mounted) _loadDashboard(silent: true);
        },
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'TUGAS AKTIF · #${order.orderCode}',
                    style: AppTheme.mono(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: AppColors.mutedStone,
                    ),
                  ),
                  Text(
                    'Total Layanan',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          order.serviceName,
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        const SizedBox(height: 2),
                        Text(
                          order.propertySizeName,
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        AppFormatters.currency(order.totalPrice),
                        style: AppTheme.mono(
                          fontSize: 16,
                          color: AppColors.charcoalSlate,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: isPaid
                              ? AppColors.mintTint
                              : AppColors.surfaceSand,
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          isPaid ? 'BAYAR: PAID' : 'MENUNGGU BAYAR',
                          style: AppTheme.mono(
                            fontSize: 10,
                            color: isPaid
                                ? AppColors.forestDeep
                                : AppColors.amberWarning,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              if (order.addons.isNotEmpty) ...[
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.surfaceSand.withValues(alpha: 0.6),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(
                          'Add-on: ${order.addons.map((a) => a.name).join(', ')}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: AppColors.charcoalSlate,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      Text(
                        '+${AppFormatters.currency(order.addons.fold<int>(0, (s, a) => s + a.subtotal))}',
                        style: AppTheme.mono(fontSize: 11),
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.canvasCream,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.borderHairline),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Text(
                            order.customerName,
                            style: Theme.of(context).textTheme.labelLarge,
                          ),
                        ),
                        if (order.scheduledAt != null)
                          Text(
                            '${AppFormatters.time(order.scheduledAt!)} WIB',
                            style: AppTheme.mono(
                              fontSize: 11,
                              color: AppColors.mutedStone,
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(
                          Icons.location_on_outlined,
                          size: 16,
                          color: AppColors.emeraldActive,
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            order.serviceAddress,
                            style: Theme.of(context).textTheme.bodyMedium,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: FilledButton.tonalIcon(
                            style: FilledButton.styleFrom(
                              backgroundColor: AppColors.mintTint,
                              foregroundColor: AppColors.forestDeep,
                            ),
                            onPressed: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => MitraChatPage(
                                    orderCode: order.orderCode,
                                    customerName: order.customerName,
                                  ),
                                ),
                              );
                            },
                            icon: const Icon(
                              Icons.chat_bubble_outline_rounded,
                              size: 17,
                            ),
                            label: const Text('Chat Aplikasi'),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: FilledButton.icon(
                            style: FilledButton.styleFrom(
                              backgroundColor: AppColors.forestDeep,
                              foregroundColor: Colors.white,
                            ),
                            onPressed: () async {
                              await Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => OrderDetailPage(
                                    orderCode: order.orderCode,
                                  ),
                                ),
                              );
                              if (mounted) _loadDashboard(silent: true);
                            },
                            icon: const Icon(
                              Icons.arrow_forward_rounded,
                              size: 17,
                            ),
                            label: const Text('Kelola'),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Tahap Pengerjaan',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  Text(
                    _statusLabel(order.orderStatus),
                    style: AppTheme.mono(
                      fontSize: 11,
                      color: AppColors.forestDeep,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Row(
                children: List.generate(4, (i) {
                  const labels = ['Siap', 'OTW', 'Kerja', 'Selesai'];
                  final active = stageIdx >= i;
                  return Expanded(
                    child: Padding(
                      padding: EdgeInsets.only(right: i == 3 ? 0 : 6),
                      child: Column(
                        children: [
                          Container(
                            height: 5,
                            decoration: BoxDecoration(
                              color: active
                                  ? AppColors.emeraldActive
                                  : AppColors.surfaceSand,
                              borderRadius: BorderRadius.circular(4),
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            labels[i],
                            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              color: active
                                  ? AppColors.forestDeep
                                  : AppColors.mutedStone,
                              fontWeight:
                                  active ? FontWeight.w700 : FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                }),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SummaryCard extends StatelessWidget {
  final String title;
  final String value;
  final bool highlight;

  const _SummaryCard({
    required this.title,
    required this.value,
    this.highlight = false,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      color: highlight ? AppColors.mintTint.withValues(alpha: 0.5) : Colors.white,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: Theme.of(context).textTheme.bodySmall),
            const SizedBox(height: 6),
            Text(
              value,
              style: AppTheme.mono(fontSize: 22, color: AppColors.forestDeep),
            ),
          ],
        ),
      ),
    );
  }
}

class _EmptyView extends StatelessWidget {
  final String message;

  const _EmptyView({required this.message});

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(22),
        child: Center(
          child: Text(
            message,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ),
      ),
    );
  }
}

class _ErrorView extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;

  const _ErrorView({required this.message, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            const Icon(Icons.cloud_off_outlined, size: 40),
            const SizedBox(height: 12),
            Text(message, textAlign: TextAlign.center),
            const SizedBox(height: 12),
            OutlinedButton(onPressed: onRetry, child: const Text('Coba Lagi')),
          ],
        ),
      ),
    );
  }
}
