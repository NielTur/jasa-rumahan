import 'dart:async';

import 'package:core/core.dart';
import 'package:flutter/material.dart';

import '../../service/mitra_notification_service.dart';
import '../../service/mitra_offer_service.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_theme.dart';

/// Membuka pusat notifikasi terpadu (Tawaran Pesanan Masuk & Pengingat Jadwal)
/// dari ikon lonceng kanan atas AppBar atau kartu ajakan di Beranda Mitra.
/// Mengembalikan kode pesanan (`orderCode`) jika Mitra menerima suatu tawaran
/// atau membuka tugas dari pengingat jadwal; selain itu mengembalikan `null`.
Future<String?> showIncomingOffersSheet(
  BuildContext context, {
  MitraOfferService? offerService,
  MitraNotificationService? notificationService,
  ValueChanged<int>? onOffersCountChanged,
  ValueChanged<int>? onUnreadNotificationsChanged,
  VoidCallback? onDataChanged,
}) {
  return showModalBottomSheet<String?>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: AppColors.canvasCream,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (sheetContext) {
      return FractionallySizedBox(
        heightFactor: 0.86,
        child: IncomingOffersSheet(
          offerService: offerService,
          notificationService: notificationService,
          onOffersCountChanged: onOffersCountChanged,
          onUnreadNotificationsChanged: onUnreadNotificationsChanged,
          onDataChanged: onDataChanged,
        ),
      );
    },
  );
}

class IncomingOffersSheet extends StatefulWidget {
  final MitraOfferService? offerService;
  final MitraNotificationService? notificationService;
  final ValueChanged<int>? onOffersCountChanged;
  final ValueChanged<int>? onUnreadNotificationsChanged;
  final VoidCallback? onDataChanged;

  const IncomingOffersSheet({
    super.key,
    this.offerService,
    this.notificationService,
    this.onOffersCountChanged,
    this.onUnreadNotificationsChanged,
    this.onDataChanged,
  });

  @override
  State<IncomingOffersSheet> createState() => _IncomingOffersSheetState();
}

class _IncomingOffersSheetState extends State<IncomingOffersSheet> {
  late final MitraOfferService _offerService;
  late final MitraNotificationService _notificationService;

  List<MitraOffer> _offers = [];
  List<MitraNotification> _notifications = [];
  int _unreadCount = 0;

  bool _loading = true;
  bool _markingAllRead = false;
  String? _error;
  final Set<int> _processingOffers = {};
  final Set<int> _processingNotifications = {};
  Timer? _countdownTimer;

  @override
  void initState() {
    super.initState();
    _offerService = widget.offerService ?? MitraOfferService();
    _notificationService =
        widget.notificationService ?? MitraNotificationService();
    _loadAll();
    // F-9: Hitung mundur real-time di dalam modal, dihentikan saat modal ditutup.
    _countdownTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted && _offers.isNotEmpty) {
        setState(() {});
      }
    });
  }

  @override
  void dispose() {
    _countdownTimer?.cancel();
    super.dispose();
  }

  Future<void> _loadAll({bool silent = false}) async {
    if (!silent) {
      setState(() {
        _loading = true;
        _error = null;
      });
    }

    List<MitraOffer>? loadedOffers;
    String? offersError;
    MitraNotificationFeed? loadedFeed;
    String? notifError;

    await Future.wait([
      () async {
        try {
          loadedOffers = await _offerService.getOffers();
        } catch (error) {
          offersError = error is ApiException
              ? error.message
              : 'Gagal memuat penawaran pesanan masuk.';
        }
      }(),
      () async {
        try {
          loadedFeed = await _notificationService.getNotifications();
        } catch (error) {
          notifError = error is ApiException
              ? error.message
              : 'Gagal memuat pengingat jadwal.';
        }
      }(),
    ]);

    if (!mounted) return;

    setState(() {
      if (loadedOffers != null) {
        _offers = loadedOffers!;
      }
      if (loadedFeed != null) {
        _notifications = loadedFeed!.items;
        _unreadCount = loadedFeed!.unreadCount;
      }
      if (loadedOffers == null && loadedFeed == null) {
        if (!silent) {
          _error = offersError ?? notifError ?? 'Gagal memuat notifikasi.';
        }
      } else {
        _error = null;
      }
      if (!silent) {
        _loading = false;
      }
    });

    if (loadedOffers != null) {
      widget.onOffersCountChanged?.call(loadedOffers!.length);
    }
    if (loadedFeed != null) {
      widget.onUnreadNotificationsChanged?.call(loadedFeed!.unreadCount);
    }
  }

  Future<void> _handleOffer(MitraOffer offer, {required bool accept}) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(accept ? 'Terima Penawaran?' : 'Tolak Penawaran?'),
        content: Text(
          accept
              ? 'Terima pesanan ${offer.serviceName} (${offer.propertySizeName}) senilai ${AppFormatters.currency(offer.totalPrice)}?'
              : 'Yakin ingin melewatkan tawaran ${offer.serviceName}?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            style: accept
                ? FilledButton.styleFrom(backgroundColor: AppColors.forestDeep)
                : FilledButton.styleFrom(
                    backgroundColor: AppColors.coralDanger,
                  ),
            onPressed: () => Navigator.pop(dialogContext, true),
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

        final remaining = _offers
            .where((item) => item.attemptId != offer.attemptId)
            .length;
        widget.onOffersCountChanged?.call(remaining);
        widget.onDataChanged?.call();

        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            SnackBar(
              content: Text('Pesanan #${order.orderCode} berhasil diterima!'),
            ),
          );
        Navigator.pop(context, order.orderCode);
      } else {
        await _offerService.rejectOffer(offer.attemptId);
        if (!mounted) return;

        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(const SnackBar(content: Text('Penawaran dilewatkan.')));
        await _loadAll(silent: true);
        widget.onDataChanged?.call();
      }
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(
              error is ApiException ? error.message : 'Tindakan gagal diproses.',
            ),
            backgroundColor: AppColors.coralDanger,
          ),
        );
      await _loadAll(silent: true);
      widget.onDataChanged?.call();
    } finally {
      if (mounted) setState(() => _processingOffers.remove(offer.attemptId));
    }
  }

  Future<void> _handleNotificationTap(
    MitraNotification item, {
    bool openOrder = true,
  }) async {
    if (_processingNotifications.contains(item.id)) return;

    if (!item.isRead) {
      setState(() => _processingNotifications.add(item.id));
      try {
        final updatedUnread = await _notificationService.markAsRead(item.id);
        if (!mounted) return;

        final now = DateTime.now();
        setState(() {
          _notifications = _notifications
              .map(
                (entry) => entry.id == item.id
                    ? entry.copyWith(isRead: true, readAt: now)
                    : entry,
              )
              .toList();
          _unreadCount = updatedUnread;
        });
        widget.onUnreadNotificationsChanged?.call(updatedUnread);
        widget.onDataChanged?.call();
      } catch (error) {
        if (!mounted) return;
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            SnackBar(
              content: Text(
                error is ApiException
                    ? error.message
                    : 'Gagal menandai pengingat sebagai dibaca.',
              ),
              backgroundColor: AppColors.coralDanger,
            ),
          );
        return;
      } finally {
        if (mounted) {
          setState(() => _processingNotifications.remove(item.id));
        }
      }
    }

    if (!mounted) return;
    if (openOrder && item.orderCode != null && item.orderCode!.isNotEmpty) {
      Navigator.pop(context, item.orderCode);
    }
  }

  Future<void> _markAllAsRead() async {
    if (_markingAllRead || _unreadCount == 0) return;
    setState(() => _markingAllRead = true);

    try {
      await _notificationService.markAllAsRead();
      if (!mounted) return;

      final now = DateTime.now();
      setState(() {
        _notifications = _notifications
            .map((entry) => entry.copyWith(isRead: true, readAt: now))
            .toList();
        _unreadCount = 0;
      });
      widget.onUnreadNotificationsChanged?.call(0);
      widget.onDataChanged?.call();

      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(
            content: Text('Semua pengingat jadwal ditandai sudah dibaca.'),
          ),
        );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(
              error is ApiException
                  ? error.message
                  : 'Gagal menandai semua pengingat.',
            ),
            backgroundColor: AppColors.coralDanger,
          ),
        );
    } finally {
      if (mounted) setState(() => _markingAllRead = false);
    }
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

  String _headerSubtitle() {
    if (_offers.isNotEmpty && _unreadCount > 0) {
      return '${_offers.length} tawaran aktif · $_unreadCount pengingat belum dibaca';
    }
    if (_offers.isNotEmpty) {
      return '${_offers.length} tawaran aktif siap direspons';
    }
    if (_unreadCount > 0) {
      return '$_unreadCount pengingat jadwal belum dibaca';
    }
    if (_notifications.isNotEmpty) {
      return 'Semua pengingat jadwal sudah dibaca';
    }
    return 'Menunggu tawaran atau pengingat jadwal baru';
  }

  @override
  Widget build(BuildContext context) {
    final isCompletelyEmpty = _offers.isEmpty && _notifications.isEmpty;

    return Column(
      children: [
        const SizedBox(height: 10),
        Container(
          width: 42,
          height: 4,
          decoration: BoxDecoration(
            color: AppColors.borderHairline,
            borderRadius: BorderRadius.circular(4),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 12, 10),
          child: Row(
            children: [
              const Icon(
                Icons.notifications_active_outlined,
                color: AppColors.forestDeep,
                size: 22,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Tawaran & Pengingat',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      _headerSubtitle(),
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: 'Muat Ulang',
                onPressed: _loading ? null : () => _loadAll(),
                icon: const Icon(Icons.refresh_rounded),
              ),
              IconButton(
                tooltip: 'Tutup',
                onPressed: () => Navigator.pop(context),
                icon: const Icon(Icons.close_rounded),
              ),
            ],
          ),
        ),
        const Divider(height: 1, color: AppColors.borderHairline),
        Expanded(
          child: RefreshIndicator(
            onRefresh: () => _loadAll(),
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
              children: [
                if (_loading && isCompletelyEmpty)
                  const Padding(
                    padding: EdgeInsets.all(42),
                    child: Center(child: CircularProgressIndicator()),
                  )
                else if (_error != null && isCompletelyEmpty)
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(22),
                      child: Column(
                        children: [
                          const Icon(
                            Icons.cloud_off_outlined,
                            size: 38,
                            color: AppColors.mutedStone,
                          ),
                          const SizedBox(height: 10),
                          Text(_error!, textAlign: TextAlign.center),
                          const SizedBox(height: 12),
                          OutlinedButton(
                            onPressed: () => _loadAll(),
                            child: const Text('Coba Lagi'),
                          ),
                        ],
                      ),
                    ),
                  )
                else if (isCompletelyEmpty)
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        children: [
                          const Icon(
                            Icons.inbox_outlined,
                            size: 40,
                            color: AppColors.mutedStone,
                          ),
                          const SizedBox(height: 10),
                          Text(
                            'Belum ada tawaran atau pengingat jadwal saat ini.',
                            textAlign: TextAlign.center,
                            style: Theme.of(context).textTheme.bodyMedium,
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Pastikan status Anda Online dan sudah memilih minimal 1 layanan jasa.',
                            textAlign: TextAlign.center,
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                          const SizedBox(height: 14),
                          OutlinedButton.icon(
                            onPressed: () => _loadAll(),
                            icon: const Icon(Icons.refresh_rounded, size: 16),
                            label: const Text('Muat Ulang'),
                          ),
                        ],
                      ),
                    ),
                  )
                else ...[
                  if (_offers.isNotEmpty) ...[
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Tawaran Pesanan Masuk',
                          style: Theme.of(context).textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                            color: AppColors.charcoalSlate,
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.mintTint,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            '${_offers.length} Aktif',
                            style: AppTheme.mono(
                              fontSize: 10.5,
                              color: AppColors.forestDeep,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    ..._offers.map(_buildOfferCard),
                  ],
                  if (_notifications.isNotEmpty) ...[
                    if (_offers.isNotEmpty) const SizedBox(height: 8),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Pengingat Jadwal',
                          style: Theme.of(context).textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                            color: AppColors.charcoalSlate,
                          ),
                        ),
                        if (_unreadCount > 0)
                          TextButton(
                            style: TextButton.styleFrom(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 4,
                              ),
                              minimumSize: Size.zero,
                              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                            ),
                            onPressed: _markingAllRead ? null : _markAllAsRead,
                            child: Text(
                              _markingAllRead
                                  ? 'Memproses...'
                                  : 'Tandai Semua Dibaca',
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: AppColors.forestDeep,
                              ),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    ..._notifications.map(_buildNotificationCard),
                  ],
                ],
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildNotificationCard(MitraNotification item) {
    final isBusy = _processingNotifications.contains(item.id);
    final isUnread = !item.isRead;
    final hasOrder = item.orderCode != null && item.orderCode!.isNotEmpty;
    final timestamp = item.createdAt ?? item.scheduledAt;

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      color: isUnread ? const Color(0xFFFFFBEB) : Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(
          color: isUnread
              ? AppColors.amberWarning.withValues(alpha: 0.45)
              : AppColors.borderHairline,
        ),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: isBusy ? null : () => _handleNotificationTap(item),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: isUnread
                      ? AppColors.amberWarning.withValues(alpha: 0.16)
                      : AppColors.surfaceSand,
                  borderRadius: BorderRadius.circular(12),
                ),
                alignment: Alignment.center,
                child: Icon(
                  Icons.alarm_rounded,
                  size: 20,
                  color: isUnread
                      ? AppColors.amberWarning
                      : AppColors.mutedStone,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: 6,
                      runSpacing: 4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: item.triggeredBy == 'admin'
                                ? AppColors.mintTint
                                : AppColors.surfaceSand,
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            item.typeLabel,
                            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w700,
                              color: AppColors.forestDeep,
                            ),
                          ),
                        ),
                        if (isUnread)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 7,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.coralDanger,
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: const Text(
                              'Baru',
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w700,
                                color: Colors.white,
                              ),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      item.title,
                      style: Theme.of(context).textTheme.labelLarge?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: AppColors.charcoalSlate,
                      ),
                    ),
                    if (item.body.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(
                        item.body,
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: AppColors.charcoalSlate,
                          height: 1.4,
                        ),
                      ),
                    ],
                    if (timestamp != null) ...[
                      const SizedBox(height: 6),
                      Text(
                        '${AppFormatters.dateTime(timestamp)} WIB',
                        style: AppTheme.mono(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w500,
                          color: AppColors.mutedStone,
                        ),
                      ),
                    ],
                    if (hasOrder || isUnread) ...[
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 8,
                        runSpacing: 6,
                        children: [
                          if (hasOrder)
                            FilledButton.tonalIcon(
                              style: FilledButton.styleFrom(
                                backgroundColor: AppColors.mintTint,
                                foregroundColor: AppColors.forestDeep,
                                minimumSize: const Size(0, 34),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 6,
                                ),
                                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(10),
                                ),
                              ),
                              onPressed: isBusy
                                  ? null
                                  : () => _handleNotificationTap(
                                      item,
                                      openOrder: true,
                                    ),
                              icon: const Icon(
                                Icons.arrow_forward_rounded,
                                size: 15,
                              ),
                              label: const Text(
                                'Buka Tugas',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          if (isUnread)
                            OutlinedButton(
                              style: OutlinedButton.styleFrom(
                                foregroundColor: AppColors.charcoalSlate,
                                side: const BorderSide(
                                  color: AppColors.borderHairline,
                                ),
                                minimumSize: const Size(0, 34),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 6,
                                ),
                                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(10),
                                ),
                              ),
                              onPressed: isBusy
                                  ? null
                                  : () => _handleNotificationTap(
                                      item,
                                      openOrder: false,
                                    ),
                              child: Text(
                                isBusy ? '...' : 'Tandai Dibaca',
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildOfferCard(MitraOffer offer) {
    final isBusy = _processingOffers.contains(offer.attemptId);

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.forestDeep,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: AppColors.forestDeep.withValues(alpha: 0.16),
            blurRadius: 14,
            offset: const Offset(0, 5),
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
                size: 16,
                color: Color(0xFFFDE68A),
              ),
              const SizedBox(width: 7),
              Expanded(
                child: Text(
                  'Tawaran #${offer.attemptNumber} · Sudah Dibayar Lunas',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: AppColors.mintTint,
                    fontWeight: FontWeight.w700,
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
          if (offer.serviceNames.length > 1) ...[
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
              decoration: BoxDecoration(
                color: AppColors.sageFresh.withValues(alpha: 0.24),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                '${offer.serviceNames.length} layanan sekaligus',
                style: AppTheme.mono(
                  fontSize: 10,
                  color: AppColors.mintTint,
                ),
              ),
            ),
            const SizedBox(height: 8),
            ...offer.serviceNames.map(
              (name) => Padding(
                padding: const EdgeInsets.only(bottom: 3),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Padding(
                      padding: EdgeInsets.only(top: 6),
                      child: Icon(
                        Icons.circle,
                        size: 5,
                        color: AppColors.mintTint,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        name,
                        style: Theme.of(context).textTheme.titleSmall?.copyWith(
                          color: Colors.white,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ] else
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
            offer.propertySizeName,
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
}
