import 'package:flutter/material.dart';
import 'package:core/core.dart';

import '../service/booking_service.dart';
import '../service/catalog_service.dart';
import '../service/customer_address_service.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import 'address_picker_page.dart';
import 'widgets/service_visuals.dart';

class BookingPage extends StatefulWidget {
  final ServiceDetail detail;
  final String? categoryName;
  final List<ServiceItem> categoryServices;
  final CatalogService? catalogService;

  const BookingPage({
    super.key,
    required this.detail,
    this.categoryName,
    this.categoryServices = const [],
    this.catalogService,
  });

  @override
  State<BookingPage> createState() => _BookingPageState();
}

class _BookingPageState extends State<BookingPage> {
  final _bookingService = BookingService();
  final _addressService = CustomerAddressService();
  late final CatalogService _catalogService;

  final _addressNotesController = TextEditingController();
  final _customerNoteController = TextEditingController();

  late ServiceDetail _activeDetail;
  final Map<int, ServiceDetail> _detailCache = {};
  List<ServiceItem> _availableServices = [];

  CustomerProfile? _profile;
  CustomerAddress? _selectedAddress;
  OrderQuote? _quote;

  int? _selectedGroupId;
  ServicePriceSize? _selectedSize;
  final Map<int, int> _addonQuantities = {};

  late DateTime _selectedDate;
  late TimeOfDay _selectedTime;

  bool _isAuthenticated = false;
  bool _loadingProfile = true;
  bool _switchingService = false;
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

  List<ServicePriceGroup> get _priceGroups => _activeDetail.prices;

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
    _catalogService = widget.catalogService ?? CatalogService();
    _activeDetail = widget.detail;
    _detailCache[widget.detail.id] = widget.detail;
    _availableServices = List<ServiceItem>.from(widget.categoryServices);

    final nowWib = DateTime.now().toUtc().add(const Duration(hours: 7));
    if (nowWib.hour >= 16) {
      _selectedDate = DateTime(nowWib.year, nowWib.month, nowWib.day + 1);
      _selectedTime = const TimeOfDay(hour: 9, minute: 0);
    } else {
      _selectedDate = DateTime(nowWib.year, nowWib.month, nowWib.day);
      final nextHour = (nowWib.hour + 2).clamp(8, 18);
      _selectedTime = TimeOfDay(hour: nextHour, minute: 0);
    }

    _syncInitialPropertySelection(_activeDetail);
    _initializeCheckoutData();
  }

  void _syncInitialPropertySelection(ServiceDetail detail) {
    final groups = detail.prices;
    if (groups.isEmpty) {
      _selectedGroupId = null;
      _selectedSize = null;
      return;
    }

    // Pertahankan jenis properti & ukuran sebelumnya bila masih tersedia pada jasa baru.
    final matchingGroup = groups
        .where((g) => g.propertyTypeId == _selectedGroupId)
        .firstOrNull;
    final chosenGroup = matchingGroup ?? groups.first;
    _selectedGroupId = chosenGroup.propertyTypeId;

    if (chosenGroup.sizes.isEmpty) {
      _selectedSize = null;
    } else {
      final matchingSize = chosenGroup.sizes
          .where((s) => s.propertySizeId == _selectedSize?.propertySizeId)
          .firstOrNull;
      _selectedSize = matchingSize ?? chosenGroup.sizes.first;
    }
  }

  Future<void> _initializeCheckoutData() async {
    await _loadProfileAndAddress();
    if (!mounted) return;

    if (_availableServices.isEmpty && _activeDetail.categoryId > 0) {
      try {
        final siblings = await _catalogService.getServices(
          categoryId: _activeDetail.categoryId,
        );
        if (mounted && siblings.isNotEmpty) {
          setState(() => _availableServices = siblings);
        }
      } catch (_) {}
    }

    if (_selectedSize != null && mounted) {
      await _refreshQuote();
    }
  }

  @override
  void dispose() {
    _addressNotesController.dispose();
    _customerNoteController.dispose();
    super.dispose();
  }

  Future<void> _loadProfileAndAddress() async {
    final token = await UserInfo.getToken();
    final hasToken = token != null && token.isNotEmpty;

    if (!hasToken) {
      if (!mounted) return;
      setState(() {
        _isAuthenticated = false;
        _loadingProfile = false;
      });
      return;
    }

    setState(() => _isAuthenticated = true);

    CustomerProfile? loadedProfile;
    CustomerAddress? loadedAddress;

    try {
      loadedProfile = await _bookingService.getCustomerProfile();
      loadedAddress = loadedProfile?.primaryAddress;
    } on ApiException catch (e) {
      if (e.statusCode == 401 || e.statusCode == 403) {
        await UserInfo.clearToken();
        if (!mounted) return;
        setState(() {
          _isAuthenticated = false;
          _profile = null;
          _selectedAddress = null;
          _loadingProfile = false;
        });
        return;
      }
    } catch (_) {}

    // Cadangan: ambil langsung dari buku alamat /api/customer/addresses jika primary_address belum terisi.
    if (loadedAddress == null) {
      try {
        final addresses = await _addressService.getAddresses();
        if (addresses.isNotEmpty) {
          loadedAddress = addresses.first;
        }
      } catch (_) {}
    }

    if (!mounted) return;
    setState(() {
      _profile = loadedProfile;
      if (loadedAddress != null) {
        _selectedAddress = loadedAddress;
      }
      _loadingProfile = false;
    });
  }

  Future<void> _switchService(ServiceItem item) async {
    if (item.id == _activeDetail.id || _switchingService) return;

    setState(() => _switchingService = true);

    try {
      final detail =
          _detailCache[item.id] ??
          await _catalogService.getServiceDetail(item.id);
      _detailCache[item.id] = detail;

      if (!mounted) return;

      setState(() {
        _activeDetail = detail;
        _addonQuantities.clear();
        _syncInitialPropertySelection(detail);
        _switchingService = false;
      });

      await _refreshQuote();
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _switchingService = false);
      _showMessage(e.message);
    } catch (_) {
      if (!mounted) return;
      setState(() => _switchingService = false);
      _showMessage('Gagal memuat detail layanan terpilih.');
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
        serviceId: _activeDetail.id,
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
    if (totalMinutes < 8 * 60 || totalMinutes > 18 * 60) {
      _showMessage(
        'Pilih jam kedatangan antara 08:00 hingga 18:00 WIB (operasional s/d 20:00 WIB).',
      );
      return;
    }

    setState(() => _selectedTime = picked);
  }

  Future<void> _openShopeeAddressPicker() async {
    final isGuest = !_isAuthenticated;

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
          defaultRecipientName: _profile?.fullName,
          defaultRecipientPhone: _profile?.phone,
        ),
      ),
    );

    if (chosen != null && mounted) {
      setState(() => _selectedAddress = chosen);
    }
  }

  DateTime _buildScheduledWibInstant() {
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
    final duration = _activeDetail.durationMinutes > 0
        ? _activeDetail.durationMinutes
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
        serviceId: _activeDetail.id,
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
          // 1. Pemilihan Layanan Jasa di dalam kategori (Revisi CustAPP #1)
          _buildServiceSelectionSection(),
          const SizedBox(height: 14),
          // 2. Pilih Ukuran Properti
          _buildPropertySection(),
          const SizedBox(height: 14),
          // 3. Jadwal Kedatangan Fleksibel (08:00 - 20:00 WIB)
          _buildFlexibleScheduleSection(),
          const SizedBox(height: 14),
          // 4. Alamat Pengerjaan diletakkan SETELAH Jadwal Kedatangan (Revisi CustAPP #2)
          _buildShopeeAddressCard(),
          const SizedBox(height: 14),
          // 5. Patokan & Catatan Opsional
          _buildNotesSection(),
        ],
      ),
      bottomNavigationBar: _buildStickyBottomBar(),
    );
  }

  Widget _buildServiceSelectionSection() {
    final visualName = widget.categoryName ?? _activeDetail.serviceName;
    final asset = ServiceVisuals.assetForServiceName(visualName);

    return _sectionCard(
      title: 'Pilih Layanan Jasa',
      trailing: _switchingService
          ? const SizedBox(
              width: 16,
              height: 16,
              child: CircularProgressIndicator(strokeWidth: 2),
            )
          : null,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              AppIllustration(
                assetPath: asset,
                width: 54,
                height: 54,
                borderRadius: BorderRadius.circular(12),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (widget.categoryName != null &&
                        widget.categoryName!.trim().isNotEmpty)
                      Text(
                        widget.categoryName!,
                        style: AppTheme.mono(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: AppColors.emeraldActive,
                        ),
                      ),
                    Text(
                      _activeDetail.serviceName,
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    Text(
                      'Mitra Terverifikasi · Durasi ± 2 jam',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: AppColors.mutedStone,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (_availableServices.length > 1) ...[
            const SizedBox(height: 14),
            const Divider(height: 1),
            const SizedBox(height: 12),
            Text(
              'Jenis layanan yang tersedia pada katalog ini:',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: AppColors.mutedStone,
              ),
            ),
            const SizedBox(height: 8),
            ..._availableServices.map((item) {
              final selected = item.id == _activeDetail.id;
              return Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: InkWell(
                  borderRadius: BorderRadius.circular(12),
                  onTap: () => _switchService(item),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color: selected
                          ? AppColors.mintTint.withValues(alpha: 0.6)
                          : AppColors.surfaceSand.withValues(alpha: 0.4),
                      borderRadius: BorderRadius.circular(12),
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
                          size: 19,
                          color: selected
                              ? AppColors.emeraldActive
                              : AppColors.mutedStone,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            item.serviceName,
                            style: Theme.of(context).textTheme.labelLarge,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            }),
          ],
        ],
      ),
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

    return _sectionCard(
      title: 'Alamat Pengerjaan',
      trailing: TextButton(
        onPressed: _openShopeeAddressPicker,
        child: Text(addr == null ? 'Pilih / Tambah' : 'Ubah'),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: _openShopeeAddressPicker,
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: addr == null
                ? AppColors.surfaceSand.withValues(alpha: 0.55)
                : AppColors.mintTint.withValues(alpha: 0.35),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: addr == null
                  ? AppColors.borderHairline
                  : AppColors.emeraldActive,
            ),
          ),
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
                            'Ketuk untuk memilih atau mengisi alamat rumah Anda',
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
                      padding: EdgeInsets.only(top: 14),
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
