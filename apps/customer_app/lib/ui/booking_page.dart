import 'package:flutter/material.dart';
import 'package:core/core.dart';

import '../service/booking_service.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import 'address_picker_page.dart';
import 'widgets/service_visuals.dart';

class BookingPage extends StatefulWidget {
  final ServiceDetail detail;

  const BookingPage({super.key, required this.detail});

  @override
  State<BookingPage> createState() => _BookingPageState();
}

class _BookingPageState extends State<BookingPage> {
  final _bookingService = BookingService();

  final _addressNotesController = TextEditingController();
  final _customerNoteController = TextEditingController();

  CustomerProfile? _profile;
  CustomerAddress? _selectedAddress;
  OrderQuote? _quote;

  int? _selectedGroupId;
  ServicePriceSize? _selectedSize;
  final Map<int, int> _addonQuantities = {};

  late DateTime _selectedDate;
  late TimeOfDay _selectedTime;

  bool _loadingProfile = true;
  bool _loadingQuote = false;
  bool _submitting = false;

  int _quoteRequestId = 0;

  static const List<TimeOfDay> _quickTimes = [
    TimeOfDay(hour: 8, minute: 0),
    TimeOfDay(hour: 10, minute: 0),
    TimeOfDay(hour: 13, minute: 0),
    TimeOfDay(hour: 15, minute: 0),
    TimeOfDay(hour: 17, minute: 0),
  ];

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
    final nowWib = DateTime.now().toUtc().add(const Duration(hours: 7));
    if (nowWib.hour >= 16) {
      _selectedDate = DateTime(nowWib.year, nowWib.month, nowWib.day + 1);
      _selectedTime = const TimeOfDay(hour: 9, minute: 0);
    } else {
      _selectedDate = DateTime(nowWib.year, nowWib.month, nowWib.day);
      final nextHour = (nowWib.hour + 2).clamp(8, 18);
      _selectedTime = TimeOfDay(hour: nextHour, minute: 0);
    }

    if (_priceGroups.isNotEmpty) {
      final firstGroup = _priceGroups.first;
      _selectedGroupId = firstGroup.propertyTypeId;

      if (firstGroup.sizes.isNotEmpty) {
        _selectedSize = firstGroup.sizes.first;
      }
    }

    _loadProfile();

    if (_selectedSize != null) {
      _refreshQuote();
    }
  }

  @override
  void dispose() {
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
        // CR-22: Otomatis mengisi kartu alamat dari alamat utama saat registrasi!
        if (profile?.primaryAddress != null) {
          _selectedAddress = profile!.primaryAddress;
        }
        _loadingProfile = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _loadingProfile = false);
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

  void _selectQuickDate(DateTime date) {
    setState(() => _selectedDate = DateUtils.dateOnly(date));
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

  Future<void> _pickFlexibleTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: _selectedTime,
      helpText: 'Pilih Jam Kedatangan (08:00 – 18:00 WIB)',
      builder: (context, child) {
        return MediaQuery(
          data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: true),
          child: child!,
        );
      },
    );

    if (picked == null || !mounted) return;

    final totalMinutes = picked.hour * 60 + picked.minute;
    // Operasional 08:00 - 20:00 WIB, dengan pengerjaan ~2 jam maka mulai maksimal pukul 18:00 WIB.
    if (totalMinutes < 8 * 60 || totalMinutes > 18 * 60) {
      _showMessage(
        'Pilih jam kedatangan antara 08:00 hingga 18:00 WIB (operasional s/d 20:00 WIB).',
      );
      return;
    }

    setState(() => _selectedTime = picked);
  }

  Future<void> _openShopeeAddressPicker() async {
    final isGuest = _profile == null;

    if (isGuest && _selectedAddress == null) {
      final created = await Navigator.push<CustomerAddress>(
        context,
        MaterialPageRoute(
          builder: (_) => const AddressFormPage(isGuest: true),
        ),
      );
      if (created != null && mounted) {
        setState(() => _selectedAddress = created);
      }
      return;
    }

    final chosen = await Navigator.push<CustomerAddress>(
      context,
      MaterialPageRoute(
        builder: (_) => AddressPickerPage(
          initialSelected: _selectedAddress,
          isGuest: isGuest,
        ),
      ),
    );

    if (chosen != null && mounted) {
      setState(() => _selectedAddress = chosen);
    }
  }

  DateTime _buildScheduledWibInstant() {
    // Bangun instan UTC dari komponen tanggal & jam WIB (UTC+7).
    return DateTime.utc(
      _selectedDate.year,
      _selectedDate.month,
      _selectedDate.day,
      _selectedTime.hour,
      _selectedTime.minute,
    ).subtract(const Duration(hours: 7));
  }

  String _formatTimeOfDay(TimeOfDay t) {
    final h = t.hour.toString().padLeft(2, '0');
    final m = t.minute.toString().padLeft(2, '0');
    return '$h:$m';
  }

  String _formatEstimatedFinish(TimeOfDay t) {
    final duration = widget.detail.durationMinutes > 0
        ? widget.detail.durationMinutes
        : 120;
    final total = t.hour * 60 + t.minute + duration;
    final endH = (total ~/ 60).toString().padLeft(2, '0');
    final endM = (total % 60).toString().padLeft(2, '0');
    return '$endH:$endM';
  }

  void _showMessage(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _submitOrder() async {
    if (_selectedSize == null) {
      _showMessage('Pilih ukuran properti terlebih dahulu.');
      return;
    }

    if (_selectedAddress == null) {
      _showMessage('Pilih atau isi alamat pengerjaan terlebih dahulu.');
      await _openShopeeAddressPicker();
      return;
    }

    final addr = _selectedAddress!;
    final scheduledInstant = _buildScheduledWibInstant();

    setState(() => _submitting = true);

    try {
      final result = await _bookingService.createOrder(
        serviceId: widget.detail.id,
        propertySizeId: _selectedSize!.propertySizeId,
        addonQuantities: Map<int, int>.from(_addonQuantities),
        scheduledAt: scheduledInstant,
        customerName: addr.recipientName,
        customerPhone: addr.recipientPhone,
        serviceAddress: addr.combinedServiceAddress,
        customerAddressId: addr.id,
        addressNotes: _addressNotesController.text,
        customerNote: _customerNoteController.text,
      );

      if (!mounted) return;
      setState(() => _submitting = false);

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
      appBar: AppBar(title: const Text('Checkout Pesanan')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
        children: [
          // 1. Kartu Alamat Gaya Shopee paling atas (persis pengalaman Checkout Shopee)
          _buildShopeeAddressCard(),
          const SizedBox(height: 14),
          // 2. Layanan & Ukuran Properti
          _buildCompactHeader(),
          const SizedBox(height: 14),
          _buildPropertySection(),
          const SizedBox(height: 14),
          // 3. Jadwal Kedatangan Fleksibel (08:00 - 20:00 WIB + info durasi ~2 jam)
          _buildFlexibleScheduleSection(),
          const SizedBox(height: 14),
          // 4. Patokan & Catatan Opsional
          _buildNotesSection(),
        ],
      ),
      bottomNavigationBar: _buildStickyBottomBar(),
    );
  }

  Widget _buildShopeeAddressCard() {
    if (_loadingProfile) {
      return const Card(
        child: Padding(
          padding: EdgeInsets.all(20),
          child: Center(child: LinearProgressIndicator()),
        ),
      );
    }

    final addr = _selectedAddress;

    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: _openShopeeAddressPicker,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: addr == null
              ? Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: AppColors.mintTint,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Icon(
                        Icons.add_location_alt_outlined,
                        color: AppColors.forestDeep,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Tambah Alamat Pengerjaan',
                            style: Theme.of(context).textTheme.labelLarge,
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'Ketuk untuk mengisi penerima & lokasi rumah',
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ),
                    const Icon(
                      Icons.chevron_right_rounded,
                      color: AppColors.mutedStone,
                    ),
                  ],
                )
              : Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Padding(
                      padding: EdgeInsets.only(top: 2),
                      child: Icon(
                        Icons.location_on_rounded,
                        color: AppColors.emeraldActive,
                        size: 22,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Wrap(
                            crossAxisAlignment: WrapCrossAlignment.center,
                            spacing: 6,
                            children: [
                              Text(
                                addr.recipientName,
                                style: Theme.of(context).textTheme.labelLarge,
                              ),
                              Text(
                                '(${addr.recipientPhone})',
                                style: AppTheme.mono(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w500,
                                  color: AppColors.mutedStone,
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 6,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: AppColors.mintTint,
                                  borderRadius: BorderRadius.circular(4),
                                ),
                                child: Text(
                                  addr.label,
                                  style: const TextStyle(
                                    fontSize: 10,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.forestDeep,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          Text(
                            addr.fullAddress,
                            style: Theme.of(context).textTheme.bodyMedium,
                          ),
                          if (addr.regionLine.isNotEmpty) ...[
                            const SizedBox(height: 2),
                            Text(
                              addr.regionLine,
                              style: Theme.of(context).textTheme.bodySmall
                                  ?.copyWith(color: AppColors.charcoalSlate),
                            ),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(width: 6),
                    const Padding(
                      padding: EdgeInsets.only(top: 16),
                      child: Icon(
                        Icons.chevron_right_rounded,
                        color: AppColors.mutedStone,
                      ),
                    ),
                  ],
                ),
        ),
      ),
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
              width: 62,
              height: 62,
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
                    'Mitra Terverifikasi · Durasi ± 2 jam',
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

  Widget _buildFlexibleScheduleSection() {
    final today = DateUtils.dateOnly(DateTime.now());
    final quickDates = List.generate(5, (i) => today.add(Duration(days: i)));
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
          SizedBox(
            height: 62,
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
          // Pemilih Jam Fleksibel (08:00 - 20:00 WIB)
          InkWell(
            borderRadius: BorderRadius.circular(14),
            onTap: _pickFlexibleTime,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
              decoration: BoxDecoration(
                color: AppColors.mintTint.withValues(alpha: 0.45),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppColors.emeraldActive),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.access_time_filled_rounded,
                    color: AppColors.forestDeep,
                    size: 22,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Jam Kedatangan Mitra (Fleksibel)',
                          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: AppColors.forestDeep,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${_formatTimeOfDay(_selectedTime)} WIB  (est. selesai ${_formatEstimatedFinish(_selectedTime)} WIB)',
                          style: AppTheme.mono(
                            fontSize: 14,
                            color: AppColors.forestDeep,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.forestDeep,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Text(
                      'Pilih Jam',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: _quickTimes.map((time) {
              final selected =
                  time.hour == _selectedTime.hour &&
                  time.minute == _selectedTime.minute;
              return ChoiceChip(
                label: Text(
                  _formatTimeOfDay(time),
                  style: AppTheme.mono(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: selected
                        ? AppColors.forestDeep
                        : AppColors.charcoalSlate,
                  ),
                ),
                selected: selected,
                onSelected: (_) => setState(() => _selectedTime = time),
              );
            }).toList(),
          ),
          const SizedBox(height: 12),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: AppColors.surfaceSand.withValues(alpha: 0.7),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.info_outline_rounded,
                  size: 16,
                  color: AppColors.mutedStone,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Pengerjaan kurang lebih 2 jam · Jam operasional layanan pukul 08:00 – 20:00 WIB.',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: AppColors.charcoalSlate,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNotesSection() {
    return _sectionCard(
      title: 'Catatan Tambahan',
      child: Column(
        children: [
          TextField(
            controller: _addressNotesController,
            decoration: const InputDecoration(
              labelText: 'Patokan rumah (opsional)',
              hintText: 'Contoh: Pagar hitam samping warung',
              prefixIcon: Icon(Icons.signpost_outlined),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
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
                    'Total Pembayaran',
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
