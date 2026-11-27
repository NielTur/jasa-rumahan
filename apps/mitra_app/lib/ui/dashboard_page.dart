import 'dart:async';

import 'package:core/core.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../service/dashboard_service.dart';
import '../service/mitra_offer_service.dart';
import '../service/mitra_order_service.dart';
import '../service/mitra_profile_service.dart';
import '../service/mitra_services_service.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import 'mitra_chat_page.dart';
import 'order_detail_page.dart';

/// Beranda Mitra (CR-27):
/// Menyelaraskan tampilan dengan mockup Eco Green & Warm Neutral (60-30-10):
/// - Header identitas Mitra + toggle cepat Online/Offline.
/// - 3 kartu ringkasan KPI nyata dari API (Order Selesai, Jasa Aktif, Tawaran Baru).
/// - Kartu Hero Hijau Tua (#1B4332) untuk setiap Penawaran Pesanan Masuk langsung di Beranda.
/// - Kartu Tugas Aktif dengan Salin No. HP + Chat Customer di aplikasi (CR-17, tanpa WhatsApp),
///   progres 4 tahap, dan akses langsung ke detail pekerjaan & unggah foto bukti (CR-18).
class DashboardPage extends StatefulWidget {
  final AuthUser user;
  final int refreshTick;
  final bool isActive;
  final VoidCallback? onOpenServicesTab;
  final ValueChanged<int>? onOffersCountChanged;

  const DashboardPage({
    super.key,
    required this.user,
    this.refreshTick = 0,
    this.isActive = true,
    this.onOpenServicesTab,
    this.onOffersCountChanged,
  });

  @override
  State<DashboardPage> createState() => _DashboardPageState();
}

class _DashboardPageState extends State<DashboardPage> {
  final DashboardService _dashboardService = DashboardService();
  final MitraOfferService _offerService = MitraOfferService();
  final MitraOrderService _orderService = MitraOrderService();
  final MitraProfileService _profileService = MitraProfileService();
  final MitraServicesService _servicesService = MitraServicesService();

  List<MitraOffer> _offers = [];
  List<MitraOrder> _activeOrders = [];
  List<String> _activeServiceNames = [];
  int _completedCount = 0;

  bool _isLoading = true;
  bool _isAvailable = true;
  bool _togglingAvailability = false;
  String? _serviceArea;
  String? _error;

  final Set<int> _processingOffers = {};
  Timer? _pollTimer;
  Timer? _countdownTimer;

  @override
  void initState() {
    super.initState();
    _loadAll();
    _pollTimer = Timer.periodic(
      const Duration(seconds: 8),
      (_) {
        if (widget.isActive) {
          _loadDashboard(silent: true);
        }
      },
    );
    _countdownTimer = Timer.periodic(
      const Duration(seconds: 1),
      (_) {
        if (mounted && widget.isActive && _offers.isNotEmpty) {
          setState(() {});
        }
      },
    );
  }

  @override
  void didUpdateWidget(covariant DashboardPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isActive && oldWidget.refreshTick != widget.refreshTick) {
      _loadAll(silent: true);
    }
  }

  @override
  void dispose() {
    _pollTimer?.cancel();
    _countdownTimer?.cancel();
    super.dispose();
  }

  Future<void> _loadAll({bool silent = false}) async {
    await Future.wait([
      _loadDashboard(silent: silent),
      _loadMetaSummary(),
    ]);
  }

  Future<void> _loadMetaSummary() async {
    try {
      final results = await Future.wait<dynamic>([
        _profileService.getProfile(),
        _servicesService.getServices(),
        _orderService.getOrders(history: true),
      ]);
      if (!mounted) return;

      final profile = results[0] as MitraProfile;
      final services = results[1] as List<MitraServiceItem>;
      final history = results[2] as List<MitraOrder>;

      setState(() {
        _isAvailable = profile.isAvailable;
        _serviceArea = profile.serviceArea;
        _activeServiceNames = services
            .where((item) => item.selected)
            .map((item) => item.serviceName)
            .toList();
        _completedCount = history
            .where((order) => order.orderStatus == 'completed')
            .length;
      });
    } catch (_) {
      // Ringkasan meta bersifat pendamping agar tidak mengganggu muat utama.
    }
  }

  Future<void> _loadDashboard({bool silent = false}) async {
    if (!silent) {
      setState(() {
        _isLoading = true;
        _error = null;
      });
    }

    try {
      final result = await _dashboardService.getDashboardData();
      if (!mounted) return;

      final parsedOffers = result.offers
          .map((raw) => MitraOffer.fromJson(raw))
          .toList();
      final parsedOrders = result.orders
          .map((raw) => MitraOrder.fromJson(raw))
          .toList();

      setState(() {
        _offers = parsedOffers;
        _activeOrders = parsedOrders;
        _error = null;
      });
      widget.onOffersCountChanged?.call(parsedOffers.length);
    } catch (error) {
      if (!mounted || silent) return;
      setState(
        () => _error = error is ApiException
            ? error.message
            : 'Gagal mengambil data beranda mitra.',
      );
    } finally {
      if (mounted && !silent) setState(() => _isLoading = false);
    }
  }

  Future<void> _toggleAvailability() async {
    if (_togglingAvailability) return;
    final target = !_isAvailable;
    setState(() => _togglingAvailability = true);

    try {
      final updated = await _profileService.updateProfile(isAvailable: target);
      if (!mounted) return;
      setState(() => _isAvailable = updated.isAvailable);
      _showSnack(
        updated.isAvailable
            ? 'Status Mitra: Online — siap menerima pesanan.'
            : 'Status Mitra: Offline sementara.',
      );
    } catch (e) {
      if (!mounted) return;
      _showSnack(
        e is ApiException ? e.message : 'Gagal mengubah status online.',
        isError: true,
      );
    } finally {
      if (mounted) setState(() => _togglingAvailability = false);
    }
  }

  Future<void> _handleOffer(MitraOffer offer, {required bool accept}) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(accept ? 'Terima Penawaran?' : 'Tolak Penawaran?'),
        content: Text(
          accept
              ? 'Terima pesanan ${offer.serviceName} (${offer.propertySizeName}) senilai ${AppFormatters.currency(offer.totalPrice)}?'
              : 'Yakin ingin melewatkan tawaran ${offer.serviceName}?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            style: accept
                ? FilledButton.styleFrom(backgroundColor: AppColors.forestDeep)
                : FilledButton.styleFrom(
                    backgroundColor: AppColors.coralDanger,
                  ),
            onPressed: () => Navigator.pop(context, true),
            child: Text(accept ? 'Terima Order' : 'Tolak'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    setState(() => _processingOffers.add(offer.attemptId));
    try {
      if (accept) {
        final order = await _offerService.acceptOffer(offer.attemptId);
        if (!mounted) return;
        await _loadAll(silent: true);
        if (!mounted) return;

        _showSnack('Pesanan #${order.orderCode} berhasil diterima!');
        await Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => OrderDetailPage(orderCode: order.orderCode),
          ),
        );
        if (mounted) _loadAll(silent: true);
      } else {
        await _offerService.rejectOffer(offer.attemptId);
        if (!mounted) return;
        _showSnack('Penawaran dilewatkan.');
        await _loadDashboard(silent: true);
      }
    } catch (error) {
      if (!mounted) return;
      _showSnack(
        error is ApiException ? error.message : 'Tindakan gagal diproses.',
        isError: true,
      );
      await _loadDashboard(silent: true);
    } finally {
      if (mounted) setState(() => _processingOffers.remove(offer.attemptId));
    }
  }

  Future<void> _copyPhone(String phone) async {
    final clean = phone.trim();
    if (clean.isEmpty || clean == '-') {
      _showSnack('Nomor HP customer belum tersedia.');
      return;
    }
    await Clipboard.setData(ClipboardData(text: clean));
    if (!mounted) return;
    _showSnack('Nomor HP customer disalin: $clean');
  }

  void _showSnack(String message, {bool isError = false}) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          backgroundColor: isError ? AppColors.coralDanger : null,
        ),
      );
  }

  String _initials(String fullName) {
    final parts = fullName.trim().split(RegExp(r'\s+'));
    if (parts.isEmpty || parts.first.isEmpty) return 'M';
    if (parts.length == 1) return parts.first[0].toUpperCase();
    return '${parts.first[0]}${parts[1][0]}'.toUpperCase();
  }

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

  String _formatCountdown(DateTime? expiresAt) {
    if (expiresAt == null) return 'Siap Diambil';
    final diff = expiresAt.toUtc().difference(DateTime.now().toUtc());
    if (diff.isNegative) return 'Segera Berakhir';
    final mins = diff.inMinutes.remainder(60).toString().padLeft(2, '0');
    final secs = diff.inSeconds.remainder(60).toString().padLeft(2, '0');
    if (diff.inHours > 0) {
      return '${diff.inHours}:$mins:$secs';
    }
    return '$mins:$secs';
  }

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      onRefresh: () => _loadAll(),
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
        children: [
          _buildMitraIdentityHeader(),
          const SizedBox(height: 16),
          if (_isLoading && _offers.isEmpty && _activeOrders.isEmpty)
            const Padding(
              padding: EdgeInsets.all(48),
              child: Center(child: CircularProgressIndicator()),
            )
          else if (_error != null && _offers.isEmpty && _activeOrders.isEmpty)
            _ErrorView(message: _error!, onRetry: () => _loadAll())
          else ...[
            _buildKpiRow(),
            const SizedBox(height: 12),
            _buildActiveServicesStrip(),
            if (_offers.isNotEmpty) ...[
              const SizedBox(height: 18),
              ..._offers.map(_buildIncomingOfferHeroCard),
            ],
            const SizedBox(height: 20),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Tugas Aktif Saat Ini',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: _activeOrders.isNotEmpty
                        ? AppColors.mintTint
                        : AppColors.surfaceSand,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    '${_activeOrders.length} Aktif',
                    style: AppTheme.mono(
                      fontSize: 11,
                      color: _activeOrders.isNotEmpty
                          ? AppColors.forestDeep
                          : AppColors.mutedStone,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            if (_activeOrders.isEmpty)
              _EmptyView(
                message: _isAvailable
                    ? 'Belum ada tugas aktif. Pesanan lunas yang sesuai layanan Anda akan muncul otomatis di atas.'
                    : 'Status Anda sedang Offline. Aktifkan tombol Online di kanan atas untuk mulai menerima pesanan.',
                onRefresh: () => _loadAll(),
              )
            else
              ..._activeOrders.map(_buildActiveTaskCard),
          ],
        ],
      ),
    );
  }

  Widget _buildMitraIdentityHeader() {
    final areaLabel = (_serviceArea != null && _serviceArea!.trim().isNotEmpty)
        ? _serviceArea!.trim()
        : 'Area layanan belum diatur';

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
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  const SizedBox(width: 5),
                  const Icon(
                    Icons.verified_outlined,
                    size: 17,
                    color: AppColors.emeraldActive,
                  ),
                ],
              ),
              const SizedBox(height: 2),
              Text(
                '${_activeServiceNames.length} Jasa Aktif · $areaLabel',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
          ),
        ),
        const SizedBox(width: 8),
        InkWell(
          borderRadius: BorderRadius.circular(24),
          onTap: _togglingAvailability ? null : _toggleAvailability,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: _isAvailable ? AppColors.mintTint : AppColors.surfaceSand,
              borderRadius: BorderRadius.circular(24),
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
                  _isAvailable ? 'Online' : 'Offline',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: _isAvailable
                        ? AppColors.forestDeep
                        : AppColors.mutedStone,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildKpiRow() {
    return Row(
      children: [
        Expanded(
          child: _KpiTile(
            label: 'Order Selesai',
            value: '$_completedCount',
            icon: Icons.task_alt_rounded,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _KpiTile(
            label: 'Jasa Aktif',
            value: '${_activeServiceNames.length}/5',
            icon: Icons.handyman_outlined,
            onTap: widget.onOpenServicesTab,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _KpiTile(
            label: 'Tawaran Baru',
            value: '${_offers.length}',
            icon: Icons.notifications_active_outlined,
            highlight: _offers.isNotEmpty,
          ),
        ),
      ],
    );
  }

  Widget _buildActiveServicesStrip() {
    final hasServices = _activeServiceNames.isNotEmpty;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: hasServices
            ? Colors.white
            : AppColors.amberWarning.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: hasServices
              ? AppColors.borderHairline
              : AppColors.amberWarning.withValues(alpha: 0.45),
        ),
      ),
      child: Row(
        children: [
          Icon(
            hasServices
                ? Icons.check_circle_outline_rounded
                : Icons.warning_amber_rounded,
            size: 18,
            color: hasServices
                ? AppColors.emeraldActive
                : AppColors.amberWarning,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              hasServices
                  ? 'Keahlian aktif: ${_activeServiceNames.join(', ')}'
                  : 'Belum ada layanan dipilih. Pilih minimal 1 layanan agar menerima tawaran.',
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: AppColors.charcoalSlate,
                fontWeight: hasServices ? FontWeight.w500 : FontWeight.w700,
              ),
            ),
          ),
          if (widget.onOpenServicesTab != null) ...[
            const SizedBox(width: 6),
            TextButton(
              style: TextButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                minimumSize: Size.zero,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              onPressed: widget.onOpenServicesTab,
              child: const Text('Ubah'),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildIncomingOfferHeroCard(MitraOffer offer) {
    final isBusy = _processingOffers.contains(offer.attemptId);

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.forestDeep,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: AppColors.forestDeep.withValues(alpha: 0.18),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.notifications_active_rounded,
                size: 17,
                color: Color(0xFFFDE68A),
              ),
              const SizedBox(width: 7),
              Expanded(
                child: Text(
                  'Penawaran Pesanan Masuk',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: AppColors.mintTint,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.2,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.timer_outlined,
                      size: 13,
                      color: Color(0xFFFDE68A),
                    ),
                    const SizedBox(width: 4),
                    Text(
                      _formatCountdown(offer.expiresAt),
                      style: AppTheme.mono(
                        fontSize: 11,
                        color: const Color(0xFFFDE68A),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            offer.serviceName,
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
              color: Colors.white,
              fontSize: 17,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            '${offer.propertySizeName} · Tawaran #${offer.attemptNumber} · Sudah Dibayar Lunas',
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: Colors.white.withValues(alpha: 0.78),
            ),
          ),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.09),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: Colors.white.withValues(alpha: 0.12),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Nilai Layanan',
                          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: Colors.white70,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          AppFormatters.currency(offer.totalPrice),
                          style: AppTheme.mono(
                            fontSize: 18,
                            color: Colors.white,
                          ),
                        ),
                      ],
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.sageFresh.withValues(alpha: 0.22),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        '± ${offer.durationMinutes} mnt',
                        style: AppTheme.mono(
                          fontSize: 11,
                          color: AppColors.mintTint,
                        ),
                      ),
                    ),
                  ],
                ),
                if (offer.scheduledAt != null) ...[
                  const SizedBox(height: 10),
                  Divider(
                    height: 1,
                    color: Colors.white.withValues(alpha: 0.12),
                  ),
                  const SizedBox(height: 9),
                  Row(
                    children: [
                      const Icon(
                        Icons.event_available_outlined,
                        size: 15,
                        color: AppColors.mintTint,
                      ),
                      const SizedBox(width: 7),
                      Expanded(
                        child: Text(
                          'Jadwal: ${AppFormatters.dateTime(offer.scheduledAt!)} WIB',
                          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: Colors.white,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
                if (offer.addons.isNotEmpty) ...[
                  const SizedBox(height: 6),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(
                        Icons.add_circle_outline_rounded,
                        size: 15,
                        color: AppColors.mintTint,
                      ),
                      const SizedBox(width: 7),
                      Expanded(
                        child: Text(
                          'Tambahan: ${offer.addons.map((a) => '${a.name} x${a.quantity}').join(', ')}',
                          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: Colors.white.withValues(alpha: 0.85),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.white,
                    backgroundColor: Colors.white.withValues(alpha: 0.08),
                    side: BorderSide(
                      color: Colors.white.withValues(alpha: 0.25),
                    ),
                    minimumSize: const Size.fromHeight(46),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  onPressed: isBusy
                      ? null
                      : () => _handleOffer(offer, accept: false),
                  child: const Text('Tolak'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                flex: 2,
                child: FilledButton.icon(
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.sageFresh,
                    foregroundColor: AppColors.forestDeep,
                    minimumSize: const Size.fromHeight(46),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  onPressed: isBusy
                      ? null
                      : () => _handleOffer(offer, accept: true),
                  icon: isBusy
                      ? const SizedBox(
                          width: 17,
                          height: 17,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: AppColors.forestDeep,
                          ),
                        )
                      : const Icon(Icons.check_circle_rounded, size: 18),
                  label: const Text(
                    'Terima Order',
                    style: TextStyle(fontWeight: FontWeight.w800),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildActiveTaskCard(MitraOrder order) {
    final isPaid = order.paymentStatus == 'paid';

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
        onTap: () => _openOrderDetail(order.orderCode),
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
                          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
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
                    color: AppColors.surfaceSand.withValues(alpha: 0.65),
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
                padding: const EdgeInsets.all(13),
                decoration: BoxDecoration(
                  color: AppColors.canvasCream,
                  borderRadius: BorderRadius.circular(14),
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
                    if (order.addressNotes != null &&
                        order.addressNotes!.trim().isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Padding(
                        padding: const EdgeInsets.only(left: 22),
                        child: Text(
                          'Patokan: ${order.addressNotes!.trim()}',
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ),
                    ],
                    if (order.customerNote != null &&
                        order.customerNote!.trim().isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Padding(
                        padding: const EdgeInsets.only(left: 22),
                        child: Text(
                          'Catatan: ${order.customerNote!.trim()}',
                          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: AppColors.charcoalSlate,
                          ),
                        ),
                      ),
                    ],
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            style: OutlinedButton.styleFrom(
                              foregroundColor: AppColors.charcoalSlate,
                              backgroundColor: Colors.white,
                              side: const BorderSide(
                                color: AppColors.borderHairline,
                              ),
                              minimumSize: const Size.fromHeight(42),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                            onPressed: () => _copyPhone(order.customerPhone),
                            icon: const Icon(Icons.copy_rounded, size: 15),
                            label: const Text('Salin No. HP'),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: FilledButton.tonalIcon(
                            style: FilledButton.styleFrom(
                              backgroundColor: AppColors.mintTint,
                              foregroundColor: AppColors.forestDeep,
                              minimumSize: const Size.fromHeight(42),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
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
                              size: 16,
                            ),
                            label: const Text('Chat Customer'),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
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
              const SizedBox(height: 7),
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
                              fontWeight: active
                                  ? FontWeight.w700
                                  : FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                }),
              ),
              const SizedBox(height: 14),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.forestDeep,
                    foregroundColor: Colors.white,
                    minimumSize: const Size.fromHeight(46),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  onPressed: () => _openOrderDetail(order.orderCode),
                  icon: const Icon(Icons.arrow_forward_rounded, size: 18),
                  label: const Text('Kelola & Perbarui Progres'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _openOrderDetail(String orderCode) async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => OrderDetailPage(orderCode: orderCode),
      ),
    );
    if (mounted) _loadAll(silent: true);
  }
}

class _KpiTile extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final bool highlight;
  final VoidCallback? onTap;

  const _KpiTile({
    required this.label,
    required this.value,
    required this.icon,
    this.highlight = false,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final content = Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 13),
      decoration: BoxDecoration(
        color: highlight
            ? AppColors.mintTint.withValues(alpha: 0.65)
            : Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: highlight ? AppColors.emeraldActive : AppColors.borderHairline,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            icon,
            size: 16,
            color: highlight ? AppColors.forestDeep : AppColors.emeraldActive,
          ),
          const SizedBox(height: 8),
          Text(
            value,
            style: AppTheme.mono(
              fontSize: 18,
              color: AppColors.forestDeep,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ],
      ),
    );

    if (onTap == null) return content;
    return InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: onTap,
      child: content,
    );
  }
}

class _EmptyView extends StatelessWidget {
  final String message;
  final VoidCallback? onRefresh;

  const _EmptyView({required this.message, this.onRefresh});

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(22),
        child: Column(
          children: [
            const Icon(
              Icons.assignment_outlined,
              size: 36,
              color: AppColors.mutedStone,
            ),
            const SizedBox(height: 10),
            Text(
              message,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodySmall,
            ),
            if (onRefresh != null) ...[
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: onRefresh,
                icon: const Icon(Icons.refresh_rounded, size: 16),
                label: const Text('Muat Ulang'),
              ),
            ],
          ],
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
