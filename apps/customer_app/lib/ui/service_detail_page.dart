import 'package:flutter/material.dart';
import 'package:core/core.dart';

import '../service/catalog_service.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import 'booking_page.dart';
import 'widgets/service_visuals.dart';

class ServiceDetailPage extends StatefulWidget {
  final ServiceItem service;
  final CatalogService? catalogService;

  const ServiceDetailPage({
    super.key,
    required this.service,
    this.catalogService,
  });

  @override
  State<ServiceDetailPage> createState() => _ServiceDetailPageState();
}

class _ServiceDetailPageState extends State<ServiceDetailPage> {
  late final CatalogService _catalogService;
  late Future<ServiceDetail> _detailFuture;

  @override
  void initState() {
    super.initState();
    _catalogService = widget.catalogService ?? CatalogService();
    _loadDetail();
  }

  void _loadDetail() {
    _detailFuture = _catalogService.getServiceDetail(widget.service.id);
  }

  void _retry() {
    setState(_loadDetail);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.canvasCream,
      appBar: AppBar(title: const Text('Detail Layanan')),
      body: FutureBuilder<ServiceDetail>(
        future: _detailFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snapshot.hasError) {
            final message = snapshot.error is ApiException
                ? (snapshot.error as ApiException).message
                : 'Terjadi kesalahan saat memuat detail layanan.';

            return _MessageState(
              icon: Icons.wifi_off_outlined,
              message: message,
              actionLabel: 'Coba lagi',
              onAction: _retry,
            );
          }

          final detail = snapshot.data;

          if (detail == null) {
            return const _MessageState(
              icon: Icons.info_outline,
              message: 'Detail layanan belum tersedia.',
            );
          }

          return Column(
            children: [
              Expanded(child: _buildDetail(detail)),
              _buildBookingButton(detail),
            ],
          );
        },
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
            onPressed: canBook
                ? () async {
                    final result = await Navigator.push<OrderResult>(
                      context,
                      MaterialPageRoute(
                        builder: (_) => BookingPage(detail: detail),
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
    final asset = ServiceVisuals.assetForServiceName(detail.serviceName);
    final icon = ServiceVisuals.iconForServiceName(detail.serviceName);

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
      children: [
        // Ilustrasi visual utama layanan (Revisi Dosen #1: minim teks, kaya visual)
        Stack(
          children: [
            AppIllustration(
              assetPath: asset,
              fallbackIcon: icon,
              width: double.infinity,
              height: 190,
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
          detail.serviceName,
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
        Text(
          'Tarif Ukuran Properti',
          style: Theme.of(context).textTheme.titleMedium,
        ),
        const SizedBox(height: 10),
        if (detail.prices.isEmpty)
          const _InlineNotice(message: 'Tarif layanan ini belum tersedia.'),
        ...detail.prices.map(_buildPriceGroup),
        if (detail.addons.isNotEmpty) ...[
          const SizedBox(height: 18),
          Text(
            'Layanan Tambahan Opsional',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 10),
          ...detail.addons.map(_buildAddon),
        ],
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

  Widget _buildAddon(ServiceAddon addon) {
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        child: Row(
          children: [
            Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                color: AppColors.mintTint,
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(
                Icons.add_rounded,
                color: AppColors.forestDeep,
                size: 18,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                addon.addonName,
                style: Theme.of(context).textTheme.labelLarge,
              ),
            ),
            Text(
              '+${AppFormatters.currency(addon.price)}',
              style: AppTheme.mono(fontSize: 13, color: AppColors.forestDeep),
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
