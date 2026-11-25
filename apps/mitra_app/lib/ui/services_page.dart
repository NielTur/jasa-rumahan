import 'package:core/core.dart';
import 'package:flutter/material.dart';

import '../service/mitra_services_service.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';

/// Halaman pemilihan Katalog Jasa Mitra dengan Dropdown/Accordion per Kategori (Maks. 5 Jasa).
/// Dipakai baik sebagai tab "Layanan" maupun halaman Onboarding tepat setelah Registrasi Mitra (CR-20).
class ServicesPage extends StatefulWidget {
  final bool isOnboarding;
  final VoidCallback? onOnboardingCompleted;

  const ServicesPage({
    super.key,
    this.isOnboarding = false,
    this.onOnboardingCompleted,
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
      _showMessage('Pilih minimal 1 layanan jasa untuk mulai menerima order.');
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

  void _toggleService(MitraServiceItem item, bool? checked) {
    if (checked == true) {
      if (_selectedIds.length >= maxServices) {
        _showMessage('Maksimal $maxServices layanan jasa per mitra.');
        return;
      }
      setState(() => _selectedIds.add(item.id));
    } else {
      setState(() => _selectedIds.remove(item.id));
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

  @override
  Widget build(BuildContext context) {
    final content = RefreshIndicator(
      onRefresh: _loadServices,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 28),
        children: [
          if (widget.isOnboarding) ...[
            Text(
              'Pilih Katalog Layanan Kamu',
              style: Theme.of(context).textTheme.headlineMedium,
            ),
            const SizedBox(height: 6),
          ],
          Text(
            'Buka kategori di bawah lalu centang layanan yang ingin kamu sediakan (maksimal $maxServices jasa).',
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
                    'Kuota Layanan Terpilih',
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
            ..._groupedByCategory.entries.toList().asMap().entries.map((entry) {
              final index = entry.key;
              final categoryName = entry.value.key;
              final items = entry.value.value;
              final selectedInCat = items
                  .where((i) => _selectedIds.contains(i.id))
                  .length;

              return Card(
                margin: const EdgeInsets.only(bottom: 12),
                clipBehavior: Clip.antiAlias,
                child: Theme(
                  data: Theme.of(
                    context,
                  ).copyWith(dividerColor: Colors.transparent),
                  child: ExpansionTile(
                    initiallyExpanded: index == 0 || selectedInCat > 0,
                    leading: Container(
                      width: 38,
                      height: 38,
                      decoration: BoxDecoration(
                        color: AppColors.mintTint,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Icon(
                        _categoryIcon(categoryName),
                        color: AppColors.forestDeep,
                        size: 20,
                      ),
                    ),
                    title: Text(
                      '${index + 1}. $categoryName',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    subtitle: Text(
                      selectedInCat > 0
                          ? '$selectedInCat dipilih dari ${items.length} layanan'
                          : '${items.length} pilihan layanan',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: selectedInCat > 0
                            ? AppColors.emeraldActive
                            : AppColors.mutedStone,
                      ),
                    ),
                    children: items.map(_serviceTile).toList(),
                  ),
                ),
              );
            }),
            const SizedBox(height: 12),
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
                    : 'Simpan Pilihan Katalog Jasa',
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
      appBar: AppBar(title: const Text('Langkah 2 · Pilih Layanan Jasa')),
      body: SafeArea(child: content),
    );
  }

  Widget _serviceTile(MitraServiceItem item) {
    final selected = _selectedIds.contains(item.id);
    final limitReached = !selected && _selectedIds.length >= maxServices;

    return Container(
      decoration: const BoxDecoration(
        border: Border(top: BorderSide(color: AppColors.borderHairline)),
      ),
      child: CheckboxListTile(
        value: selected,
        onChanged: (_isSaving || limitReached)
            ? null
            : (val) => _toggleService(item, val),
        activeColor: AppColors.forestDeep,
        controlAffinity: ListTileControlAffinity.leading,
        title: Text(
          item.serviceName,
          style: Theme.of(context).textTheme.labelLarge?.copyWith(
            color: limitReached ? AppColors.mutedStone : AppColors.charcoalSlate,
          ),
        ),
        subtitle: Text(
          item.description != null && item.description!.trim().isNotEmpty
              ? '${item.description!} · ± ${item.durationMinutes} mnt'
              : 'Estimasi ± ${item.durationMinutes} mnt',
          style: Theme.of(context).textTheme.bodySmall,
        ),
      ),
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
