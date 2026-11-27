import 'dart:async';

import 'package:core/core.dart';
import 'package:flutter/material.dart';

import '../service/mitra_offer_service.dart';
import '../service/mitra_services_service.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import 'order_detail_page.dart';

class OffersPage extends StatefulWidget {
  final int refreshTick;
  final bool isActive;
  final VoidCallback? onOfferAccepted;
  final VoidCallback? onOpenServicesTab;

  const OffersPage({
    super.key,
    this.refreshTick = 0,
    this.isActive = true,
    this.onOfferAccepted,
    this.onOpenServicesTab,
  });

  @override
  State<OffersPage> createState() => _OffersPageState();
}

class _OffersPageState extends State<OffersPage> {
  final _service = MitraOfferService();
  final _servicesService = MitraServicesService();
  List<MitraOffer> _offers = [];
  List<String> _activeServiceNames = [];
  Timer? _pollTimer;
  bool _loading = true;
  final Set<int> _processing = {};
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadOffers();
    _loadSelectedServices();
    // F-9: Polling otomatis 6 detik hanya saat tab aktif.
    _pollTimer = Timer.periodic(
      const Duration(seconds: 6),
      (_) {
        if (widget.isActive) {
          _loadOffers(silent: true);
        }
      },
    );
  }

  @override
  void didUpdateWidget(covariant OffersPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isActive && oldWidget.refreshTick != widget.refreshTick) {
      _loadOffers(silent: true);
      _loadSelectedServices();
    }
  }

  Future<void> _loadSelectedServices() async {
    try {
      final list = await _servicesService.getServices();
      if (!mounted) return;
      setState(() {
        _activeServiceNames = list
            .where((item) => item.selected)
            .map((item) => item.serviceName)
            .toList();
      });
    } catch (_) {}
  }

  @override
  void dispose() {
    _pollTimer?.cancel();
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
      final result = await _service.getOffers();
      if (!mounted) return;
      setState(() {
        _offers = result;
        _error = null;
      });
    } catch (error) {
      if (!mounted || silent) return;
      setState(
        () => _error = error is ApiException
            ? error.message
            : 'Gagal memuat penawaran.',
      );
    } finally {
      if (mounted && !silent) setState(() => _loading = false);
    }
  }

  Future<void> _handleOffer(MitraOffer offer, {required bool accept}) async {
    final action = accept ? 'menerima' : 'menolak';
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('${accept ? 'Terima' : 'Tolak'} Penawaran?'),
        content: Text(
          'Yakin ingin $action tawaran ${offer.serviceName}?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            style: accept
                ? null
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

    setState(() => _processing.add(offer.attemptId));
    try {
      if (accept) {
        final order = await _service.acceptOffer(offer.attemptId);
        if (!mounted) return;

        await _loadOffers(silent: true);
        if (!mounted) return;

        widget.onOfferAccepted?.call();
        await Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => OrderDetailPage(orderCode: order.orderCode),
          ),
        );
      } else {
        await _service.rejectOffer(offer.attemptId);
        if (!mounted) return;
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('Penawaran dilewatkan.')));
        await _loadOffers(silent: true);
      }
    } catch (error) {
      if (!mounted) return;
      final message = error is ApiException
          ? error.message
          : 'Tindakan gagal diproses.';
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(message), backgroundColor: AppColors.error),
      );
      await _loadOffers(silent: true);
    } finally {
      if (mounted) setState(() => _processing.remove(offer.attemptId));
    }
  }

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      onRefresh: _loadOffers,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
        children: [
          Text(
            'Tawaran Siap Diambil',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 4),
          Text(
            'Semua tawaran sudah dibayar lunas oleh customer.',
            style: Theme.of(context).textTheme.bodySmall,
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: AppColors.mintTint.withValues(alpha: 0.45),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.borderHairline),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.handyman_outlined,
                  size: 18,
                  color: AppColors.forestDeep,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    _activeServiceNames.isEmpty
                        ? 'Belum ada layanan dipilih. Pilih layanan agar menerima tawaran.'
                        : 'Layanan aktif Anda (${_activeServiceNames.length}): ${_activeServiceNames.join(', ')}',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: AppColors.charcoalSlate,
                    ),
                  ),
                ),
                if (widget.onOpenServicesTab != null)
                  TextButton(
                    onPressed: widget.onOpenServicesTab,
                    child: const Text('Ubah'),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          if (_loading && _offers.isEmpty)
            const Center(
              child: Padding(
                padding: EdgeInsets.all(36),
                child: CircularProgressIndicator(),
              ),
            ),
          if (_error != null && _offers.isEmpty)
            _MessageCard(message: _error!, action: _loadOffers),
          if (!_loading && _error == null && _offers.isEmpty)
            _MessageCard(
              message: 'Belum ada penawaran masuk saat ini.',
              action: _loadOffers,
              actionLabel: 'Muat Ulang Tawaran',
            ),
          ..._offers.map(
            (offer) => Card(
              margin: const EdgeInsets.only(bottom: 12),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.mintTint,
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            'LUNAS · SIAP KERJA',
                            style: AppTheme.mono(
                              fontSize: 10,
                              color: AppColors.forestDeep,
                            ),
                          ),
                        ),
                        const Spacer(),
                        Text(
                          AppFormatters.currency(offer.totalPrice),
                          style: AppTheme.mono(
                            fontSize: 16,
                            color: AppColors.forestDeep,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Text(
                      offer.serviceName,
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      offer.scheduledAt != null
                          ? '${offer.propertySizeName} · ${AppFormatters.dateTime(offer.scheduledAt!)} WIB · ± ${offer.durationMinutes} mnt'
                          : '${offer.propertySizeName} · ± ${offer.durationMinutes} mnt',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                    if (offer.expiresAt != null) ...[
                      const SizedBox(height: 6),
                      Text(
                        'Batas respons: ${AppFormatters.time(offer.expiresAt!)} WIB',
                        style: AppTheme.mono(
                          fontSize: 11,
                          color: AppColors.amberWarning,
                        ),
                      ),
                    ],
                    if (offer.addons.isNotEmpty) ...[
                      const SizedBox(height: 10),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.surfaceSand.withValues(alpha: 0.6),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          'Add-on: ${offer.addons.map((a) => '${a.name} x${a.quantity}').join(', ')}',
                          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: AppColors.charcoalSlate,
                          ),
                        ),
                      ),
                    ],
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton(
                            onPressed: _processing.contains(offer.attemptId)
                                ? null
                                : () => _handleOffer(offer, accept: false),
                            child: const Text('Lewati'),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          flex: 2,
                          child: FilledButton(
                            style: FilledButton.styleFrom(
                              backgroundColor: AppColors.forestDeep,
                              minimumSize: const Size.fromHeight(48),
                            ),
                            onPressed: _processing.contains(offer.attemptId)
                                ? null
                                : () => _handleOffer(offer, accept: true),
                            child: _processing.contains(offer.attemptId)
                                ? const SizedBox(
                                    width: 18,
                                    height: 18,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: Colors.white,
                                    ),
                                  )
                                : const Text('Terima Pekerjaan'),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _MessageCard extends StatelessWidget {
  final String message;
  final VoidCallback? action;
  final String actionLabel;

  const _MessageCard({
    required this.message,
    this.action,
    this.actionLabel = 'Coba lagi',
  });

  @override
  Widget build(BuildContext context) => Card(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        children: [
          const Icon(
            Icons.inbox_outlined,
            size: 38,
            color: AppColors.mutedStone,
          ),
          const SizedBox(height: 10),
          Text(
            message,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodySmall,
          ),
          if (action != null) ...[
            const SizedBox(height: 8),
            OutlinedButton.icon(
              onPressed: action,
              icon: const Icon(Icons.refresh_rounded, size: 16),
              label: Text(actionLabel),
            ),
          ],
        ],
      ),
    ),
  );
}
