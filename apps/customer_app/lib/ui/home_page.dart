import 'package:flutter/material.dart';
import 'package:core/core.dart';

import '../service/catalog_service.dart';
import '../theme/app_colors.dart';
import 'service_detail_page.dart';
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
  int? _selectedCategoryId;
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
        _selectedCategoryId = null;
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

  List<ServiceItem> get _visibleServices {
    if (_selectedCategoryId == null) return _services;

    return _services
        .where((item) => item.categoryId == _selectedCategoryId)
        .toList();
  }

  void _selectCategory(int? id) {
    setState(() => _selectedCategoryId = id);
  }

  Future<void> _openPromoService(ServiceItem service) async {
    final result = await Navigator.push<OrderResult>(
      context,
      MaterialPageRoute(
        builder: (_) => ServiceDetailPage(
          service: service,
          catalogService: _catalogService,
        ),
      ),
    );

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
            // Zona atas (30%): sapaan singkat & identitas
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'HomeCare Indonesia · Terverifikasi',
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
            // Revisi Dosen #4: Promo visual bergambar di Beranda
            PromoSection(
              services: _services,
              onSelectService: _openPromoService,
            ),
            const SizedBox(height: 22),
            // Zona tengah (30%): kategori & kartu layanan bergambar
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Pilih layanan',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  if (_selectedCategoryId != null)
                    TextButton(
                      onPressed: () => _selectCategory(null),
                      child: const Text('Semua'),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            _buildCategories(),
            const SizedBox(height: 14),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: _buildServices(),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCategories() {
    if (_isLoading && _categories.isEmpty) {
      return const Padding(
        padding: EdgeInsets.symmetric(horizontal: 20),
        child: SizedBox(
          height: 38,
          child: Center(child: LinearProgressIndicator()),
        ),
      );
    }

    if (_categories.isEmpty) {
      return const SizedBox.shrink();
    }

    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          FilterChip(
            label: const Text('Semua'),
            selected: _selectedCategoryId == null,
            onSelected: (_) => _selectCategory(null),
          ),
          const SizedBox(width: 8),
          ..._categories.map(
            (category) => Padding(
              padding: const EdgeInsets.only(right: 8),
              child: FilterChip(
                label: Text(category.categoryName),
                selected: _selectedCategoryId == category.id,
                onSelected: (_) => _selectCategory(category.id),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildServices() {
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

    if (_visibleServices.isEmpty) {
      return const CatalogMessage(
        icon: Icons.search_off_outlined,
        message: 'Belum ada layanan pada kategori ini.',
      );
    }

    return Column(
      children: _visibleServices
          .map(
            (service) => Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: ServiceTile(
                service: service,
                onOrderCreated: widget.onOrderCreated,
              ),
            ),
          )
          .toList(),
    );
  }
}
