import 'package:flutter/material.dart';
import 'package:core/core.dart';

import '../service/booking_service.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import 'widgets/service_visuals.dart';

class BookingPage extends StatefulWidget {
  final ServiceDetail detail;

  const BookingPage({super.key, required this.detail});

  @override
  State<BookingPage> createState() => _BookingPageState();
}

class _BookingPageState extends State<BookingPage> {
  final _formKey = GlobalKey<FormState>();
  final _bookingService = BookingService();

  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _addressController = TextEditingController();
  final _addressNotesController = TextEditingController();
  final _customerNoteController = TextEditingController();

  CustomerProfile? _profile;
  OrderQuote? _quote;

  int? _selectedGroupId;
  ServicePriceSize? _selectedSize;
  final Map<int, int> _addonQuantities = {};

  late DateTime _selectedDate;
  List<BookingSlot> _slots = [];
  BookingSlot? _selectedSlot;

  bool _loadingProfile = true;
  bool _loadingSlots = false;
  bool _loadingQuote = false;
  bool _submitting = false;

  String? _slotError;
  int _quoteRequestId = 0;

  List<ServicePriceGroup> get _priceGroups => widget.detail.prices;

  ServicePriceGroup? get _selectedGroup {
    for (final group in _priceGroups) {
      if (group.propertyTypeId == _selectedGroupId) {
        return group;
      }
    }
    return null;
  }

  @override
  void initState() {
    super.initState();
    // Default ke besok pagi bila sudah sore, atau hari ini bila masih pagi
    final now = DateTime.now();
    _selectedDate = now.hour >= 17
        ? DateUtils.dateOnly(now.add(const Duration(days: 1)))
        : DateUtils.dateOnly(now);

    if (_priceGroups.isNotEmpty) {
      final firstGroup = _priceGroups.first;
      _selectedGroupId = firstGroup.propertyTypeId;

      if (firstGroup.sizes.isNotEmpty) {
        _selectedSize = firstGroup.sizes.first;
      }
    }

    _loadProfile();
    _loadSlots();

    if (_selectedSize != null) {
      _refreshQuote();
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _addressController.dispose();
    _addressNotesController.dispose();
    _customerNoteController.dispose();
    super.dispose();
  }

  Future<void> _loadProfile() async {
    try {
      final profile = await _bookingService.getCustomerProfile();
      if (!mounted) return;

      setState(() {
        _profile = profile;
        _loadingProfile = false;
        if (profile != null) {
          _nameController.text = profile.fullName;
          _phoneController.text = profile.phone;
        }
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _loadingProfile = false);
    }
  }

  Future<void> _loadSlots() async {
    setState(() {
      _loadingSlots = true;
      _slotError = null;
      _selectedSlot = null;
      _slots = [];
    });

    try {
      final slots = await _bookingService.getSlots(
        serviceId: widget.detail.id,
        date: _selectedDate,
      );

      if (!mounted) return;

      final available = slots.where((slot) => slot.available).toList();
      setState(() {
        _slots = available;
        _selectedSlot = available.isNotEmpty ? available.first : null;
        _loadingSlots = false;
      });
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() {
        _slotError = error.message;
        _loadingSlots = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _slotError = 'Gagal memuat jadwal.';
        _loadingSlots = false;
      });
    }
  }

  Future<void> _refreshQuote() async {
    final size = _selectedSize;
    final requestId = ++_quoteRequestId;

    if (size == null) {
      setState(() {
        _quote = null;
        _loadingQuote = false;
      });
      return;
    }

    setState(() => _loadingQuote = true);

    try {
      final quote = await _bookingService.getQuote(
        serviceId: widget.detail.id,
        propertySizeId: size.propertySizeId,
        addonQuantities: Map<int, int>.from(_addonQuantities),
      );

      if (!mounted || requestId != _quoteRequestId) return;

      setState(() {
        _quote = quote;
        _loadingQuote = false;
      });
    } on ApiException catch (error) {
      if (!mounted || requestId != _quoteRequestId) return;
      setState(() {
        _quote = null;
        _loadingQuote = false;
      });
      _showMessage(error.message);
    } catch (_) {
      if (!mounted || requestId != _quoteRequestId) return;
      setState(() {
        _quote = null;
        _loadingQuote = false;
      });
    }
  }

  void _onGroupChanged(int groupId) {
    final group = _priceGroups.firstWhere(
      (item) => item.propertyTypeId == groupId,
    );

    setState(() {
      _selectedGroupId = groupId;
      _selectedSize = group.sizes.isEmpty ? null : group.sizes.first;
    });

    _refreshQuote();
  }

  void _onSizeChanged(ServicePriceSize size) {
    setState(() => _selectedSize = size);
    _refreshQuote();
  }

  void _changeAddonQuantity(ServiceAddon addon, int change) {
    final current = _addonQuantities[addon.id] ?? 0;
    final updated = (current + change).clamp(0, 20);

    setState(() {
      if (updated == 0) {
        _addonQuantities.remove(addon.id);
      } else {
        _addonQuantities[addon.id] = updated;
      }
    });

    _refreshQuote();
  }

  void _selectQuickDate(DateTime date) {
    setState(() => _selectedDate = DateUtils.dateOnly(date));
    _loadSlots();
  }

  Future<void> _pickCalendarDate() async {
    final today = DateUtils.dateOnly(DateTime.now());
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate.isBefore(today) ? today : _selectedDate,
      firstDate: today,
      lastDate: today.add(const Duration(days: 60)),
    );

    if (picked == null || !mounted) return;
    _selectQuickDate(picked);
  }

  void _showMessage(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _submitOrder() async {
    if (!_formKey.currentState!.validate()) return;

    if (_selectedSize == null) {
      _showMessage('Pilih ukuran properti terlebih dahulu.');
      return;
    }

    if (_selectedSlot == null) {
      _showMessage('Pilih jam kedatangan terlebih dahulu.');
      return;
    }

    setState(() => _submitting = true);

    try {
      final result = await _bookingService.createOrder(
        serviceId: widget.detail.id,
        propertySizeId: _selectedSize!.propertySizeId,
        addonQuantities: Map<int, int>.from(_addonQuantities),
        scheduledAt: _selectedSlot!.start,
        customerName: _nameController.text,
        customerPhone: _phoneController.text,
        serviceAddress: _addressController.text,
        addressNotes: _addressNotesController.text,
        customerNote: _customerNoteController.text,
      );

      if (!mounted) return;
      setState(() => _submitting = false);

      // Langsung kembalikan hasil agar MainNavigationPage membuka halaman pembayaran pesanan.
      Navigator.of(context).pop(result);
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() => _submitting = false);
      _showMessage(error.message);
    } catch (_) {
      if (!mounted) return;
      setState(() => _submitting = false);
      _showMessage('Terjadi kesalahan saat membuat pesanan.');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.canvasCream,
      appBar: AppBar(title: const Text('Atur Pesanan')),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
          children: [
            _buildCompactHeader(),
            const SizedBox(height: 16),
            _buildPropertySection(),
            if (widget.detail.addons.isNotEmpty) ...[
              const SizedBox(height: 16),
              _buildAddonSection(),
            ],
            const SizedBox(height: 16),
            _buildScheduleSection(),
            const SizedBox(height: 16),
            _buildLocationAndContactSection(),
          ],
        ),
      ),
      bottomNavigationBar: _buildStickyBottomBar(),
    );
  }

  Widget _buildCompactHeader() {
    final asset = ServiceVisuals.assetForServiceName(widget.detail.serviceName);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          children: [
            AppIllustration(
              assetPath: asset,
              width: 64,
              height: 64,
              borderRadius: BorderRadius.circular(12),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    widget.detail.serviceName,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Estimasi ± ${widget.detail.durationMinutes} mnt · Mitra terverifikasi',
                    style: AppTheme.mono(
                      fontSize: 11,
                      fontWeight: FontWeight.w500,
                      color: AppColors.mutedStone,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPropertySection() {
    final group = _selectedGroup;

    return _sectionCard(
      title: 'Pilih Ukuran Properti',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (_priceGroups.length > 1) ...[
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: _priceGroups.map((item) {
                final selected = item.propertyTypeId == _selectedGroupId;
                return ChoiceChip(
                  label: Text(item.typeName),
                  selected: selected,
                  onSelected: (_) => _onGroupChanged(item.propertyTypeId),
                );
              }).toList(),
            ),
            const SizedBox(height: 12),
          ],
          if (group == null || group.sizes.isEmpty)
            Text(
              'Ukuran belum tersedia.',
              style: Theme.of(context).textTheme.bodySmall,
            )
          else
            ...group.sizes.map((size) {
              final selected =
                  _selectedSize?.propertySizeId == size.propertySizeId;
              return Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: InkWell(
                  borderRadius: BorderRadius.circular(14),
                  onTap: () => _onSizeChanged(size),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 12,
                    ),
                    decoration: BoxDecoration(
                      color: selected
                          ? AppColors.mintTint.withValues(alpha: 0.55)
                          : AppColors.surfaceSand.withValues(alpha: 0.45),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: selected
                            ? AppColors.emeraldActive
                            : AppColors.borderHairline,
                        width: selected ? 1.5 : 1,
                      ),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          selected
                              ? Icons.radio_button_checked_rounded
                              : Icons.radio_button_off_rounded,
                          size: 20,
                          color: selected
                              ? AppColors.emeraldActive
                              : AppColors.mutedStone,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            size.sizeName,
                            style: Theme.of(context).textTheme.labelLarge,
                          ),
                        ),
                        Text(
                          AppFormatters.currency(size.price),
                          style: AppTheme.mono(
                            fontSize: 13,
                            color: AppColors.forestDeep,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            }),
        ],
      ),
    );
  }

  Widget _buildAddonSection() {
    return _sectionCard(
      title: 'Tambahan Layanan',
      child: Column(
        children: widget.detail.addons.map((addon) {
          final qty = _addonQuantities[addon.id] ?? 0;
          return Padding(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        addon.addonName,
                        style: Theme.of(context).textTheme.labelLarge,
                      ),
                      Text(
                        '+${AppFormatters.currency(addon.price)}',
                        style: AppTheme.mono(
                          fontSize: 11,
                          fontWeight: FontWeight.w500,
                          color: AppColors.mutedStone,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  onPressed: qty == 0
                      ? null
                      : () => _changeAddonQuantity(addon, -1),
                  icon: const Icon(Icons.remove_circle_outline_rounded),
                ),
                SizedBox(
                  width: 24,
                  child: Text(
                    '$qty',
                    textAlign: TextAlign.center,
                    style: AppTheme.mono(fontSize: 14),
                  ),
                ),
                IconButton(
                  onPressed: () => _changeAddonQuantity(addon, 1),
                  icon: const Icon(
                    Icons.add_circle_outline_rounded,
                    color: AppColors.emeraldActive,
                  ),
                ),
              ],
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildScheduleSection() {
    final today = DateUtils.dateOnly(DateTime.now());
    final quickDates = List.generate(
      5,
      (i) => today.add(Duration(days: i)),
    );
    const dayNames = ['Min', 'Sen', 'Sel', 'Rab', 'Kam', 'Jum', 'Sab'];

    return _sectionCard(
      title: 'Jadwal Kedatangan',
      trailing: TextButton.icon(
        onPressed: _pickCalendarDate,
        icon: const Icon(Icons.calendar_month_outlined, size: 16),
        label: const Text('Kalender'),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Pemilih tanggal horizontal ergonomis
          SizedBox(
            height: 64,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: quickDates.length,
              separatorBuilder: (_, _) => const SizedBox(width: 8),
              itemBuilder: (context, index) {
                final d = quickDates[index];
                final selected = DateUtils.isSameDay(d, _selectedDate);
                return InkWell(
                  borderRadius: BorderRadius.circular(14),
                  onTap: () => _selectQuickDate(d),
                  child: Container(
                    width: 62,
                    decoration: BoxDecoration(
                      color: selected
                          ? AppColors.forestDeep
                          : AppColors.surfaceSand,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          dayNames[d.weekday % 7],
                          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: selected
                                ? Colors.white70
                                : AppColors.mutedStone,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${d.day}/${d.month}',
                          style: AppTheme.mono(
                            fontSize: 13,
                            color: selected
                                ? Colors.white
                                : AppColors.charcoalSlate,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 14),
          if (_loadingSlots)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 12),
              child: Center(child: CircularProgressIndicator()),
            )
          else if (_slotError != null)
            Row(
              children: [
                Expanded(
                  child: Text(
                    _slotError!,
                    style: const TextStyle(color: AppColors.coralDanger),
                  ),
                ),
                TextButton(onPressed: _loadSlots, child: const Text('Ulangi')),
              ],
            )
          else if (_slots.isEmpty)
            Text(
              'Slot hari ini penuh atau melewati batas jam. Pilih tanggal berikutnya.',
              style: Theme.of(context).textTheme.bodySmall,
            )
          else
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: _slots.map((slot) {
                final selected = _selectedSlot == slot;
                return ChoiceChip(
                  label: Text(
                    slot.label,
                    style: AppTheme.mono(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: selected
                          ? AppColors.forestDeep
                          : AppColors.charcoalSlate,
                    ),
                  ),
                  selected: selected,
                  onSelected: (_) => setState(() => _selectedSlot = slot),
                );
              }).toList(),
            ),
        ],
      ),
    );
  }

  Widget _buildLocationAndContactSection() {
    return _sectionCard(
      title: 'Kontak & Alamat Pengerjaan',
      trailing: _profile != null
          ? Text(
              'Akun Terhubung',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: AppColors.emeraldActive,
                fontWeight: FontWeight.w700,
              ),
            )
          : null,
      child: Column(
        children: [
          if (_loadingProfile)
            const Padding(
              padding: EdgeInsets.only(bottom: 10),
              child: LinearProgressIndicator(),
            ),
          TextFormField(
            controller: _nameController,
            decoration: const InputDecoration(
              labelText: 'Nama penerima layanan',
              prefixIcon: Icon(Icons.person_outline_rounded),
            ),
            validator: (v) =>
                (v == null || v.trim().isEmpty) ? 'Nama wajib diisi.' : null,
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _phoneController,
            keyboardType: TextInputType.phone,
            decoration: const InputDecoration(
              labelText: 'Nomor HP aktif (08...)',
              prefixIcon: Icon(Icons.phone_outlined),
            ),
            validator: (v) => (v == null || v.trim().isEmpty)
                ? 'Nomor HP wajib diisi.'
                : null,
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _addressController,
            maxLines: 2,
            decoration: const InputDecoration(
              labelText: 'Alamat lengkap rumah',
              prefixIcon: Icon(Icons.location_on_outlined),
            ),
            validator: (v) =>
                (v == null || v.trim().isEmpty) ? 'Alamat wajib diisi.' : null,
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _addressNotesController,
            decoration: const InputDecoration(
              labelText: 'Patokan rumah (opsional)',
              prefixIcon: Icon(Icons.signpost_outlined),
            ),
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _customerNoteController,
            decoration: const InputDecoration(
              labelText: 'Catatan fokus pengerjaan (opsional)',
              prefixIcon: Icon(Icons.notes_rounded),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStickyBottomBar() {
    final total = _quote?.pricing.totalPrice ?? _selectedSize?.price ?? 0;

    return SafeArea(
      top: false,
      child: Container(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 14),
        decoration: const BoxDecoration(
          color: Colors.white,
          border: Border(top: BorderSide(color: AppColors.borderHairline)),
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Total Estimasi',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  const SizedBox(height: 2),
                  _loadingQuote
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : Text(
                          AppFormatters.currency(total),
                          style: AppTheme.mono(
                            fontSize: 18,
                            color: AppColors.forestDeep,
                          ),
                        ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            SizedBox(
              height: 50,
              child: FilledButton(
                onPressed: _submitting ? null : _submitOrder,
                child: _submitting
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Text('Lanjut ke Pembayaran'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _sectionCard({
    required String title,
    Widget? trailing,
    required Widget child,
  }) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(title, style: Theme.of(context).textTheme.titleMedium),
                ?trailing,
              ],
            ),
            const SizedBox(height: 12),
            child,
          ],
        ),
      ),
    );
  }
}
