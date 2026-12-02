import 'dart:typed_data';

import 'package:core/core.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../service/mitra_order_service.dart';
import '../service/mitra_profile_service.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import 'order_detail_page.dart';
import 'orders_page.dart';
import 'widgets/mitra_identity_widgets.dart';

typedef ProfilePickedPhoto = ({Uint8List bytes, String fileName});

/// Halaman Profil Mitra:
/// - Kartu identitas Mitra (foto profil + tombol kamera ubah foto, rating bintang real,
///   status verifikasi) + ringkasan nyata `INFORMASI PENDAPATAN MITRA`.
/// - Pengaturan Wilayah Layanan Aktif (`service_area`) dan toggle cepat Online/Offline.
/// - Daftar `RIWAYAT PEKERJAAN SELESAI` (3 terbaru + akses "Lihat Semua").
/// - Tombol `Keluar dari Akun` (Logout) di bagian paling bawah dengan dialog konfirmasi.
class ProfilePage extends StatefulWidget {
  final int refreshTick;
  final Future<void> Function() onLogout;
  final MitraProfileService? profileService;
  final MitraOrderService? orderService;
  final Future<ProfilePickedPhoto?> Function()? onPickPhoto;

  const ProfilePage({
    super.key,
    required this.onLogout,
    this.refreshTick = 0,
    this.profileService,
    this.orderService,
    this.onPickPhoto,
  });

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  static const int _maxPhotoBytes = 5 * 1024 * 1024; // 5 MB

  late final MitraProfileService _profileService;
  late final MitraOrderService _orderService;
  final _imagePicker = ImagePicker();
  final _areaController = TextEditingController();

  MitraProfile? _profile;
  List<MitraOrder> _historyOrders = [];

  bool _isLoading = true;
  bool _isSavingArea = false;
  bool _isTogglingAvailability = false;
  bool _isUploadingPhoto = false;
  bool _isLoggingOut = false;
  bool _isAvailable = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _profileService = widget.profileService ?? MitraProfileService();
    _orderService = widget.orderService ?? MitraOrderService();
    _loadProfile();
  }

  @override
  void didUpdateWidget(covariant ProfilePage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.refreshTick != widget.refreshTick) {
      _loadProfile();
    }
  }

  @override
  void dispose() {
    _areaController.dispose();
    super.dispose();
  }

  Future<void> _loadProfile() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final profile = await _profileService.getProfile();
      if (!mounted) return;

      List<MitraOrder> history = [];
      try {
        history = await _orderService.getOrders(history: true);
      } catch (_) {}

      if (!mounted) return;
      setState(() {
        _profile = profile;
        _historyOrders = history;
        _areaController.text = profile.serviceArea ?? '';
        _isAvailable = profile.isAvailable;
      });
    } on ApiException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } catch (_) {
      if (mounted) {
        setState(() => _error = 'Gagal mengambil profil Mitra.');
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _changeProfilePhoto() async {
    if (_isUploadingPhoto) return;

    ProfilePickedPhoto? picked;
    try {
      if (widget.onPickPhoto != null) {
        picked = await widget.onPickPhoto!();
      } else {
        final file = await _imagePicker.pickImage(
          source: ImageSource.gallery,
          maxWidth: 1200,
          imageQuality: 85,
        );
        if (file != null) {
          final bytes = await file.readAsBytes();
          final fileName = file.name.trim().isNotEmpty
              ? file.name.trim()
              : 'foto-profil-mitra.jpg';
          picked = (bytes: bytes, fileName: fileName);
        }
      }
    } catch (_) {
      if (mounted) _message('Gagal membuka galeri foto.');
      return;
    }

    if (!mounted || picked == null) return;

    if (picked.bytes.isEmpty) {
      _message('Berkas foto kosong. Pilih foto yang valid.');
      return;
    }
    if (picked.bytes.length > _maxPhotoBytes) {
      _message('Ukuran foto maksimal 5 MB.');
      return;
    }

    setState(() => _isUploadingPhoto = true);

    try {
      final updated = await _profileService.uploadProfilePhoto(
        fileBytes: picked.bytes,
        fileName: picked.fileName,
      );
      if (!mounted) return;
      setState(() => _profile = updated);
      _message('Foto profil berhasil diperbarui.');
    } on ApiException catch (error) {
      if (!mounted) return;
      final detail = error.errors.values.expand((e) => e).join('\n');
      _message(detail.isNotEmpty ? detail : error.message);
    } catch (_) {
      if (mounted) _message('Gagal memperbarui foto profil.');
    } finally {
      if (mounted) setState(() => _isUploadingPhoto = false);
    }
  }

  Future<void> _confirmLogout() async {
    if (_isLoggingOut) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Keluar dari akun Mitra?'),
        content: const Text(
          'Sesi Anda akan diakhiri dan Anda perlu masuk kembali untuk menerima pesanan.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.coralDanger,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Keluar'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    setState(() => _isLoggingOut = true);
    try {
      await widget.onLogout();
    } finally {
      if (mounted) setState(() => _isLoggingOut = false);
    }
  }

  Future<void> _saveServiceArea() async {
    final area = _areaController.text.trim();
    if (area.isEmpty) {
      _message('Area layanan wajib diisi.');
      return;
    }

    setState(() => _isSavingArea = true);

    try {
      final result = await _profileService.updateProfile(
        serviceArea: area,
        isAvailable: _isAvailable,
      );

      if (!mounted) return;
      setState(() {
        _profile = result;
        _isAvailable = result.isAvailable;
      });
      _message('Wilayah layanan berhasil diperbarui.');
    } on ApiException catch (error) {
      if (mounted) _message(error.message);
    } catch (_) {
      if (mounted) _message('Gagal memperbarui wilayah layanan.');
    } finally {
      if (mounted) setState(() => _isSavingArea = false);
    }
  }

  Future<void> _toggleAvailability(bool value) async {
    if (_isTogglingAvailability) return;
    setState(() => _isTogglingAvailability = true);

    try {
      final result = await _profileService.updateProfile(isAvailable: value);
      if (!mounted) return;
      setState(() {
        _profile = result;
        _isAvailable = result.isAvailable;
      });
      _message(
        result.isAvailable
            ? 'Status Mitra: Online menerima pesanan.'
            : 'Status Mitra: Offline sementara.',
      );
    } on ApiException catch (error) {
      if (mounted) _message(error.message);
    } catch (_) {
      if (mounted) _message('Gagal memperbarui status ketersediaan.');
    } finally {
      if (mounted) setState(() => _isTogglingAvailability = false);
    }
  }

  void _message(String value) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(value)));
  }

  DateTime _toWib(DateTime dt) => dt.toUtc().add(const Duration(hours: 7));

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(_error!, textAlign: TextAlign.center),
              const SizedBox(height: 12),
              OutlinedButton(
                onPressed: _loadProfile,
                child: const Text('Coba Lagi'),
              ),
            ],
          ),
        ),
      );
    }

    if (_profile == null) {
      return const Center(child: Text('Profil tidak tersedia.'));
    }

    return RefreshIndicator(
      onRefresh: _loadProfile,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
        children: [
          _buildAccountAndRevenueCard(),
          const SizedBox(height: 16),
          _buildAreaAndAvailabilityCard(),
          const SizedBox(height: 22),
          _buildCompletedHistorySection(),
          const SizedBox(height: 24),
          _buildLogoutSection(),
        ],
      ),
    );
  }

  Widget _buildLogoutSection() {
    return OutlinedButton.icon(
      style: OutlinedButton.styleFrom(
        foregroundColor: AppColors.coralDanger,
        backgroundColor: Colors.white,
        side: const BorderSide(color: AppColors.coralDanger),
        minimumSize: const Size.fromHeight(48),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
      onPressed: _isLoggingOut ? null : _confirmLogout,
      icon: _isLoggingOut
          ? const SizedBox(
              width: 18,
              height: 18,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: AppColors.coralDanger,
              ),
            )
          : const Icon(Icons.logout_rounded, size: 19),
      label: Text(
        _isLoggingOut ? 'Keluar...' : 'Keluar dari Akun',
        style: const TextStyle(fontWeight: FontWeight.w700),
      ),
    );
  }

  Widget _buildAccountAndRevenueCard() {
    final profile = _profile!;
    final isApproved = profile.verificationStatus == 'approved';
    final statusText = isApproved
        ? 'APPROVED'
        : (profile.verificationStatus ?? 'PENDING').toUpperCase();

    final completedOrders = _historyOrders
        .where((o) => o.orderStatus == 'completed')
        .toList();

    final nowWib = _toWib(DateTime.now());
    int monthlyRevenue = 0;
    int monthlyCount = 0;
    int todayRevenue = 0;
    int todayCount = 0;
    int allTimeRevenue = 0;

    for (final order in completedOrders) {
      allTimeRevenue += order.totalPrice;
      final dt = order.scheduledAt != null ? _toWib(order.scheduledAt!) : null;
      if (dt != null && dt.year == nowWib.year && dt.month == nowWib.month) {
        monthlyRevenue += order.totalPrice;
        monthlyCount++;
        if (dt.day == nowWib.day) {
          todayRevenue += order.totalPrice;
          todayCount++;
        }
      }
    }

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
    final monthLabel = '${monthNames[nowWib.month - 1]} ${nowWib.year}';

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Tooltip(
                  message: 'Ubah Foto Profil',
                  child: InkWell(
                    borderRadius: BorderRadius.circular(34),
                    onTap: _isUploadingPhoto ? null : _changeProfilePhoto,
                    child: Stack(
                      alignment: Alignment.bottomRight,
                      children: [
                        MitraAvatar(
                          photoUrl: profile.photoUrl,
                          fullName: profile.fullName,
                          size: 60,
                        ),
                        Container(
                          width: 24,
                          height: 24,
                          decoration: BoxDecoration(
                            color: AppColors.forestDeep,
                            shape: BoxShape.circle,
                            border: Border.all(color: Colors.white, width: 2),
                          ),
                          child: _isUploadingPhoto
                              ? const Padding(
                                  padding: EdgeInsets.all(4),
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Colors.white,
                                  ),
                                )
                              : const Icon(
                                  Icons.camera_alt_rounded,
                                  size: 12,
                                  color: Colors.white,
                                ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        profile.fullName,
                        style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        profile.phone,
                        style: AppTheme.mono(
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                          color: AppColors.mutedStone,
                        ),
                      ),
                      const SizedBox(height: 6),
                      MitraRatingBadge(
                        averageRating: profile.averageRating,
                        totalReviews: profile.totalReviews,
                        includeUlasanWord: true,
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: isApproved
                        ? AppColors.mintTint
                        : AppColors.surfaceSand,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    statusText,
                    style: AppTheme.mono(
                      fontSize: 10,
                      color: isApproved
                          ? AppColors.forestDeep
                          : AppColors.amberWarning,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppColors.canvasCream,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppColors.borderHairline),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(
                        Icons.account_balance_wallet_outlined,
                        size: 16,
                        color: AppColors.emeraldActive,
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          'INFORMASI PENDAPATAN MITRA',
                          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: AppColors.forestDeep,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 0.4,
                          ),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: AppColors.borderHairline),
                        ),
                        child: Text(
                          monthLabel,
                          style: AppTheme.mono(
                            fontSize: 10,
                            color: AppColors.mutedStone,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Total Nilai Layanan Bulan Ini',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  const SizedBox(height: 4),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Expanded(
                        child: Text(
                          AppFormatters.currency(monthlyRevenue),
                          style: AppTheme.mono(
                            fontSize: 22,
                            color: AppColors.forestDeep,
                          ),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 9,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.mintTint,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          '$monthlyCount order selesai',
                          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: AppColors.forestDeep,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: _MiniRevenueBox(
                          label: 'Hari Ini',
                          amount: AppFormatters.currency(todayRevenue),
                          caption: '$todayCount order selesai',
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _MiniRevenueBox(
                          label: 'Total Keseluruhan',
                          amount: AppFormatters.currency(allTimeRevenue),
                          caption: '${completedOrders.length} order selesai',
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Text(
                    'Rekap dihitung otomatis dari pesanan yang telah selesai dikonfirmasi & lunas.',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      fontSize: 10.5,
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

  Widget _buildAreaAndAvailabilityCard() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Wilayah Layanan Aktif',
              style: Theme.of(context).textTheme.labelLarge,
            ),
            const SizedBox(height: 4),
            Text(
              'Area operasional yang ditampilkan ke sistem pencocokan pesanan.',
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: 12),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: TextField(
                    controller: _areaController,
                    textInputAction: TextInputAction.done,
                    onSubmitted: (_) => _saveServiceArea(),
                    decoration: const InputDecoration(
                      hintText: 'Contoh: Bekasi dan Jakarta Timur',
                      prefixIcon: Icon(Icons.location_on_outlined),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                SizedBox(
                  height: 52,
                  child: FilledButton(
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.forestDeep,
                      padding: const EdgeInsets.symmetric(horizontal: 18),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    onPressed: _isSavingArea ? null : _saveServiceArea,
                    child: _isSavingArea
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Text('Simpan'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
              decoration: BoxDecoration(
                color: _isAvailable
                    ? AppColors.mintTint.withValues(alpha: 0.65)
                    : AppColors.surfaceSand,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: _isAvailable
                      ? AppColors.emeraldActive
                      : AppColors.borderHairline,
                ),
              ),
              child: SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(
                  _isAvailable
                      ? 'Status Mitra: Online'
                      : 'Status Mitra: Offline',
                  style: Theme.of(context).textTheme.labelLarge?.copyWith(
                    color: _isAvailable
                        ? AppColors.forestDeep
                        : AppColors.charcoalSlate,
                  ),
                ),
                subtitle: Text(
                  _isAvailable
                      ? 'Siap menerima tawaran pesanan masuk (08:00–20:00 WIB).'
                      : 'Tidak menerima tawaran pesanan sementara waktu.',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                value: _isAvailable,
                activeTrackColor: AppColors.forestDeep,
                onChanged: _isTogglingAvailability
                    ? null
                    : (value) => _toggleAvailability(value),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCompletedHistorySection() {
    final recent = _historyOrders.take(3).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'RIWAYAT PEKERJAAN SELESAI',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                fontWeight: FontWeight.w800,
                letterSpacing: 0.5,
                color: AppColors.mutedStone,
              ),
            ),
            TextButton(
              style: TextButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                minimumSize: Size.zero,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              onPressed: () async {
                await Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => Scaffold(
                      appBar: AppBar(title: const Text('Riwayat Pekerjaan')),
                      body: const OrdersPage(initialShowHistory: true),
                    ),
                  ),
                );
                if (mounted) _loadProfile();
              },
              child: const Text('Lihat Semua'),
            ),
          ],
        ),
        const SizedBox(height: 8),
        if (recent.isEmpty)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Center(
                child: Text(
                  'Belum ada riwayat pekerjaan selesai.',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ),
            ),
          )
        else
          ...recent.map((order) {
            final isCancelled = order.orderStatus == 'cancelled';
            return Card(
              margin: const EdgeInsets.only(bottom: 10),
              child: InkWell(
                borderRadius: BorderRadius.circular(18),
                onTap: () async {
                  await Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) =>
                          OrderDetailPage(orderCode: order.orderCode),
                    ),
                  );
                  if (mounted) _loadProfile();
                },
                child: Padding(
                  padding: const EdgeInsets.all(15),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              order.scheduledAt != null
                                  ? '#${order.orderCode} · ${AppFormatters.dateTime(order.scheduledAt!)} WIB'
                                  : '#${order.orderCode}',
                              style: AppTheme.mono(
                                fontSize: 10.5,
                                fontWeight: FontWeight.w500,
                                color: AppColors.mutedStone,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              '${order.serviceName} · ${order.propertySizeName}',
                              style: Theme.of(context).textTheme.labelLarge,
                            ),
                            const SizedBox(height: 2),
                            Text(
                              order.customerName,
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 10),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(
                            AppFormatters.currency(order.totalPrice),
                            style: AppTheme.mono(
                              fontSize: 13,
                              color: AppColors.forestDeep,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: isCancelled
                                  ? AppColors.coralDanger.withValues(alpha: 0.1)
                                  : AppColors.mintTint,
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              isCancelled ? 'Dibatalkan' : 'Selesai · Lunas',
                              style: Theme.of(context).textTheme.bodySmall
                                  ?.copyWith(
                                    color: isCancelled
                                        ? AppColors.coralDanger
                                        : AppColors.forestDeep,
                                    fontWeight: FontWeight.w700,
                                  ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            );
          }),
      ],
    );
  }
}

class _MiniRevenueBox extends StatelessWidget {
  final String label;
  final String amount;
  final String caption;

  const _MiniRevenueBox({
    required this.label,
    required this.amount,
    required this.caption,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(11),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.borderHairline),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: Theme.of(context).textTheme.bodySmall),
          const SizedBox(height: 4),
          Text(
            amount,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTheme.mono(
              fontSize: 13.5,
              color: AppColors.charcoalSlate,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            caption,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              fontSize: 10.5,
              color: AppColors.emeraldActive,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}
