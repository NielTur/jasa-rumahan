import 'package:flutter/material.dart';
import 'package:core/core.dart';

import '../service/catalog_service.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import 'booking_page.dart';
import 'widgets/service_visuals.dart';

class ServiceDetailPage extends StatefulWidget {
  final ServiceItem service;
  final String? categoryName;
  final List<ServiceItem> categoryServices;
  final CatalogService? catalogService;

  const ServiceDetailPage({
    super.key,
    required this.service,
    this.categoryName,
    this.categoryServices = const [],
    this.catalogService,
  });

  @override
  State<ServiceDetailPage> createState() => _ServiceDetailPageState();
}

class _ServiceDetailPageState extends State<ServiceDetailPage> {
  late final CatalogService _catalogService;
  List<ServiceItem> _availableServices = [];

  ServiceDetail? _primaryDetail;
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _catalogService = widget.catalogService ?? CatalogService();
    _availableServices = widget.categoryServices.isNotEmpty
        ? List<ServiceItem>.from(widget.categoryServices)
        : [widget.service];
    _initialize();
  }

  Future<void> _initialize() async {
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      if (widget.categoryServices.isEmpty && widget.service.categoryId > 0) {
        final siblings = await _catalogService.getServices(
          categoryId: widget.service.categoryId,
        );
        if (siblings.isNotEmpty) {
          _availableServices = siblings;
        }
      }

      final detail = await _catalogService.getServiceDetail(widget.service.id);
      if (!mounted) return;

      setState(() {
        _primaryDetail = detail;
        _loading = false;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.message;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _error = 'Terjadi kesalahan saat memuat detail layanan.';
        _loading = false;
      });
    }
  }

  int? _startingPriceFor(ServiceItem item, ServiceDetail primaryDetail) {
    if (item.startingPrice != null && item.startingPrice! > 0) {
      return item.startingPrice;
    }
    if (item.id == primaryDetail.id) {
      int? minPrice;
      for (final group in primaryDetail.prices) {
        for (final size in group.sizes) {
          if (minPrice == null || size.price < minPrice) {
            minPrice = size.price;
          }
        }
      }
      return minPrice;
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final title = widget.categoryName?.trim().isNotEmpty == true
        ? widget.categoryName!
        : 'Detail Layanan';

    return Scaffold(
      backgroundColor: AppColors.canvasCream,
      appBar: AppBar(title: Text(title)),
      body: _loading && _primaryDetail == null
          ? const Center(child: CircularProgressIndicator())
          : _error != null && _primaryDetail == null
          ? _MessageState(
              icon: Icons.wifi_off_outlined,
              message: _error!,
              actionLabel: 'Coba lagi',
              onAction: _initialize,
            )
          : _primaryDetail == null
          ? const _MessageState(
              icon: Icons.info_outline,
              message: 'Detail layanan belum tersedia.',
            )
          : Column(
              children: [
                Expanded(child: _buildDetail(_primaryDetail!)),
                _buildBookingButton(_primaryDetail!),
              ],
            ),
    );
  }

  Widget _buildBookingButton(ServiceDetail detail) {
    final canBook = detail.prices.any((group) => group.sizes.isNotEmpty);

    return SafeArea(
      top: false,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
        decoration: const BoxDecoration(
          color: Colors.white,
          border: Border(top: BorderSide(color: AppColors.borderHairline)),
        ),
        child: SizedBox(
          height: 52,
          child: FilledButton.icon(
            onPressed: (canBook && !_loading)
                ? () async {
                    final result = await Navigator.push<OrderResult>(
                      context,
                      MaterialPageRoute(
                        builder: (_) => BookingPage(
                          detail: detail,
                          categoryName: widget.categoryName,
                          categoryServices: _availableServices,
                          catalogService: _catalogService,
                        ),
                      ),
                    );

                    if (!mounted) return;

                    if (result != null) {
                      Navigator.pop(context, result);
                    }
                  }
                : null,
            icon: const Icon(Icons.calendar_today_outlined, size: 18),
            label: Text(canBook ? 'Pilih Jadwal & Pesan' : 'Belum Tersedia'),
          ),
        ),
      ),
    );
  }

  Widget _buildDetail(ServiceDetail detail) {
    final visualTarget = widget.categoryName ?? detail.serviceName;
    final asset = ServiceVisuals.assetForServiceName(visualTarget);
    final icon = ServiceVisuals.iconForServiceName(visualTarget);

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
      children: [
        Stack(
          children: [
            AppIllustration(
              assetPath: asset,
              fallbackIcon: icon,
              width: double.infinity,
              height: 185,
              borderRadius: BorderRadius.circular(20),
            ),
            if (detail.durationMinutes > 0)
              Positioned(
                right: 12,
                bottom: 12,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.94),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    '± ${detail.durationMinutes} menit',
                    style: AppTheme.mono(
                      fontSize: 12,
                      color: AppColors.forestDeep,
                    ),
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 18),
        Text(
          widget.categoryName?.trim().isNotEmpty == true
              ? widget.categoryName!
              : detail.serviceName,
          style: Theme.of(context).textTheme.headlineMedium,
        ),
        if (detail.description?.trim().isNotEmpty == true) ...[
          const SizedBox(height: 6),
          Text(
            detail.description!.trim(),
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: AppColors.mutedStone,
            ),
          ),
        ],
        const SizedBox(height: 22),
        // Revisi CustAPP #1: Daftar layanan jasa informatif (kiri nama jasa, kanan harga mulai).
        Text(
          'Daftar Layanan Jasa',
          style: Theme.of(context).textTheme.titleMedium,
        ),
        const SizedBox(height: 4),
        Text(
          'Pilihan jenis layanan dapat ditentukan pada halaman Checkout Pesanan.',
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
            color: AppColors.mutedStone,
          ),
        ),
        const SizedBox(height: 10),
        Card(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
            child: Column(
              children: _availableServices.asMap().entries.map((entry) {
                final idx = entry.key;
                final item = entry.value;
                final price = _startingPriceFor(item, detail);

                return Column(
                  children: [
                    if (idx > 0) const Divider(height: 1),
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  item.serviceName,
                                  style: Theme.of(context).textTheme.labelLarge,
                                ),
                                if (item.description != null &&
                                    item.description!.trim().isNotEmpty) ...[
                                  const SizedBox(height: 2),
                                  Text(
                                    item.description!.trim(),
                                    style: Theme.of(context).textTheme.bodySmall
                                        ?.copyWith(color: AppColors.mutedStone),
                                  ),
                                ],
                              ],
                            ),
                          ),
                          const SizedBox(width: 12),
                          Text(
                            price != null
                                ? 'Mulai ${AppFormatters.currency(price)}'
                                : 'Lihat di checkout',
                            style: AppTheme.mono(
                              fontSize: 13,
                              color: AppColors.forestDeep,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                );
              }).toList(),
            ),
          ),
        ),
        const SizedBox(height: 18),
        Text(
          'Tarif Ukuran Properti (${detail.serviceName})',
          style: Theme.of(context).textTheme.titleMedium,
        ),
        const SizedBox(height: 10),
        if (detail.prices.isEmpty)
          const _InlineNotice(message: 'Tarif layanan ini belum tersedia.'),
        ...detail.prices.map(_buildPriceGroup),
      ],
    );
  }

  Widget _buildPriceGroup(ServicePriceGroup group) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              group.typeName,
              style: Theme.of(context).textTheme.labelLarge?.copyWith(
                color: AppColors.forestDeep,
              ),
            ),
            const SizedBox(height: 6),
            ...group.sizes.map(
              (size) => Padding(
                padding: const EdgeInsets.only(top: 10),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        size.minArea != null || size.maxArea != null
                            ? '${size.sizeName} · ${_areaLabel(size.minArea, size.maxArea)}'
                            : size.sizeName,
                        style: Theme.of(context).textTheme.bodyMedium,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Text(
                      AppFormatters.currency(size.price),
                      style: AppTheme.mono(
                        fontSize: 14,
                        color: AppColors.charcoalSlate,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _areaLabel(num? minArea, num? maxArea) {
    if (minArea != null && maxArea != null) {
      return '${_areaNumber(minArea)}–${_areaNumber(maxArea)} m²';
    }
    if (minArea != null) {
      return '≥ ${_areaNumber(minArea)} m²';
    }
    return '≤ ${_areaNumber(maxArea!)} m²';
  }

  String _areaNumber(num value) {
    return value == value.roundToDouble()
        ? value.toInt().toString()
        : value.toString();
  }
}

class _InlineNotice extends StatelessWidget {
  final String message;

  const _InlineNotice({required this.message});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surfaceSand,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(message, style: Theme.of(context).textTheme.bodySmall),
    );
  }
}

class _MessageState extends StatelessWidget {
  final IconData icon;
  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;

  const _MessageState({
    required this.icon,
    required this.message,
    this.actionLabel,
    this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 42, color: AppColors.mutedStone),
            const SizedBox(height: 14),
            Text(
              message,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: AppColors.mutedStone,
              ),
            ),
            if (actionLabel != null && onAction != null) ...[
              const SizedBox(height: 14),
              OutlinedButton(onPressed: onAction, child: Text(actionLabel!)),
            ],
          ],
        ),
      ),
    );
  }
}
