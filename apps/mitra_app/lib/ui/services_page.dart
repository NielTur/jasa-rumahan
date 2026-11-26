import 'package:core/core.dart';
import 'package:flutter/material.dart';

import '../service/mitra_services_service.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';

/// Alur 2 Tahap Pemilihan Katalog Layanan Mitra (CR-20):
/// - Tahap 1: Tampilkan daftar Katalog Kategori Jasa (Bersih-Bersih Rumah, Pemotongan Rumput, Pemangkasan Pohon).
/// - Tahap 2: Saat kategori diketuk, arahkan ke halaman pemilihan layanan jasa spesifik di dalam kategori tersebut (maks. 5 total).
class ServicesPage extends StatefulWidget {
  final bool isOnboarding;
  final VoidCallback? onOnboardingCompleted;
  final int refreshTick;

  const ServicesPage({
    super.key,
    this.isOnboarding = false,
    this.onOnboardingCompleted,
    this.refreshTick = 0,
  });

  @override
  State<ServicesPage> createState() => _ServicesPageState();
}

class _ServicesPageState extends State<ServicesPage> {
  static const int maxServices = 5;

  final _service = MitraServicesService();

  List<MitraServiceItem> _services = [];
  final Set<int> _selectedIds = {};

  bool _isLoading = true;
  bool _isSaving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadServices();
  }

  @override
  void didUpdateWidget(covariant ServicesPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.refreshTick != widget.refreshTick) {
      _loadServices();
    }
  }

  Future<void> _loadServices() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final result = await _service.getServices();
      if (!mounted) return;

      setState(() {
        _services = result;
        _selectedIds
          ..clear()
          ..addAll(
            result.where((item) => item.selected).map((item) => item.id),
          );
      });
    } on ApiException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } catch (_) {
      if (mounted) {
        setState(() => _error = 'Gagal mengambil katalog jasa.');
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _saveServices() async {
    if (widget.isOnboarding && _selectedIds.isEmpty) {
      _showMessage('Pilih minimal 1 layanan jasa dari katalog kategori di atas.');
      return;
    }

    if (_selectedIds.length > maxServices) {
      _showMessage('Maksimal $maxServices layanan jasa yang dapat dipilih.');
      return;
    }

    setState(() => _isSaving = true);

    try {
      final result = await _service.updateServices(_selectedIds.toList());

      if (!mounted) return;

      setState(() {
        _services = result;
        _selectedIds
          ..clear()
          ..addAll(
            result.where((item) => item.selected).map((item) => item.id),
          );
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Pilihan katalog jasa berhasil disimpan.')),
      );

      if (widget.isOnboarding) {
        widget.onOnboardingCompleted?.call();
      }
    } on ApiException catch (error) {
      if (!mounted) return;
      final msg = error.errors.values.expand((e) => e).join('\n');
      _showMessage(msg.isNotEmpty ? msg : error.message);
    } catch (_) {
      if (mounted) _showMessage('Gagal menyimpan pilihan jasa.');
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  Future<void> _openCategoryServices(
    String categoryName,
    List<MitraServiceItem> items,
  ) async {
    final updatedSelection = await Navigator.push<Set<int>>(
      context,
      MaterialPageRoute(
        builder: (_) => MitraCategoryServicesPage(
          categoryName: categoryName,
          categoryItems: items,
          initialSelectedIds: Set<int>.from(_selectedIds),
          maxServices: maxServices,
        ),
      ),
    );

    if (updatedSelection != null && mounted) {
      setState(() {
        _selectedIds
          ..clear()
          ..addAll(updatedSelection);
      });
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  Map<String, List<MitraServiceItem>> get _groupedByCategory {
    final grouped = <String, List<MitraServiceItem>>{};
    for (final item in _services) {
      grouped.putIfAbsent(item.categoryName, () => []).add(item);
    }
    return grouped;
  }

  IconData _categoryIcon(String categoryName) {
    final lower = categoryName.toLowerCase();
    if (lower.contains('pohon')) return Icons.park_outlined;
    if (lower.contains('rumput') || lower.contains('taman')) {
      return Icons.grass_rounded;
    }
    return Icons.cleaning_services_outlined;
  }

  String _categorySubtitle(String categoryName, int count) {
    final lower = categoryName.toLowerCase();
    if (lower.contains('pohon')) {
      return 'Pemangkasan dahan, ranting, dan perapian pohon ($count layanan)';
    }
    if (lower.contains('rumput')) {
      return 'Pemotongan rumput halaman dan perawatan taman ($count layanan)';
    }
    return 'Pembersihan ruangan, lantai, dapur, sofa, dan perabot ($count layanan)';
  }

  @override
  Widget build(BuildContext context) {
    final content = RefreshIndicator(
      onRefresh: _loadServices,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 28),
        children: [
          Text(
            'Pilih Katalog Kategori Jasa',
            style: widget.isOnboarding
                ? Theme.of(context).textTheme.headlineMedium
                : Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 6),
          Text(
            'Pilih kategori katalog di bawah untuk memilih layanan jasa yang ingin kamu sediakan (maksimal $maxServices jasa).',
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 16),
          if (_isLoading)
            const Padding(
              padding: EdgeInsets.all(36),
              child: Center(child: CircularProgressIndicator()),
            )
          else if (_error != null)
            _errorView()
          else if (_services.isEmpty)
            const Center(child: Text('Belum ada katalog jasa tersedia.'))
          else ...[
            // Indikator kuota total lintas kategori
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              decoration: BoxDecoration(
                color: _selectedIds.length >= maxServices
                    ? AppColors.mintTint
                    : AppColors.surfaceSand,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppColors.borderHairline),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Total Kuota Layanan Terpilih',
                    style: Theme.of(context).textTheme.labelLarge,
                  ),
                  Text(
                    '${_selectedIds.length} / $maxServices jasa',
                    style: AppTheme.mono(
                      fontSize: 14,
                      color: AppColors.forestDeep,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            // Tahap 1: Daftar Kartu Katalog Kategori Jasa
            ..._groupedByCategory.entries.toList().asMap().entries.map((entry) {
              final index = entry.key;
              final categoryName = entry.value.key;
              final items = entry.value.value;
              final selectedItems = items
                  .where((i) => _selectedIds.contains(i.id))
                  .toList();

              return Card(
                margin: const EdgeInsets.only(bottom: 12),
                child: InkWell(
                  borderRadius: BorderRadius.circular(18),
                  onTap: _isSaving
                      ? null
                      : () => _openCategoryServices(categoryName, items),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Container(
                              width: 46,
                              height: 46,
                              decoration: BoxDecoration(
                                color: selectedItems.isNotEmpty
                                    ? AppColors.mintTint
                                    : AppColors.surfaceSand,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Icon(
                                _categoryIcon(categoryName),
                                color: AppColors.forestDeep,
                                size: 24,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    '${index + 1}. $categoryName',
                                    style: Theme.of(context)
                                        .textTheme
                                        .titleMedium,
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    _categorySubtitle(
                                      categoryName,
                                      items.length,
                                    ),
                                    style: Theme.of(context).textTheme.bodySmall,
                                  ),
                                  const SizedBox(height: 8),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 4,
                                    ),
                                    decoration: BoxDecoration(
                                      color: selectedItems.isNotEmpty
                                          ? AppColors.mintTint
                                          : AppColors.surfaceSand,
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: Text(
                                      selectedItems.isNotEmpty
                                          ? '${selectedItems.length} dipilih dari ${items.length} layanan'
                                          : 'Ketuk untuk pilih layanan (${items.length} opsi)',
                                      style: AppTheme.mono(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w600,
                                        color: selectedItems.isNotEmpty
                                            ? AppColors.forestDeep
                                            : AppColors.mutedStone,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const Padding(
                              padding: EdgeInsets.only(top: 10, left: 6),
                              child: Icon(
                                Icons.arrow_forward_ios_rounded,
                                size: 16,
                                color: AppColors.forestDeep,
                              ),
                            ),
                          ],
                        ),
                        if (selectedItems.isNotEmpty) ...[
                          const SizedBox(height: 12),
                          const Divider(height: 1),
                          const SizedBox(height: 10),
                          Wrap(
                            spacing: 6,
                            runSpacing: 6,
                            children: selectedItems
                                .map(
                                  (s) => Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 5,
                                    ),
                                    decoration: BoxDecoration(
                                      color: AppColors.mintTint.withValues(
                                        alpha: 0.7,
                                      ),
                                      borderRadius: BorderRadius.circular(8),
                                      border: Border.all(
                                        color: AppColors.emeraldActive,
                                      ),
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        const Icon(
                                          Icons.check_circle_rounded,
                                          size: 14,
                                          color: AppColors.forestDeep,
                                        ),
                                        const SizedBox(width: 5),
                                        Text(
                                          s.serviceName,
                                          style: Theme.of(context)
                                              .textTheme
                                              .bodySmall
                                              ?.copyWith(
                                                color: AppColors.forestDeep,
                                                fontWeight: FontWeight.w700,
                                              ),
                                        ),
                                      ],
                                    ),
                                  ),
                                )
                                .toList(),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              );
            }),
            const SizedBox(height: 14),
            ElevatedButton.icon(
              onPressed: _isSaving ? null : _saveServices,
              icon: _isSaving
                  ? const SizedBox(
                      height: 18,
                      width: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Icon(Icons.check_circle_outline_rounded),
              label: Text(
                widget.isOnboarding
                    ? 'Simpan & Masuk ke Beranda Mitra'
                    : 'Simpan Pilihan Layanan Jasa',
              ),
            ),
          ],
        ],
      ),
    );

    if (!widget.isOnboarding) {
      return content;
    }

    return Scaffold(
      backgroundColor: AppColors.canvasCream,
      appBar: AppBar(title: const Text('Langkah 1 · Pilih Katalog Kategori')),
      body: SafeArea(child: content),
    );
  }

  Widget _errorView() {
    return Column(
      children: [
        Text(_error!, textAlign: TextAlign.center),
        const SizedBox(height: 12),
        OutlinedButton(
          onPressed: _loadServices,
          child: const Text('Coba Lagi'),
        ),
      ],
    );
  }
}

/// Tahap 2: Halaman khusus memilih item layanan jasa di dalam satu Katalog Kategori terpilih.
class MitraCategoryServicesPage extends StatefulWidget {
  final String categoryName;
  final List<MitraServiceItem> categoryItems;
  final Set<int> initialSelectedIds;
  final int maxServices;

  const MitraCategoryServicesPage({
    super.key,
    required this.categoryName,
    required this.categoryItems,
    required this.initialSelectedIds,
    required this.maxServices,
  });

  @override
  State<MitraCategoryServicesPage> createState() =>
      _MitraCategoryServicesPageState();
}

class _MitraCategoryServicesPageState extends State<MitraCategoryServicesPage> {
  late final Set<int> _workingSelectedIds;

  @override
  void initState() {
    super.initState();
    _workingSelectedIds = Set<int>.from(widget.initialSelectedIds);
  }

  void _toggleItem(MitraServiceItem item, bool? checked) {
    if (checked == true) {
      if (_workingSelectedIds.length >= widget.maxServices) {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            SnackBar(
              content: Text(
                'Maksimal ${widget.maxServices} layanan jasa per mitra di seluruh kategori.',
              ),
            ),
          );
        return;
      }
      setState(() => _workingSelectedIds.add(item.id));
    } else {
      setState(() => _workingSelectedIds.remove(item.id));
    }
  }

  @override
  Widget build(BuildContext context) {
    final selectedInThisCategory = widget.categoryItems
        .where((i) => _workingSelectedIds.contains(i.id))
        .length;

    return Scaffold(
      backgroundColor: AppColors.canvasCream,
      appBar: AppBar(
        title: Text('Pilih Layanan · ${widget.categoryName}'),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 28),
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              color: _workingSelectedIds.length >= widget.maxServices
                  ? AppColors.mintTint
                  : Colors.white,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppColors.borderHairline),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      widget.categoryName,
                      style: Theme.of(context).textTheme.labelLarge,
                    ),
                    Text(
                      '$selectedInThisCategory dipilih di kategori ini',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
                Text(
                  'Total ${_workingSelectedIds.length} / ${widget.maxServices} jasa',
                  style: AppTheme.mono(
                    fontSize: 13,
                    color: AppColors.forestDeep,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          ...widget.categoryItems.map((item) {
            final selected = _workingSelectedIds.contains(item.id);
            final limitReached =
                !selected && _workingSelectedIds.length >= widget.maxServices;

            return Card(
              margin: const EdgeInsets.only(bottom: 10),
              child: CheckboxListTile(
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(18),
                ),
                value: selected,
                onChanged: limitReached
                    ? null
                    : (val) => _toggleItem(item, val),
                activeColor: AppColors.forestDeep,
                controlAffinity: ListTileControlAffinity.leading,
                title: Text(
                  item.serviceName,
                  style: Theme.of(context).textTheme.labelLarge?.copyWith(
                    color: limitReached
                        ? AppColors.mutedStone
                        : AppColors.charcoalSlate,
                  ),
                ),
                subtitle: Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Text(
                    item.description != null &&
                            item.description!.trim().isNotEmpty
                        ? '${item.description!} · ± ${item.durationMinutes} mnt'
                        : 'Estimasi pengerjaan ± ${item.durationMinutes} mnt',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ),
              ),
            );
          }),
        ],
      ),
      bottomNavigationBar: SafeArea(
        top: false,
        child: Container(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
          decoration: const BoxDecoration(
            color: Colors.white,
            border: Border(top: BorderSide(color: AppColors.borderHairline)),
          ),
          child: SizedBox(
            height: 50,
            child: ElevatedButton.icon(
              onPressed: () => Navigator.pop(context, _workingSelectedIds),
              icon: const Icon(Icons.check_rounded),
              label: const Text('Selesai Pilih di Kategori Ini'),
            ),
          ),
        ),
      ),
    );
  }
}
