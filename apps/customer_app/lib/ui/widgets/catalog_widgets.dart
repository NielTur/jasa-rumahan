import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show ScrollDirection;
import 'package:core/core.dart';

import '../../service/catalog_service.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_theme.dart';
import '../booking_page.dart';
import 'service_visuals.dart';

class PromoBannerData {
  final String tag;
  final String title;
  final String subtitle;
  final String assetPath;
  final String keyword;

  const PromoBannerData({
    required this.tag,
    required this.title,
    required this.subtitle,
    required this.assetPath,
    required this.keyword,
  });
}

/// Carousel Promo di Beranda (Revisi Dosen #1 & #4: visual foto/ilustrasi + promo beranda).
class PromoSection extends StatefulWidget {
  final List<ServiceItem> services;
  final ValueChanged<ServiceItem>? onSelectService;

  const PromoSection({
    super.key,
    required this.services,
    this.onSelectService,
  });

  @override
  State<PromoSection> createState() => _PromoSectionState();
}

class _PromoSectionState extends State<PromoSection> {
  final PageController _controller = PageController(viewportFraction: 0.90);
  int _activeIndex = 0;
  Timer? _autoSlideTimer;
  bool _isUserInteracting = false;

  static const List<PromoBannerData> _promos = [
    PromoBannerData(
      tag: 'PROMO MINGGU INI',
      title: 'Paket Bersih-Bersih Rumah',
      subtitle: 'Pilih layanan bersih rumah sesuai kebutuhan · Mulai Rp 65.000',
      assetPath: ServiceVisuals.promoCleaning,
      keyword: 'bersih',
    ),
    PromoBannerData(
      tag: 'HEMAT RAWAT HALAMAN',
      title: 'Taman Rapi & Rumput Segar',
      subtitle: 'Potong rumput & rapikan pohon oleh mitra terverifikasi',
      assetPath: ServiceVisuals.promoGarden,
      keyword: 'rumput',
    ),
  ];

  @override
  void initState() {
    super.initState();
    _startAutoSlide();
  }

  @override
  void dispose() {
    _autoSlideTimer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  void _startAutoSlide() {
    _autoSlideTimer?.cancel();
    if (_promos.length <= 1) return;

    _autoSlideTimer = Timer.periodic(const Duration(seconds: 5), (_) {
      if (!mounted || _isUserInteracting || !_controller.hasClients) return;
      final nextIndex = (_activeIndex + 1) % _promos.length;
      _controller.animateToPage(
        nextIndex,
        duration: const Duration(milliseconds: 420),
        curve: Curves.easeOutCubic,
      );
    });
  }

  void _pauseAutoSlide() {
    _isUserInteracting = true;
    _autoSlideTimer?.cancel();
  }

  void _resumeAutoSlide() {
    _isUserInteracting = false;
    _startAutoSlide();
  }

  void _goToPage(int index) {
    if (!_controller.hasClients) return;
    _startAutoSlide();
    _controller.animateToPage(
      index,
      duration: const Duration(milliseconds: 360),
      curve: Curves.easeOutCubic,
    );
  }

  double _currentNormalizedPage() {
    if (!_controller.hasClients || !_controller.position.hasContentDimensions) {
      return _activeIndex.toDouble();
    }

    final maxExtent = _controller.position.maxScrollExtent;
    if (maxExtent > 0 && _promos.length > 1) {
      return (_controller.offset / maxExtent).clamp(0.0, 1.0) *
          (_promos.length - 1);
    }

    return _controller.page ?? _activeIndex.toDouble();
  }

  void _handlePromoTap(PromoBannerData promo) {
    if (widget.services.isEmpty || widget.onSelectService == null) return;

    final match = widget.services.firstWhere(
      (s) => s.serviceName.toLowerCase().contains(promo.keyword),
      orElse: () => widget.services.first,
    );
    widget.onSelectService!(match);
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Text(
            'Promo Spesial',
            style: Theme.of(context).textTheme.titleMedium,
          ),
        ),
        const SizedBox(height: 12),
        SizedBox(
          height: 186,
          child: Listener(
            onPointerDown: (_) => _pauseAutoSlide(),
            onPointerUp: (_) => _resumeAutoSlide(),
            onPointerCancel: (_) => _resumeAutoSlide(),
            child: NotificationListener<UserScrollNotification>(
              onNotification: (notification) {
                if (notification.direction != ScrollDirection.idle) {
                  _pauseAutoSlide();
                } else if (_isUserInteracting) {
                  _resumeAutoSlide();
                }
                return false;
              },
              child: PageView.builder(
                controller: _controller,
                padEnds: false,
                physics: const BouncingScrollPhysics(
                  parent: AlwaysScrollableScrollPhysics(),
                ),
                itemCount: _promos.length,
                onPageChanged: (index) {
                  setState(() => _activeIndex = index);
                },
                itemBuilder: (context, index) {
                  final promo = _promos[index];
                  final leftPadding = index == 0 ? 20.0 : 6.0;
                  final rightPadding = index == _promos.length - 1 ? 20.0 : 6.0;

                  return AnimatedBuilder(
                    animation: _controller,
                    builder: (context, child) {
                      final page = _currentNormalizedPage();
                      final distance = (page - index).abs().clamp(0.0, 1.0);
                      final scale = 1.0 - (distance * 0.04);
                      final opacity = 1.0 - (distance * 0.16);

                      return Padding(
                        padding: EdgeInsets.only(
                          left: leftPadding,
                          right: rightPadding,
                        ),
                        child: Transform.scale(
                          scale: scale,
                          alignment: Alignment.center,
                          child: Opacity(opacity: opacity, child: child),
                        ),
                      );
                    },
                    child: Material(
                      color: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(20),
                        side: const BorderSide(color: AppColors.borderHairline),
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: InkWell(
                        borderRadius: BorderRadius.circular(20),
                        splashColor: Colors.white.withValues(alpha: 0.16),
                        highlightColor: Colors.white.withValues(alpha: 0.06),
                        onTap: () => _handlePromoTap(promo),
                        child: Stack(
                          fit: StackFit.expand,
                          children: [
                            AppIllustration(
                              assetPath: promo.assetPath,
                              borderRadius: BorderRadius.zero,
                            ),
                            DecoratedBox(
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  begin: Alignment.topCenter,
                                  end: Alignment.bottomCenter,
                                  colors: [
                                    AppColors.forestDeep.withValues(
                                      alpha: 0.12,
                                    ),
                                    AppColors.forestDeep.withValues(
                                      alpha: 0.86,
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            Padding(
                              padding: const EdgeInsets.all(16),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 5,
                                    ),
                                    decoration: BoxDecoration(
                                      color: AppColors.mintTint,
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: Text(
                                      promo.tag,
                                      style: AppTheme.mono(
                                        fontSize: 10,
                                        fontWeight: FontWeight.w700,
                                        color: AppColors.forestDeep,
                                      ),
                                    ),
                                  ),
                                  Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        promo.title,
                                        style: Theme.of(context)
                                            .textTheme
                                            .titleMedium
                                            ?.copyWith(
                                              color: Colors.white,
                                              fontWeight: FontWeight.w700,
                                            ),
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        promo.subtitle,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: Theme.of(context)
                                            .textTheme
                                            .bodySmall
                                            ?.copyWith(color: Colors.white70),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
        ),
        const SizedBox(height: 10),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: List.generate(_promos.length, (index) {
            final active = index == _activeIndex;
            return Semantics(
              button: true,
              selected: active,
              label: 'Slide promo ${index + 1}',
              child: InkWell(
                borderRadius: BorderRadius.circular(12),
                onTap: () => _goToPage(index),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 4,
                    vertical: 6,
                  ),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 240),
                    curve: Curves.easeOutCubic,
                    width: active ? 22 : 7,
                    height: 7,
                    decoration: BoxDecoration(
                      color: active
                          ? AppColors.forestDeep
                          : AppColors.borderHairline,
                      borderRadius: BorderRadius.circular(6),
                    ),
                  ),
                ),
              ),
            );
          }),
        ),
      ],
    );
  }
}

/// Kartu Katalog Kategori Jasa di Beranda Customer.
/// Saat diketuk, langsung masuk ke halaman Checkout Pesanan (BookingPage).
class CategoryCatalogTile extends StatelessWidget {
  final ServiceCategory category;
  final List<ServiceItem> categoryServices;
  final CatalogService catalogService;
  final ValueChanged<OrderResult>? onOrderCreated;

  const CategoryCatalogTile({
    super.key,
    required this.category,
    required this.categoryServices,
    required this.catalogService,
    this.onOrderCreated,
  });

  Future<void> _openCategory(BuildContext context) async {
    if (categoryServices.isEmpty) return;

    final result = await Navigator.push<OrderResult>(
      context,
      MaterialPageRoute(
        builder: (_) => BookingPage(
          initialService: categoryServices.first,
          categoryName: category.categoryName,
          categoryImageUrl: category.imageUrl,
          categoryServices: categoryServices,
          catalogService: catalogService,
        ),
      ),
    );

    if (result != null) {
      onOrderCreated?.call(result);
    }
  }

  @override
  Widget build(BuildContext context) {
    final asset = ServiceVisuals.assetForServiceName(category.categoryName);
    final icon = ServiceVisuals.iconForServiceName(category.categoryName);

    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: () => _openCategory(context),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              AppIllustration(
                assetPath: asset,
                imageUrl: category.imageUrl,
                fallbackIcon: icon,
                width: 78,
                height: 78,
                borderRadius: BorderRadius.circular(14),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      category.categoryName,
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    if (category.description != null &&
                        category.description!.trim().isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(
                        category.description!.trim(),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: AppColors.mutedStone,
                        ),
                      ),
                    ],
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        const Icon(
                          Icons.checklist_rounded,
                          size: 14,
                          color: AppColors.emeraldActive,
                        ),
                        const SizedBox(width: 5),
                        Text(
                          '${categoryServices.length} pilihan layanan',
                          style: AppTheme.mono(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: AppColors.forestDeep,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: AppColors.mintTint,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(
                  Icons.arrow_forward_ios_rounded,
                  size: 15,
                  color: AppColors.forestDeep,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class ServiceTile extends StatelessWidget {
  const ServiceTile({
    super.key,
    required this.service,
    this.catalogService,
    this.categoryImageUrl,
    this.onOrderCreated,
  });

  final ServiceItem service;
  final CatalogService? catalogService;
  final String? categoryImageUrl;
  final ValueChanged<OrderResult>? onOrderCreated;

  Future<void> _openBooking(BuildContext context) async {
    final result = await Navigator.push<OrderResult>(
      context,
      MaterialPageRoute(
        builder: (_) => BookingPage(
          initialService: service,
          categoryImageUrl: categoryImageUrl,
          catalogService: catalogService ?? CatalogService(),
        ),
      ),
    );

    if (result != null) {
      onOrderCreated?.call(result);
    }
  }

  @override
  Widget build(BuildContext context) {
    final asset = ServiceVisuals.assetForServiceName(service.serviceName);
    final icon = ServiceVisuals.iconForServiceName(service.serviceName);

    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: () => _openBooking(context),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              AppIllustration(
                assetPath: asset,
                imageUrl: categoryImageUrl,
                fallbackIcon: icon,
                width: 82,
                height: 82,
                borderRadius: BorderRadius.circular(14),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      service.serviceName,
                      style: Theme.of(context).textTheme.labelLarge?.copyWith(
                        fontSize: 15,
                      ),
                    ),
                    if (service.description != null &&
                        service.description!.trim().isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(
                        service.description!.trim(),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: AppColors.mutedStone,
                        ),
                      ),
                    ],
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        const Icon(
                          Icons.schedule_rounded,
                          size: 14,
                          color: AppColors.emeraldActive,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          service.durationMinutes > 0
                              ? '± ${service.durationMinutes} mnt · Pesan instan'
                              : 'Mitra terverifikasi',
                          style: AppTheme.mono(
                            fontSize: 11,
                            fontWeight: FontWeight.w500,
                            color: AppColors.mutedStone,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: AppColors.surfaceSand,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(
                  Icons.arrow_forward_ios_rounded,
                  size: 15,
                  color: AppColors.forestDeep,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class CatalogMessage extends StatelessWidget {
  const CatalogMessage({
    super.key,
    required this.icon,
    required this.message,
    this.actionLabel,
    this.onAction,
  });

  final IconData icon;
  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 28, horizontal: 20),
      child: Center(
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: const BoxDecoration(
                color: AppColors.surfaceSand,
                shape: BoxShape.circle,
              ),
              child: Icon(icon, size: 32, color: AppColors.mutedStone),
            ),
            const SizedBox(height: 12),
            Text(
              message,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: AppColors.mutedStone,
              ),
            ),
            if (actionLabel != null && onAction != null) ...[
              const SizedBox(height: 12),
              OutlinedButton(onPressed: onAction, child: Text(actionLabel!)),
            ],
          ],
        ),
      ),
    );
  }
}
