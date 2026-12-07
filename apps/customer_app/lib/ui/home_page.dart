import 'package:flutter/material.dart';
import 'package:core/core.dart';

import '../service/catalog_service.dart';
import '../theme/app_colors.dart';
import 'booking_page.dart';
import 'widgets/catalog_widgets.dart';

class HomePage extends StatefulWidget {
  final CatalogService? catalogService;
  final ValueChanged<OrderResult>? onOrderCreated;

  const HomePage({super.key, this.catalogService, this.onOrderCreated});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  late final CatalogService _catalogService;

  List<ServiceCategory> _categories = [];
  List<ServiceItem> _services = [];
  bool _isLoading = true;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _catalogService = widget.catalogService ?? CatalogService();
    _loadCatalog();
  }

  Future<void> _loadCatalog() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final categories = await _catalogService.getCategories();
      final services = await _catalogService.getServices();

      if (!mounted) return;

      setState(() {
        _categories = categories;
        _services = services;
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
        _errorMessage = 'Terjadi kesalahan saat memuat katalog.';
        _isLoading = false;
      });
    }
  }

  List<ServiceItem> _servicesForCategory(int categoryId) {
    return _services.where((item) => item.categoryId == categoryId).toList();
  }

  Future<void> _openPromoService(ServiceItem service) async {
    final siblings = _servicesForCategory(service.categoryId);
    final category = _categories
        .where((c) => c.id == service.categoryId)
        .firstOrNull;

    final result = await Navigator.push<OrderResult>(
      context,
      MaterialPageRoute(
        builder: (_) => BookingPage(
          initialService: service,
          categoryName: category?.categoryName,
          categoryImageUrl: category?.imageUrl,
          categoryServices: siblings.isNotEmpty ? siblings : [service],
          catalogService: _catalogService,
        ),
      ),
    );

    if (!mounted) return;
    if (result != null) {
      widget.onOrderCreated?.call(result);
    }
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: RefreshIndicator(
        onRefresh: _loadCatalog,
        child: ListView(
          padding: const EdgeInsets.only(top: 16, bottom: 28),
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'KlikBeres Indonesia · Terverifikasi',
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Pesan Jasa Rumah',
                          style: Theme.of(context).textTheme.headlineMedium,
                        ),
                      ],
                    ),
                  ),
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: AppColors.mintTint,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: const Icon(
                      Icons.eco_outlined,
                      color: AppColors.forestDeep,
                      size: 24,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),
            // Promo visual bergambar di Beranda
            PromoSection(
              services: _services,
              onSelectService: _openPromoService,
            ),
            const SizedBox(height: 22),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Text(
                'Pilih layanan',
                style: Theme.of(context).textTheme.titleMedium,
              ),
            ),
            const SizedBox(height: 12),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: _buildCatalogList(),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCatalogList() {
    if (_isLoading) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 36),
        child: Center(child: CircularProgressIndicator()),
      );
    }

    if (_errorMessage != null) {
      return CatalogMessage(
        icon: Icons.wifi_off_outlined,
        message: _errorMessage!,
        actionLabel: 'Coba lagi',
        onAction: _loadCatalog,
      );
    }

    if (_categories.isNotEmpty) {
      final nonEmptyCategories = _categories
          .where((cat) => _servicesForCategory(cat.id).isNotEmpty)
          .toList();

      if (nonEmptyCategories.isEmpty) {
        return const CatalogMessage(
          icon: Icons.search_off_outlined,
          message: 'Belum ada layanan tersedia.',
        );
      }

      return Column(
        children: nonEmptyCategories
            .map(
              (cat) => Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: CategoryCatalogTile(
                  category: cat,
                  categoryServices: _servicesForCategory(cat.id),
                  catalogService: _catalogService,
                  onOrderCreated: widget.onOrderCreated,
                ),
              ),
            )
            .toList(),
      );
    }

    if (_services.isEmpty) {
      return const CatalogMessage(
        icon: Icons.search_off_outlined,
        message: 'Belum ada layanan tersedia.',
      );
    }

    return Column(
      children: _services
          .map(
            (service) => Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: ServiceTile(
                service: service,
                catalogService: _catalogService,
                onOrderCreated: widget.onOrderCreated,
              ),
            ),
          )
          .toList(),
    );
  }
}
