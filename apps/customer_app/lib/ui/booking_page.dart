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
  final ServiceDetail? detail;
  final ServiceItem? initialService;
  final String? categoryName;
  final String? categoryImageUrl;
  final List<ServiceItem> categoryServices;
  final CatalogService? catalogService;
  final BookingService? bookingService;
  final DateTime? nowOverride;

  const BookingPage({
    super.key,
    this.detail,
    this.initialService,
    this.categoryName,
    this.categoryImageUrl,
    this.categoryServices = const [],
    this.catalogService,
    this.bookingService,
    this.nowOverride,
  }) : assert(
         detail != null || initialService != null,
         'BookingPage memerlukan detail atau initialService.',
       );

  @override
  State<BookingPage> createState() => _BookingPageState();
}

class _BookingPageState extends State<BookingPage> {
  static const int _maxSelectedServices = 3;

  late final BookingService _bookingService;
  final _addressService = CustomerAddressService();
  late final CatalogService _catalogService;

  final _addressNotesController = TextEditingController();
  final _customerNoteController = TextEditingController();

  ServiceDetail? _activeDetail;
  final Map<int, ServiceDetail> _detailCache = {};
  List<ServiceItem> _availableServices = [];
  final List<int> _selectedServiceIds = [];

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
  bool _loadingInitialDetail = false;
  String? _initialDetailError;
  bool _switchingService = false;
  bool _loadingQuote = false;
  bool _submitting = false;

  int _quoteRequestId = 0;

  DateTime get _nowWib =>
      widget.nowOverride ?? DateTime.now().toUtc().add(const Duration(hours: 7));

  List<ServicePriceGroup> get _priceGroups => _activeDetail?.prices ?? const [];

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
    _bookingService = widget.bookingService ?? BookingService();
    _availableServices = widget.categoryServices.isNotEmpty
        ? List<ServiceItem>.from(widget.categoryServices)
        : (widget.initialService != null ? [widget.initialService!] : []);

    final nowWib = _nowWib;
    if (nowWib.hour >= 16) {
      _selectedDate = DateTime(nowWib.year, nowWib.month, nowWib.day + 1);
      _selectedTime = const TimeOfDay(hour: 9, minute: 0);
    } else {
      _selectedDate = DateTime(nowWib.year, nowWib.month, nowWib.day);
      final nextHour = (nowWib.hour + 2).clamp(8, 18);
      _selectedTime = TimeOfDay(hour: nextHour, minute: 0);
    }

    _loadProfileAndAddress();

    // CR-36: Layanan dan jenis/ukuran properti dimulai kosong (belum terpilih).
    // Detail layanan awal tetap dimuat di balik layar sebagai referensi kategori & daftar ukuran.
    if (widget.detail != null) {
      final detail = widget.detail!;
      _activeDetail = detail;
      _detailCache[detail.id] = detail;
      _ensureFallbackAvailableService(detail);
      _loadCategoryServicesIfNeeded(detail);
    } else {
      _loadingInitialDetail = true;
      _loadInitialDetail();
    }
  }

  void _ensureFallbackAvailableService(ServiceDetail detail) {
    if (_availableServices.isNotEmpty) return;
    _availableServices = [
      ServiceItem(
        id: detail.id,
        categoryId: detail.categoryId,
        serviceName: detail.serviceName,
        description: detail.description,
        durationMinutes: detail.durationMinutes,
        startingPrice: _minPriceInDetail(detail),
      ),
    ];
  }

  Future<void> _loadInitialDetail() async {
    final service = widget.initialService;
    if (service == null) return;

    setState(() {
      _loadingInitialDetail = true;
      _initialDetailError = null;
    });

    try {
      final detail = await _catalogService.getServiceDetail(service.id);
      if (!mounted) return;

      _detailCache[detail.id] = detail;
      setState(() {
        _activeDetail = detail;
        _ensureFallbackAvailableService(detail);
        _loadingInitialDetail = false;
      });

      await _loadCategoryServicesIfNeeded(detail);
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() {
        _initialDetailError = error.message;
        _loadingInitialDetail = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _initialDetailError =
            'Gagal memuat detail layanan. Periksa koneksi Anda lalu coba lagi.';
        _loadingInitialDetail = false;
      });
    }
  }

  Future<void> _loadCategoryServicesIfNeeded(ServiceDetail detail) async {
    if (widget.categoryServices.isEmpty && detail.categoryId > 0) {
      try {
        final siblings = await _catalogService.getServices(
          categoryId: detail.categoryId,
        );
        if (mounted && siblings.isNotEmpty) {
          setState(() => _availableServices = siblings);
        }
      } catch (_) {}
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

  int get _estimatedDurationMinutes {
    if (_selectedServiceIds.isEmpty) {
      return 120;
    }
    if (_quote != null && _quote!.durationMinutes > 0) {
      return _quote!.durationMinutes;
    }
    final primaryDetail =
        _detailCache[_selectedServiceIds.first] ?? _activeDetail;
    final base = (primaryDetail?.durationMinutes ?? 0) > 0
        ? primaryDetail!.durationMinutes
        : 120;
    final count = _selectedServiceIds.length;
    if (count <= 1) return base;
    return (base + (count - 1) * 30).clamp(60, 240);
  }

  String _formatEstimatedDuration(int minutes) {
    if (minutes % 60 == 0) {
      return '±${minutes ~/ 60} jam';
    }
    if (minutes % 30 == 0) {
      final wholeHours = minutes ~/ 60;
      return wholeHours > 0 ? '±$wholeHours,5 jam' : '±$minutes menit';
    }
    return '±$minutes menit';
  }

  int? _minPriceInDetail(ServiceDetail? detail) {
    if (detail == null) return null;
    int? minPrice;
    for (final group in detail.prices) {
      for (final size in group.sizes) {
        if (size.price > 0 && (minPrice == null || size.price < minPrice)) {
          minPrice = size.price;
        }
      }
    }
    return minPrice;
  }

  int? _findSizePriceInDetail(ServiceDetail? detail, int propertySizeId) {
    if (detail == null) return null;
    for (final group in detail.prices) {
      for (final size in group.sizes) {
        if (size.propertySizeId == propertySizeId) {
          return size.price;
        }
      }
    }
    return null;
  }

  int? _priceForSelectedServicesAtSize(int propertySizeId) {
    if (_selectedServiceIds.isEmpty) return null;

    var total = 0;
    var foundAll = true;
    for (final serviceId in _selectedServiceIds) {
      final price = _findSizePriceInDetail(
        _detailCache[serviceId],
        propertySizeId,
      );
      if (price == null) {
        foundAll = false;
        break;
      }
      total += price;
    }

    if (foundAll) return total;

    if (_quote != null && _quote!.propertySizeId == propertySizeId) {
      return _quote!.pricing.servicePrice;
    }
    return null;
  }

  List<String> get _selectedServiceNames {
    if (_selectedServiceIds.isEmpty) {
      return const [];
    }
    final names = <String>[];
    for (final id in _selectedServiceIds) {
      final fromList = _availableServices.where((s) => s.id == id).firstOrNull;
      if (fromList != null) {
        names.add(fromList.serviceName);
      } else if (_detailCache[id] != null) {
        names.add(_detailCache[id]!.serviceName);
      }
    }
    return names;
  }

  Future<void> _toggleService(ServiceItem item) async {
    final currentDetail = _activeDetail;
    if (currentDetail == null || _switchingService) return;

    final alreadySelected = _selectedServiceIds.contains(item.id);

    if (alreadySelected) {
      final nextIds = List<int>.from(_selectedServiceIds)..remove(item.id);

      // Izinkan kembali ke kondisi 0 layanan terpilih tanpa menyentuh pilihan properti.
      if (nextIds.isEmpty) {
        _quoteRequestId++;
        setState(() {
          _selectedServiceIds.clear();
          _addonQuantities.clear();
          _quote = null;
          _loadingQuote = false;
        });
        return;
      }

      final nextPrimaryId = nextIds.first;
      setState(() => _switchingService = true);

      try {
        final primaryDetail =
            _detailCache[nextPrimaryId] ??
            await _catalogService.getServiceDetail(nextPrimaryId);
        _detailCache[nextPrimaryId] = primaryDetail;

        if (!mounted) return;
        setState(() {
          _selectedServiceIds
            ..clear()
            ..addAll(nextIds);
          _activeDetail = primaryDetail;
          _addonQuantities.clear();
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
        _showMessage('Gagal memperbarui pilihan layanan.');
      }
      return;
    }

    if (_selectedServiceIds.length >= _maxSelectedServices) {
      _showMessage(
        'Maksimal $_maxSelectedServices layanan jasa dalam satu pesanan.',
      );
      return;
    }

    setState(() => _switchingService = true);

    try {
      final detail =
          _detailCache[item.id] ??
          await _catalogService.getServiceDetail(item.id);
      _detailCache[item.id] = detail;

      if (!mounted) return;

      // CR-36: Jangan auto-memilih jenis/ukuran properti saat layanan diketuk.
      // Jika ukuran sudah dipilih sebelumnya namun tidak didukung layanan baru, reset ke null dengan pesan ramah.
      final currentSizeId = _selectedSize?.propertySizeId;
      final sizeIncompatible =
          currentSizeId != null &&
          _findSizePriceInDetail(detail, currentSizeId) == null;

      setState(() {
        final wasEmpty = _selectedServiceIds.isEmpty;
        _selectedServiceIds.add(item.id);
        if (wasEmpty) {
          _activeDetail = detail;
          if (_selectedGroupId != null &&
              !detail.prices.any((g) => g.propertyTypeId == _selectedGroupId)) {
            _selectedGroupId = null;
          }
        }
        if (sizeIncompatible) {
          _selectedSize = null;
          _quote = null;
        }
        _switchingService = false;
      });

      if (sizeIncompatible) {
        _showMessage(
          'Ukuran properti sebelumnya tidak tersedia untuk layanan ini. Silakan pilih ukuran kembali.',
        );
      } else {
        await _refreshQuote();
      }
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

    if (_selectedServiceIds.isEmpty || size == null) {
      setState(() {
        _quote = null;
        _loadingQuote = false;
      });
      return;
    }

    final idsToQuote = List<int>.from(_selectedServiceIds);
    setState(() => _loadingQuote = true);

    try {
      final quote = await _bookingService.getQuote(
        serviceId: idsToQuote.first,
        serviceIds: idsToQuote,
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
    if (_selectedGroupId == groupId) return;

    // CR-36: Memilih jenis properti menampilkan daftar ukuran dengan radio masih kosong.
    _quoteRequestId++;
    setState(() {
      _selectedGroupId = groupId;
      _selectedSize = null;
      _quote = null;
      _loadingQuote = false;
    });
  }

  void _onSizeChanged(ServicePriceSize size) {
    setState(() => _selectedSize = size);
    _refreshQuote();
  }

  Future<void> _pickDate() async {
    final today = DateUtils.dateOnly(_nowWib);
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate.isBefore(today) ? today : _selectedDate,
      firstDate: today,
      lastDate: today.add(const Duration(days: 60)),
    );

    if (picked == null || !mounted) return;
    setState(() => _selectedDate = DateUtils.dateOnly(picked));
  }

  String _formatCompactDate(DateTime date) {
    const dayNames = ['Min', 'Sen', 'Sel', 'Rab', 'Kam', 'Jum', 'Sab'];
    const monthNames = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'Mei',
      'Jun',
      'Jul',
      'Agu',
      'Sep',
      'Okt',
      'Nov',
      'Des',
    ];
    final dayLabel = dayNames[date.weekday % 7];
    final monthLabel = monthNames[date.month - 1];
    return '$dayLabel, ${date.day} $monthLabel ${date.year}';
  }

  Future<void> _pickFlexibleTime() async {
    final duration = _estimatedDurationMinutes;
    final maxStartTotalMinutes = (20 * 60) - duration;
    final maxStartH = (maxStartTotalMinutes ~/ 60).toString().padLeft(2, '0');
    final maxStartM = (maxStartTotalMinutes % 60).toString().padLeft(2, '0');

    final picked = await showTimePicker(
      context: context,
      initialTime: _selectedTime,
      helpText: 'Pilih Jam Kedatangan (08:00 – $maxStartH:$maxStartM WIB)',
      builder: (context, child) {
        return MediaQuery(
          data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: true),
          child: child!,
        );
      },
    );

    if (picked == null || !mounted) return;

    final totalMinutes = picked.hour * 60 + picked.minute;
    if (totalMinutes < 8 * 60 || totalMinutes > maxStartTotalMinutes) {
      _showMessage(
        'Pilih jam kedatangan antara 08:00 hingga $maxStartH:$maxStartM WIB (operasional s/d 20:00 WIB).',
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
    final duration = _estimatedDurationMinutes;
    final total = t.hour * 60 + t.minute + duration;
    final endH = (total ~/ 60).toString().padLeft(2, '0');
    final endM = (total % 60).toString().padLeft(2, '0');
    return '$endH:$endM';
  }

  void _showMessage(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  void _showWarning(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          backgroundColor: const Color(0xFFB45309),
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          content: Row(
            children: [
              const Icon(
                Icons.warning_amber_rounded,
                color: Colors.white,
                size: 20,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  message,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ),
      );
  }

  Future<void> _showPropertySizeGuideDialog() async {
    await showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          titlePadding: const EdgeInsets.fromLTRB(20, 20, 20, 10),
          contentPadding: const EdgeInsets.fromLTRB(20, 4, 20, 16),
          actionsPadding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
          title: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(7),
                decoration: BoxDecoration(
                  color: AppColors.mintTint,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(
                  Icons.info_outline_rounded,
                  size: 18,
                  color: AppColors.forestDeep,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Panduan Ukuran Properti',
                  style: Theme.of(dialogContext).textTheme.titleMedium,
                ),
              ),
            ],
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Gunakan perkiraan luas bangunan berikut sebagai acuan memilih ukuran properti:',
                  style: Theme.of(dialogContext).textTheme.bodySmall?.copyWith(
                    color: AppColors.mutedStone,
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 14),
                _buildSizeGuideGroup(
                  dialogContext,
                  icon: Icons.home_outlined,
                  title: 'Rumah',
                  items: const [
                    ('Rumah Kecil', '± < 60 m² (tipe 21–45, 1–2 kamar tidur)'),
                    ('Rumah Sedang', '± 60–120 m² (tipe 45–90, 2–3 kamar tidur)'),
                    (
                      'Rumah Besar',
                      '> 120 m² (tipe > 90 / 2 lantai, ≥ 4 kamar tidur)',
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                _buildSizeGuideGroup(
                  dialogContext,
                  icon: Icons.apartment_outlined,
                  title: 'Apartemen',
                  items: const [
                    ('Apartemen Kecil', '± < 35 m² (Studio / 1 kamar tidur)'),
                    ('Apartemen Sedang', '± 35–65 m² (2 kamar tidur)'),
                    (
                      'Apartemen Besar',
                      '> 65 m² (≥ 3 kamar tidur / unit besar)',
                    ),
                  ],
                ),
              ],
            ),
          ),
          actions: [
            FilledButton(
              style: FilledButton.styleFrom(
                minimumSize: const Size(0, 40),
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 10,
                ),
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text('Mengerti'),
            ),
          ],
        );
      },
    );
  }

  Widget _buildSizeGuideGroup(
    BuildContext context, {
    required IconData icon,
    required String title,
    required List<(String, String)> items,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.canvasCream,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.borderHairline),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 16, color: AppColors.forestDeep),
              const SizedBox(width: 6),
              Text(
                title,
                style: Theme.of(context).textTheme.labelLarge?.copyWith(
                  color: AppColors.forestDeep,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          ...items.map(
            (entry) => Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    entry.$1,
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                      fontSize: 12.5,
                    ),
                  ),
                  Text(
                    entry.$2,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: AppColors.mutedStone,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _submitOrder() async {
    final detail = _activeDetail;
    if (detail == null) return;

    if (_selectedServiceIds.isEmpty) {
      _showWarning('Pilih minimal 1 layanan jasa terlebih dahulu.');
      return;
    }

    if (_selectedSize == null) {
      _showWarning('Pilih ukuran properti terlebih dahulu.');
      return;
    }

    if (_selectedAddress == null) {
      _showWarning('Pilih atau isi alamat pengerjaan terlebih dahulu.');
      await _openShopeeAddressPicker();
      return;
    }

    final addr = _selectedAddress!;
    final scheduledInstant = _buildScheduledWibInstant();

    setState(() => _submitting = true);

    final selectedIds = List<int>.from(_selectedServiceIds);

    try {
      final result = await _bookingService.createOrder(
        serviceId: selectedIds.first,
        serviceIds: selectedIds,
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
    final detail = _activeDetail;

    return Scaffold(
      backgroundColor: AppColors.canvasCream,
      appBar: AppBar(title: const Text('Checkout Pesanan')),
      body: detail == null
          ? _buildInitialLoadState()
          : ListView(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
              children: [
                // 1. Pemilihan Layanan Jasa di dalam kategori (Revisi CustAPP #1)
                _buildServiceSelectionSection(detail),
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
      bottomNavigationBar: detail == null ? null : _buildStickyBottomBar(),
    );
  }

  Widget _buildInitialLoadState() {
    if (_loadingInitialDetail) {
      final previewName =
          widget.categoryName?.trim().isNotEmpty == true
              ? widget.categoryName!
              : (widget.initialService?.serviceName ?? 'layanan');
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const CircularProgressIndicator(),
              const SizedBox(height: 14),
              Text(
                'Menyiapkan $previewName...',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: AppColors.mutedStone,
                ),
              ),
            ],
          ),
        ),
      );
    }

    if (_initialDetailError != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.all(16),
                decoration: const BoxDecoration(
                  color: AppColors.surfaceSand,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.wifi_off_outlined,
                  size: 32,
                  color: AppColors.mutedStone,
                ),
              ),
              const SizedBox(height: 14),
              Text(
                _initialDetailError!,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: AppColors.mutedStone,
                ),
              ),
              const SizedBox(height: 14),
              OutlinedButton(
                onPressed: _loadInitialDetail,
                child: const Text('Coba lagi'),
              ),
            ],
          ),
        ),
      );
    }

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.info_outline_rounded,
              size: 36,
              color: AppColors.mutedStone,
            ),
            const SizedBox(height: 12),
            Text(
              'Detail layanan belum tersedia.',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: AppColors.mutedStone,
              ),
            ),
            if (widget.initialService != null) ...[
              const SizedBox(height: 14),
              OutlinedButton(
                onPressed: _loadInitialDetail,
                child: const Text('Coba lagi'),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildServiceSelectionSection(ServiceDetail detail) {
    final visualName = widget.categoryName ?? detail.serviceName;
    final asset = ServiceVisuals.assetForServiceName(visualName);
    final fallbackIcon = ServiceVisuals.iconForServiceName(visualName);
    final selectedCount = _selectedServiceIds.length;
    final selectedNames = _selectedServiceNames;
    final durationLabel = _formatEstimatedDuration(_estimatedDurationMinutes);

    final headerTitle = selectedCount == 0
        ? 'Belum ada layanan dipilih'
        : selectedNames.length <= 1
        ? (selectedNames.isNotEmpty ? selectedNames.first : detail.serviceName)
        : '${selectedNames.first} +${selectedNames.length - 1} jasa lainnya';
    final headerSubtitle = selectedCount == 0
        ? 'Pilih 1 hingga $_maxSelectedServices layanan jasa di bawah ini'
        : 'Mitra Terverifikasi · Durasi $durationLabel';

    final quotedPriceByServiceId = <int, int>{
      for (final line in (_quote?.services ?? const <QuoteServiceLine>[]))
        line.serviceId: line.price,
    };

    return _sectionCard(
      title: 'Pilih Layanan Jasa',
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (_switchingService) ...[
            const SizedBox(
              width: 15,
              height: 15,
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
            const SizedBox(width: 8),
          ],
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
            decoration: BoxDecoration(
              color: selectedCount >= _maxSelectedServices
                  ? AppColors.forestDeep
                  : selectedCount == 0
                  ? AppColors.surfaceSand
                  : AppColors.mintTint,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              '$selectedCount / $_maxSelectedServices dipilih',
              style: AppTheme.mono(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: selectedCount >= _maxSelectedServices
                    ? Colors.white
                    : selectedCount == 0
                    ? AppColors.mutedStone
                    : AppColors.forestDeep,
              ),
            ),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              AppIllustration(
                assetPath: asset,
                imageUrl: widget.categoryImageUrl,
                fallbackIcon: fallbackIcon,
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
                      headerTitle,
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        color: selectedCount == 0
                            ? AppColors.mutedStone
                            : AppColors.charcoalSlate,
                      ),
                    ),
                    Text(
                      headerSubtitle,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: AppColors.mutedStone,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (_availableServices.isNotEmpty) ...[
            const SizedBox(height: 14),
            const Divider(height: 1),
            const SizedBox(height: 12),
            Text(
              'Pilih 1 hingga $_maxSelectedServices layanan jasa dalam katalog ini:',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: AppColors.mutedStone,
              ),
            ),
            const SizedBox(height: 8),
            ..._availableServices.map((item) {
              final selected = _selectedServiceIds.contains(item.id);
              final limitReached =
                  !selected && selectedCount >= _maxSelectedServices;
              final quotedPrice = quotedPriceByServiceId[item.id];
              final cachedSizePrice = _selectedSize != null
                  ? _findSizePriceInDetail(
                      _detailCache[item.id],
                      _selectedSize!.propertySizeId,
                    )
                  : null;
              final displayPrice =
                  quotedPrice ??
                  cachedSizePrice ??
                  (item.startingPrice != null && item.startingPrice! > 0
                      ? item.startingPrice
                      : null);
              final priceHint = displayPrice != null
                  ? AppFormatters.currency(displayPrice)
                  : null;

              return Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: InkWell(
                  borderRadius: BorderRadius.circular(12),
                  onTap: () => _toggleService(item),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color: selected
                          ? AppColors.mintTint.withValues(alpha: 0.6)
                          : AppColors.surfaceSand.withValues(
                              alpha: limitReached ? 0.25 : 0.4,
                            ),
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
                              ? Icons.check_box_rounded
                              : Icons.check_box_outline_blank_rounded,
                          size: 20,
                          color: selected
                              ? AppColors.emeraldActive
                              : (limitReached
                                    ? AppColors.borderHairline
                                    : AppColors.mutedStone),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            item.serviceName,
                            style: Theme.of(context).textTheme.labelLarge
                                ?.copyWith(
                                  color: limitReached
                                      ? AppColors.mutedStone
                                      : AppColors.charcoalSlate,
                                ),
                          ),
                        ),
                        if (priceHint != null) ...[
                          const SizedBox(width: 8),
                          Text(
                            priceHint,
                            style: AppTheme.mono(
                              fontSize: 12,
                              fontWeight: selected
                                  ? FontWeight.w700
                                  : FontWeight.w500,
                              color: selected
                                  ? AppColors.forestDeep
                                  : AppColors.mutedStone,
                            ),
                          ),
                        ],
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
      trailing: IconButton(
        onPressed: _showPropertySizeGuideDialog,
        tooltip: 'Panduan ukuran properti',
        icon: const Icon(
          Icons.info_outline_rounded,
          size: 20,
          color: AppColors.emeraldActive,
        ),
        visualDensity: VisualDensity.compact,
        constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
        padding: EdgeInsets.zero,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (_priceGroups.isNotEmpty) ...[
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
          if (_priceGroups.isEmpty)
            Text(
              'Ukuran belum tersedia.',
              style: Theme.of(context).textTheme.bodySmall,
            )
          else if (group == null)
            Text(
              'Pilih jenis properti untuk melihat pilihan ukuran.',
              style: Theme.of(
                context,
              ).textTheme.bodySmall?.copyWith(color: AppColors.mutedStone),
            )
          else if (group.sizes.isEmpty)
            Text(
              'Ukuran belum tersedia.',
              style: Theme.of(context).textTheme.bodySmall,
            )
          else
            ...group.sizes.map((size) {
              final selected =
                  _selectedSize?.propertySizeId == size.propertySizeId;
              final combinedPrice = _priceForSelectedServicesAtSize(
                size.propertySizeId,
              );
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
                        if (combinedPrice != null)
                          Text(
                            AppFormatters.currency(combinedPrice),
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
    final todayWib = DateUtils.dateOnly(_nowWib);
    final isToday = DateUtils.isSameDay(_selectedDate, todayWib);
    final dateText = _formatCompactDate(_selectedDate);
    final timeText = '${_formatTimeOfDay(_selectedTime)} WIB';
    final finishText = '${_formatEstimatedFinish(_selectedTime)} WIB';
    final durationText = _formatEstimatedDuration(_estimatedDurationMinutes);

    final dateField = _buildSchedulePickerColumn(
      label: 'Tanggal',
      onTap: _pickDate,
      icon: Icons.calendar_today_outlined,
      content: Row(
        children: [
          Flexible(
            child: Text(
              dateText,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.labelLarge?.copyWith(
                fontSize: 13,
                color: AppColors.charcoalSlate,
              ),
            ),
          ),
          if (isToday) ...[
            const SizedBox(width: 6),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
              decoration: BoxDecoration(
                color: AppColors.mintTint,
                borderRadius: BorderRadius.circular(20),
              ),
              child: const Text(
                'Hari ini',
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                  color: AppColors.forestDeep,
                ),
              ),
            ),
          ],
        ],
      ),
    );

    final timeField = _buildSchedulePickerColumn(
      label: 'Jam Kedatangan',
      onTap: _pickFlexibleTime,
      icon: Icons.access_time_rounded,
      content: Text(
        timeText,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: AppTheme.mono(
          fontSize: 13,
          fontWeight: FontWeight.w700,
          color: AppColors.charcoalSlate,
        ),
      ),
    );

    return _sectionCard(
      title: 'Jadwal Kedatangan',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          LayoutBuilder(
            builder: (context, constraints) {
              if (constraints.maxWidth >= 420) {
                return Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(flex: 11, child: dateField),
                    const SizedBox(width: 12),
                    Expanded(flex: 9, child: timeField),
                  ],
                );
              }
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  dateField,
                  const SizedBox(height: 12),
                  timeField,
                ],
              );
            },
          ),
          const SizedBox(height: 12),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Padding(
                padding: EdgeInsets.only(top: 1),
                child: Icon(
                  Icons.info_outline_rounded,
                  size: 15,
                  color: AppColors.mutedStone,
                ),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text.rich(
                  TextSpan(
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: AppColors.mutedStone,
                      height: 1.4,
                    ),
                    children: [
                      const TextSpan(text: 'Est. selesai '),
                      TextSpan(
                        text: finishText,
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          color: AppColors.charcoalSlate,
                        ),
                      ),
                      TextSpan(
                        text:
                            ' ($durationText)  ·  Jam operasional 08:00 – 20:00 WIB',
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSchedulePickerColumn({
    required String label,
    required VoidCallback onTap,
    required IconData icon,
    required Widget content,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
            color: AppColors.mutedStone,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 6),
        Material(
          color: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
            side: const BorderSide(color: AppColors.borderHairline),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            borderRadius: BorderRadius.circular(12),
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
              child: Row(
                children: [
                  Icon(icon, size: 17, color: AppColors.emeraldActive),
                  const SizedBox(width: 8),
                  Expanded(child: content),
                  const SizedBox(width: 4),
                  const Icon(
                    Icons.keyboard_arrow_down_rounded,
                    size: 18,
                    color: AppColors.mutedStone,
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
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
    final selectedCount = _selectedServiceIds.length;
    final hasCompleteSelection = selectedCount > 0 && _selectedSize != null;
    final cachedSelectedTotal = hasCompleteSelection
        ? (_priceForSelectedServicesAtSize(_selectedSize!.propertySizeId) ?? 0)
        : 0;
    final total = hasCompleteSelection
        ? (_quote?.pricing.totalPrice ?? cachedSelectedTotal)
        : 0;

    final labelText = selectedCount > 1
        ? 'Total Pembayaran ($selectedCount jasa)'
        : 'Total Pembayaran';

    return DecoratedBox(
      key: const ValueKey('booking-sticky-bottom-bar'),
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(top: BorderSide(color: AppColors.borderHairline)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      labelText,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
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
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTheme.mono(
                              fontSize: 17,
                              color: hasCompleteSelection
                                  ? AppColors.forestDeep
                                  : AppColors.mutedStone,
                            ),
                          ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              FilledButton(
                style: FilledButton.styleFrom(
                  minimumSize: const Size(0, 44),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 10,
                  ),
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  textStyle: Theme.of(context).textTheme.labelLarge?.copyWith(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                onPressed: (_submitting || _switchingService)
                    ? null
                    : _submitOrder,
                child: _submitting
                    ? const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          ),
                          SizedBox(width: 8),
                          Text('Memproses...'),
                        ],
                      )
                    : const Text('Lanjut ke Pembayaran', softWrap: false),
              ),
            ],
          ),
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
                Expanded(
                  child: Text(
                    title,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
                if (trailing != null) ...[
                  const SizedBox(width: 8),
                  trailing,
                ],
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
