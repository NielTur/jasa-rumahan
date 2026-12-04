import 'dart:async';

import 'package:core/core.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../service/dashboard_service.dart';
import '../service/mitra_notification_service.dart';
import '../service/mitra_order_service.dart';
import '../service/mitra_profile_service.dart';
import '../service/mitra_services_service.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import 'mitra_chat_page.dart';
import 'order_detail_page.dart';
import 'widgets/incoming_offers_sheet.dart';
import 'widgets/mitra_identity_widgets.dart';

/// Beranda Mitra (Eco Green & Warm Neutral 60-30-10):
/// - Header identitas: Foto Profil Mitra, Nama + lencana terverifikasi,
///   Rating Bintang real (SQL), wilayah layanan, dan toggle cepat Online/Offline.
/// - 2 kartu KPI proporsional: Orderan Selesai & Pendapatan Bulanan (WIB).
/// - Strip keahlian aktif + Tugas Aktif Saat Ini (dengan ajakan interaktif
///   membuka Tawaran Masuk saat ada tawaran menunggu respons Mitra).
class DashboardPage extends StatefulWidget {
  final AuthUser user;
  final int refreshTick;
  final bool isActive;
  final int? pendingOffersCount;
  final VoidCallback? onOpenServicesTab;
  final VoidCallback? onOpenOffers;
  final ValueChanged<int>? onOffersCountChanged;
  final ValueChanged<int>? onUnreadNotificationsChanged;
  final DashboardService? dashboardService;
  final MitraOrderService? orderService;
  final MitraProfileService? profileService;
  final MitraServicesService? servicesService;
  final MitraNotificationService? notificationService;
  final DateTime Function()? nowProvider;

  const DashboardPage({
    super.key,
    required this.user,
    this.refreshTick = 0,
    this.isActive = true,
    this.pendingOffersCount,
    this.onOpenServicesTab,
    this.onOpenOffers,
    this.onOffersCountChanged,
    this.onUnreadNotificationsChanged,
    this.dashboardService,
    this.orderService,
    this.profileService,
    this.servicesService,
    this.notificationService,
    this.nowProvider,
  });

  @override
  State<DashboardPage> createState() => _DashboardPageState();
}

class _DashboardPageState extends State<DashboardPage> {
  late final DashboardService _dashboardService;
  late final MitraOrderService _orderService;
  late final MitraProfileService _profileService;
  late final MitraServicesService _servicesService;
  late final MitraNotificationService _notificationService;

  List<MitraOrder> _activeOrders = [];
  List<String> _activeServiceNames = [];
  List<MitraNotification> _unreadNotifications = [];
  int _pendingOffersCount = 0;
  int _unreadNotificationCount = 0;
  int _completedCount = 0;
  int _monthlyRevenue = 0;

  String? _photoUrl;
  double? _averageRating;
  int _totalReviews = 0;

  bool _isLoading = true;
  bool _isAvailable = true;
  bool _togglingAvailability = false;
  bool _markingNotification = false;
  String? _serviceArea;
  String? _error;

  Timer? _pollTimer;

  @override
  void initState() {
    super.initState();
    _dashboardService = widget.dashboardService ?? DashboardService();
    _orderService = widget.orderService ?? MitraOrderService();
    _profileService = widget.profileService ?? MitraProfileService();
    _servicesService = widget.servicesService ?? MitraServicesService();
    _notificationService =
        widget.notificationService ?? MitraNotificationService();

    _photoUrl = widget.user.photoUrl;
    _averageRating = widget.user.averageRating;
    _totalReviews = widget.user.totalReviews;

    _loadAll();
    // F-9: Polling 8 detik hanya saat tab Beranda aktif, dibersihkan pada dispose.
    _pollTimer = Timer.periodic(
      const Duration(seconds: 8),
      (_) {
        if (widget.isActive) {
          _loadDashboard(silent: true);
          _loadNotifications();
        }
      },
    );
  }

  @override
  void didUpdateWidget(covariant DashboardPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.refreshTick != widget.refreshTick) {
      _loadAll(silent: true);
    }
  }

  int get _effectivePendingOffersCount =>
      widget.pendingOffersCount ?? _pendingOffersCount;

  Future<void> _handleOpenOffers() async {
    if (widget.onOpenOffers != null) {
      widget.onOpenOffers!();
      return;
    }

    final acceptedOrderCode = await showIncomingOffersSheet(
      context,
      notificationService: _notificationService,
      onOffersCountChanged: (count) {
        if (mounted) {
          setState(() => _pendingOffersCount = count);
          widget.onOffersCountChanged?.call(count);
        }
      },
      onUnreadNotificationsChanged: (count) {
        if (mounted) {
          setState(() => _unreadNotificationCount = count);
          widget.onUnreadNotificationsChanged?.call(count);
        }
      },
      onDataChanged: () => _loadAll(silent: true),
    );
    if (!mounted) return;
    await _loadAll(silent: true);
    if (acceptedOrderCode != null && acceptedOrderCode.isNotEmpty && mounted) {
      await _openOrderDetail(acceptedOrderCode);
    }
  }

  @override
  void dispose() {
    _pollTimer?.cancel();
    super.dispose();
  }

  DateTime _toWib(DateTime dt) => dt.toUtc().add(const Duration(hours: 7));

  Future<void> _loadAll({bool silent = false}) async {
    await Future.wait([
      _loadDashboard(silent: silent),
      _loadMetaSummary(),
      _loadNotifications(),
    ]);
  }

  Future<void> _loadNotifications() async {
    try {
      final feed = await _notificationService.getNotifications();
      if (!mounted) return;

      final unreadItems = feed.items.where((item) => !item.isRead).toList();
      final resolvedUnread = feed.unreadCount > 0
          ? feed.unreadCount
          : unreadItems.length;

      setState(() {
        _unreadNotifications = unreadItems;
        _unreadNotificationCount = resolvedUnread;
      });
      widget.onUnreadNotificationsChanged?.call(resolvedUnread);
    } catch (_) {
      // Kegagalan pengingat bersifat non-blocking agar Beranda tetap tampil normal.
    }
  }

  Future<void> _markReminderAsRead(
    MitraNotification item, {
    bool openOrder = false,
  }) async {
    if (_markingNotification) return;
    setState(() => _markingNotification = true);

    try {
      final remainingUnread = await _notificationService.markAsRead(item.id);
      if (!mounted) return;

      setState(() {
        _unreadNotifications = _unreadNotifications
            .where((entry) => entry.id != item.id)
            .toList();
        _unreadNotificationCount = remainingUnread;
      });
      widget.onUnreadNotificationsChanged?.call(remainingUnread);

      if (openOrder && item.orderCode != null && item.orderCode!.isNotEmpty) {
        setState(() => _markingNotification = false);
        await _openOrderDetail(item.orderCode!);
        return;
      }

      _showSnack('Pengingat jadwal ditandai sudah dibaca.');
    } catch (error) {
      if (!mounted) return;
      _showSnack(
        error is ApiException
            ? error.message
            : 'Gagal menandai pengingat jadwal.',
        isError: true,
      );
    } finally {
      if (mounted) setState(() => _markingNotification = false);
    }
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

      final completedOrders = history
          .where((order) => order.orderStatus == 'completed')
          .toList();

      final nowWib = _toWib((widget.nowProvider ?? DateTime.now)());
      var monthlyRevenue = 0;
      for (final order in completedOrders) {
        final scheduled = order.scheduledAt != null
            ? _toWib(order.scheduledAt!)
            : null;
        if (scheduled != null &&
            scheduled.year == nowWib.year &&
            scheduled.month == nowWib.month) {
          monthlyRevenue += order.totalPrice;
        }
      }

      setState(() {
        _isAvailable = profile.isAvailable;
        _serviceArea = profile.serviceArea;
        _photoUrl = profile.photoUrl ?? _photoUrl;
        _averageRating = profile.averageRating;
        _totalReviews = profile.totalReviews;
        _activeServiceNames = services
            .where((item) => item.selected)
            .map((item) => item.serviceName)
            .toList();
        _completedCount = completedOrders.length;
        _monthlyRevenue = monthlyRevenue;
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

      final parsedOrders = result.orders
          .map((raw) => MitraOrder.fromJson(raw))
          .toList();

      setState(() {
        _activeOrders = parsedOrders;
        _pendingOffersCount = result.offers.length;
        _error = null;
      });
      widget.onOffersCountChanged?.call(result.offers.length);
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

  Future<void> _callCustomer(String phone) async {
    final clean = phone.trim();
    final dialNumber = clean.replaceAll(RegExp(r'[^0-9+]'), '');
    if (dialNumber.isEmpty) {
      _showSnack('Nomor telepon customer belum tersedia.');
      return;
    }

    final uri = Uri(scheme: 'tel', path: dialNumber);
    try {
      final launched = await launchUrl(
        uri,
        mode: LaunchMode.externalApplication,
      );
      if (!mounted) return;
      if (!launched) {
        _showSnack('Perangkat ini tidak mendukung panggilan telepon langsung.');
      }
    } catch (_) {
      if (!mounted) return;
      _showSnack('Tidak dapat membuka aplikasi telepon di perangkat ini.');
    }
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
      onRefresh: () => _loadAll(),
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
        children: [
          _buildMitraIdentityHeader(),
          const SizedBox(height: 16),
          if (_isLoading && _activeOrders.isEmpty)
            const Padding(
              padding: EdgeInsets.all(48),
              child: Center(child: CircularProgressIndicator()),
            )
          else if (_error != null && _activeOrders.isEmpty)
            _ErrorView(message: _error!, onRetry: () => _loadAll())
          else ...[
            _buildKpiRow(),
            const SizedBox(height: 12),
            _buildActiveServicesStrip(),
            if (_unreadNotifications.isNotEmpty) ...[
              const SizedBox(height: 14),
              _buildScheduleReminderBanner(),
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
            if (_activeOrders.isEmpty && _effectivePendingOffersCount > 0)
              _PendingOffersPromptCard(
                pendingCount: _effectivePendingOffersCount,
                onOpenOffers: _handleOpenOffers,
                onRefresh: () => _loadAll(),
              )
            else if (_activeOrders.isEmpty)
              _EmptyView(
                message: _isAvailable
                    ? 'Belum ada tugas aktif. Pesanan baru yang masuk akan muncul di ikon lonceng notifikasi kanan atas.'
                    : 'Status Anda sedang Offline. Aktifkan tombol Online di atas untuk mulai menerima pesanan.',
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
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        MitraAvatar(
          photoUrl: _photoUrl,
          fullName: widget.user.fullName,
          size: 52,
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
              const SizedBox(height: 4),
              Wrap(
                spacing: 8,
                runSpacing: 4,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  MitraRatingBadge(
                    averageRating: _averageRating,
                    totalReviews: _totalReviews,
                  ),
                  Text(
                    areaLabel,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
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
            label: 'Orderan Selesai',
            value: '$_completedCount',
            icon: Icons.task_alt_rounded,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _KpiTile(
            label: 'Pendapatan Bulanan',
            value: AppFormatters.currency(_monthlyRevenue),
            icon: Icons.payments_outlined,
            highlight: _monthlyRevenue > 0,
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

  Widget _buildScheduleReminderBanner() {
    final latest = _unreadNotifications.first;
    final totalUnread = _unreadNotificationCount > _unreadNotifications.length
        ? _unreadNotificationCount
        : _unreadNotifications.length;
    final extraCount = totalUnread - 1;
    final hasOrder = latest.orderCode != null && latest.orderCode!.isNotEmpty;

    return Container(
      key: const ValueKey('mitra_schedule_reminder_banner'),
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: const Color(0xFFFFFBEB),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: AppColors.amberWarning.withValues(alpha: 0.45),
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.amberWarning.withValues(alpha: 0.08),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.alarm_rounded,
                size: 18,
                color: AppColors.amberWarning,
              ),
              const SizedBox(width: 7),
              Expanded(
                child: Wrap(
                  spacing: 6,
                  runSpacing: 4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      'PENGINGAT JADWAL',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.4,
                        color: AppColors.forestDeep,
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 7,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: AppColors.amberWarning.withValues(alpha: 0.35),
                        ),
                      ),
                      child: Text(
                        latest.typeLabel,
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          color: AppColors.forestDeep,
                        ),
                      ),
                    ),
                    if (extraCount > 0)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 7,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.amberWarning.withValues(alpha: 0.16),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          '+$extraCount lainnya',
                          style: AppTheme.mono(
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                            color: AppColors.charcoalSlate,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            latest.title,
            style: Theme.of(context).textTheme.labelLarge?.copyWith(
              fontWeight: FontWeight.w700,
              color: AppColors.charcoalSlate,
            ),
          ),
          if (latest.body.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(
              latest.body,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: AppColors.charcoalSlate,
                height: 1.4,
              ),
            ),
          ],
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.charcoalSlate,
                    backgroundColor: Colors.white,
                    side: BorderSide(
                      color: AppColors.amberWarning.withValues(alpha: 0.5),
                    ),
                    minimumSize: const Size.fromHeight(40),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  onPressed: _markingNotification
                      ? null
                      : () => _markReminderAsRead(latest, openOrder: false),
                  child: Text(
                    _markingNotification ? 'Memproses...' : 'Tandai Dibaca',
                    maxLines: 1,
                    softWrap: false,
                  ),
                ),
              ),
              if (hasOrder) ...[
                const SizedBox(width: 8),
                Expanded(
                  child: FilledButton.icon(
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.forestDeep,
                      foregroundColor: Colors.white,
                      minimumSize: const Size.fromHeight(40),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    onPressed: _markingNotification
                        ? null
                        : () => _markReminderAsRead(latest, openOrder: true),
                    icon: const Icon(Icons.arrow_forward_rounded, size: 16),
                    label: const Text(
                      'Buka Tugas',
                      maxLines: 1,
                      softWrap: false,
                    ),
                  ),
                ),
              ],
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
                            onPressed: () =>
                                _callCustomer(order.customerPhone),
                            icon: const Icon(Icons.call_outlined, size: 16),
                            label: const Text(
                              'Telepon',
                              maxLines: 1,
                              softWrap: false,
                            ),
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
                            label: const Text(
                              'Chat',
                              maxLines: 1,
                              softWrap: false,
                            ),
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
        builder: (_) => OrderDetailPage(
          orderCode: orderCode,
          orderService: widget.orderService,
        ),
      ),
    );
    if (mounted) _loadAll(silent: true);
  }
}

class _PendingOffersPromptCard extends StatelessWidget {
  final int pendingCount;
  final VoidCallback onOpenOffers;
  final VoidCallback onRefresh;

  const _PendingOffersPromptCard({
    required this.pendingCount,
    required this.onOpenOffers,
    required this.onRefresh,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: AppColors.emeraldActive.withValues(alpha: 0.45),
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.forestDeep.withValues(alpha: 0.06),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              color: AppColors.forestDeep,
              shape: BoxShape.circle,
              border: Border.all(
                color: AppColors.amberWarning.withValues(alpha: 0.55),
                width: 2,
              ),
            ),
            alignment: Alignment.center,
            child: const Icon(
              Icons.notifications_active_rounded,
              size: 26,
              color: Color(0xFFFDE68A),
            ),
          ),
          const SizedBox(height: 12),
          Text(
            'Ada $pendingCount tawaran pesanan menunggu respon Anda',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w700,
              color: AppColors.charcoalSlate,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Terima tawaran terlebih dahulu agar pesanan langsung masuk ke Tugas Aktif.',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodySmall,
          ),
          const SizedBox(height: 16),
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
              onPressed: onOpenOffers,
              icon: const Icon(Icons.notifications_active_outlined, size: 18),
              label: const Text(
                'Lihat Tawaran Masuk',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
          ),
          const SizedBox(height: 6),
          TextButton.icon(
            style: TextButton.styleFrom(
              foregroundColor: AppColors.mutedStone,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              minimumSize: Size.zero,
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
            onPressed: onRefresh,
            icon: const Icon(Icons.refresh_rounded, size: 15),
            label: const Text('Muat Ulang'),
          ),
        ],
      ),
    );
  }
}

class _KpiTile extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final bool highlight;

  const _KpiTile({
    required this.label,
    required this.value,
    required this.icon,
    this.highlight = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      decoration: BoxDecoration(
        color: highlight
            ? AppColors.mintTint.withValues(alpha: 0.55)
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
            size: 18,
            color: highlight ? AppColors.forestDeep : AppColors.emeraldActive,
          ),
          const SizedBox(height: 10),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              value,
              maxLines: 1,
              style: AppTheme.mono(
                fontSize: 18,
                color: AppColors.forestDeep,
              ),
            ),
          ),
          const SizedBox(height: 3),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ],
      ),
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
