import 'dart:async';

import 'package:core/core.dart';
import 'package:flutter/material.dart';

import '../../service/mitra_offer_service.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_theme.dart';

/// Membuka modal daftar Tawaran Pesanan Masuk dari tombol Tawaran di AppBar.
/// Mengembalikan kode pesanan (`orderCode`) jika Mitra menerima suatu tawaran,
/// atau `null` jika hanya melihat/menolak.
Future<String?> showIncomingOffersSheet(
  BuildContext context, {
  MitraOfferService? offerService,
  ValueChanged<int>? onOffersCountChanged,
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
        heightFactor: 0.84,
        child: IncomingOffersSheet(
          offerService: offerService,
          onOffersCountChanged: onOffersCountChanged,
          onDataChanged: onDataChanged,
        ),
      );
    },
  );
}

class IncomingOffersSheet extends StatefulWidget {
  final MitraOfferService? offerService;
  final ValueChanged<int>? onOffersCountChanged;
  final VoidCallback? onDataChanged;

  const IncomingOffersSheet({
    super.key,
    this.offerService,
    this.onOffersCountChanged,
    this.onDataChanged,
  });

  @override
  State<IncomingOffersSheet> createState() => _IncomingOffersSheetState();
}

class _IncomingOffersSheetState extends State<IncomingOffersSheet> {
  late final MitraOfferService _offerService;

  List<MitraOffer> _offers = [];
  bool _loading = true;
  String? _error;
  final Set<int> _processingOffers = {};
  Timer? _countdownTimer;

  @override
  void initState() {
    super.initState();
    _offerService = widget.offerService ?? MitraOfferService();
    _loadOffers();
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

  Future<void> _loadOffers({bool silent = false}) async {
    if (!silent) {
      setState(() {
        _loading = true;
        _error = null;
      });
    }

    try {
      final result = await _offerService.getOffers();
      if (!mounted) return;
      setState(() {
        _offers = result;
        _error = null;
      });
      widget.onOffersCountChanged?.call(result.length);
    } catch (error) {
      if (!mounted || silent) return;
      setState(
        () => _error = error is ApiException
            ? error.message
            : 'Gagal memuat penawaran pesanan masuk.',
      );
    } finally {
      if (mounted && !silent) setState(() => _loading = false);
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
        await _loadOffers(silent: true);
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
      await _loadOffers(silent: true);
      widget.onDataChanged?.call();
    } finally {
      if (mounted) setState(() => _processingOffers.remove(offer.attemptId));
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

  @override
  Widget build(BuildContext context) {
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
                      'Tawaran Pesanan Masuk',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      _offers.isEmpty
                          ? 'Menunggu pesanan baru yang sesuai keahlian Anda'
                          : '${_offers.length} tawaran aktif siap direspons',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: 'Muat Ulang Tawaran',
                onPressed: _loading ? null : () => _loadOffers(),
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
            onRefresh: () => _loadOffers(),
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
              children: [
                if (_loading && _offers.isEmpty)
                  const Padding(
                    padding: EdgeInsets.all(42),
                    child: Center(child: CircularProgressIndicator()),
                  )
                else if (_error != null && _offers.isEmpty)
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
                            onPressed: () => _loadOffers(),
                            child: const Text('Coba Lagi'),
                          ),
                        ],
                      ),
                    ),
                  )
                else if (_offers.isEmpty)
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
                            'Belum ada penawaran pesanan masuk saat ini.',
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
                            onPressed: () => _loadOffers(),
                            icon: const Icon(Icons.refresh_rounded, size: 16),
                            label: const Text('Muat Ulang'),
                          ),
                        ],
                      ),
                    ),
                  )
                else
                  ..._offers.map(_buildOfferCard),
              ],
            ),
          ),
        ),
      ],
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
