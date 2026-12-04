import 'package:core/core.dart';
import 'package:flutter/material.dart';

import '../service/auth_service.dart';
import '../service/customer_address_service.dart';
import '../service/order_history_service.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import 'address_picker_page.dart';
import 'auth/login_page.dart';
import 'auth/register_page.dart';
import 'order_detail_page.dart';
import 'order_tracking_sections.dart';

/// Halaman Akun & Riwayat Saya (Mockup AI Studio: profil member, daftar alamat tersimpan, & riwayat pesanan).
class AccountPage extends StatefulWidget {
  final int refreshKey;
  final VoidCallback? onAuthChanged;
  final AuthService? authService;
  final CustomerAddressService? addressService;
  final OrderHistoryService? orderHistoryService;

  const AccountPage({
    super.key,
    this.refreshKey = 0,
    this.onAuthChanged,
    this.authService,
    this.addressService,
    this.orderHistoryService,
  });

  @override
  State<AccountPage> createState() => _AccountPageState();
}

class _AccountPageState extends State<AccountPage> {
  late final AuthService _authService;
  late final CustomerAddressService _addressService;
  late final OrderHistoryService _orderHistoryService;

  CustomerProfile? _profile;
  List<CustomerAddress> _addresses = [];
  List<Map<String, dynamic>> _orders = [];

  bool _isLoading = true;
  bool _isRefreshingOrders = false;
  int _loadRequestId = 0;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _authService = widget.authService ?? AuthService();
    _addressService = widget.addressService ?? CustomerAddressService();
    _orderHistoryService = widget.orderHistoryService ?? OrderHistoryService();
    _loadProfile();
  }

  @override
  void didUpdateWidget(covariant AccountPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.refreshKey != widget.refreshKey) {
      _loadProfile(silent: _profile != null);
    }
  }

  Future<void> _loadProfile({bool silent = false}) async {
    final requestId = ++_loadRequestId;

    if (silent) {
      setState(() {
        _isRefreshingOrders = true;
        _errorMessage = null;
      });
    } else {
      setState(() {
        _isLoading = true;
        _errorMessage = null;
      });
    }

    try {
      final token = await UserInfo.getToken();
      if (!mounted || requestId != _loadRequestId) return;

      if (token == null || token.isEmpty) {
        setState(() {
          _profile = null;
          _addresses = [];
          _orders = [];
          _isLoading = false;
          _isRefreshingOrders = false;
        });
        return;
      }

      final profile = await _authService.getProfile();
      if (!mounted || requestId != _loadRequestId) return;

      final isSameUser = _profile?.userId == profile.userId;
      List<CustomerAddress> loadedAddresses = isSameUser
          ? List<CustomerAddress>.from(_addresses)
          : [];
      List<Map<String, dynamic>> loadedOrders = isSameUser
          ? List<Map<String, dynamic>>.from(_orders)
          : [];

      try {
        loadedAddresses = await _addressService.getAddresses();
      } catch (_) {
        if (loadedAddresses.isEmpty && profile.primaryAddress != null) {
          loadedAddresses = [profile.primaryAddress!];
        }
      }

      try {
        loadedOrders = await _orderHistoryService.getOrders();
      } catch (_) {}

      if (!mounted || requestId != _loadRequestId) return;
      setState(() {
        _profile = profile;
        _addresses = loadedAddresses;
        _orders = loadedOrders;
        _isLoading = false;
        _isRefreshingOrders = false;
      });
    } on ApiException catch (e) {
      if (!mounted || requestId != _loadRequestId) return;

      if (e.statusCode == 401 || e.statusCode == 403) {
        await UserInfo.clearToken();
        setState(() {
          _profile = null;
          _addresses = [];
          _orders = [];
          _isLoading = false;
          _isRefreshingOrders = false;
        });
      } else {
        setState(() {
          if (!silent) {
            _errorMessage = e.message;
          }
          _isLoading = false;
          _isRefreshingOrders = false;
        });
      }
    } catch (_) {
      if (!mounted || requestId != _loadRequestId) return;
      setState(() {
        if (!silent) {
          _errorMessage = 'Tidak dapat mengambil data profil.';
        }
        _isLoading = false;
        _isRefreshingOrders = false;
      });
    }
  }

  Future<void> _openLogin() async {
    final result = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => const LoginPage()),
    );

    if (result == true && mounted) {
      widget.onAuthChanged?.call();
      await _loadProfile();
    }
  }

  Future<void> _openRegister() async {
    final result = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => const RegisterPage()),
    );

    if (result == true && mounted) {
      widget.onAuthChanged?.call();
      await _loadProfile();
    }
  }

  Future<void> _logout() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Beralih ke Mode Tamu'),
          content: const Text('Apakah kamu yakin ingin keluar dari akun?'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Batal'),
            ),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.coralDanger,
                foregroundColor: Colors.white,
                minimumSize: const Size(0, 40),
                padding: const EdgeInsets.symmetric(
                  horizontal: 18,
                  vertical: 10,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              onPressed: () => Navigator.pop(dialogContext, true),
              child: const Text('Keluar'),
            ),
          ],
        );
      },
    );

    if (confirmed != true) return;

    try {
      await _authService.logout();
    } catch (_) {
      // Token lokal tetap dihapus oleh AuthService.logout().
    }

    if (!mounted) return;

    setState(() {
      _profile = null;
      _addresses = [];
      _orders = [];
    });
    widget.onAuthChanged?.call();

    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('Kamu berhasil logout.')));
  }

  Future<void> _manageAddresses() async {
    final profile = _profile;
    if (profile == null) return;

    await Navigator.push<CustomerAddress>(
      context,
      MaterialPageRoute(
        builder: (_) => AddressPickerPage(
          initialSelected: profile.primaryAddress,
          defaultRecipientName: profile.fullName,
          defaultRecipientPhone: profile.phone,
        ),
      ),
    );
    if (mounted) {
      await _loadProfile();
    }
  }

  Widget _buildGuestView() {
    return Column(
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              children: [
                const CircleAvatar(
                  radius: 34,
                  backgroundColor: AppColors.mintTint,
                  child: Icon(
                    Icons.person_outline,
                    size: 36,
                    color: AppColors.forestDeep,
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  'Pengguna Tamu',
                  style: Theme.of(
                    context,
                  ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Masuk atau buat akun untuk menyimpan alamat pengerjaan dan melihat riwayat pesanan.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: AppColors.mutedStone),
                ),
                const SizedBox(height: 20),
                ElevatedButton(
                  onPressed: _openLogin,
                  child: const Text('Login'),
                ),
                const SizedBox(height: 10),
                OutlinedButton(
                  onPressed: _openRegister,
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size.fromHeight(48),
                    foregroundColor: AppColors.forestDeep,
                  ),
                  child: const Text('Buat Akun Baru'),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildProfileView() {
    final profile = _profile!;
    final initial = profile.fullName.isNotEmpty
        ? profile.fullName[0].toUpperCase()
        : 'C';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Kartu Identitas Member (persis Mockup 6)
        Card(
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              children: [
                Row(
                  children: [
                    Container(
                      width: 54,
                      height: 54,
                      decoration: BoxDecoration(
                        color: AppColors.forestDeep,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      alignment: Alignment.center,
                      child: Text(
                        initial,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 22,
                          fontWeight: FontWeight.w800,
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
                            style: Theme.of(context).textTheme.titleLarge,
                          ),
                          const SizedBox(height: 3),
                          Text(
                            profile.phone,
                            style: AppTheme.mono(
                              fontSize: 13,
                              fontWeight: FontWeight.w500,
                              color: AppColors.mutedStone,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.tonalIcon(
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.mintTint.withValues(alpha: 0.75),
                      foregroundColor: AppColors.forestDeep,
                      minimumSize: const Size.fromHeight(46),
                    ),
                    onPressed: _logout,
                    icon: const Icon(Icons.logout_rounded, size: 18),
                    label: const Text('Beralih ke Mode Tamu (Logout)'),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 22),

        // ALAMAT TERSIMPAN
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'ALAMAT TERSIMPAN',
              style: AppTheme.mono(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: AppColors.mutedStone,
              ),
            ),
            TextButton(
              onPressed: _manageAddresses,
              child: const Text('Kelola Alamat'),
            ),
          ],
        ),
        const SizedBox(height: 6),
        if (_addresses.isEmpty)
          Card(
            child: ListTile(
              leading: const Icon(
                Icons.add_location_alt_outlined,
                color: AppColors.forestDeep,
              ),
              title: const Text('Belum ada alamat tersimpan'),
              subtitle: const Text('Ketuk untuk menambahkan alamat utama.'),
              trailing: const Icon(Icons.chevron_right_rounded),
              onTap: _manageAddresses,
            ),
          )
        else
          ..._addresses.map(_buildSavedAddressCard),
        const SizedBox(height: 22),

        // RIWAYAT PESANAN
        Row(
          children: [
            const Icon(
              Icons.history_rounded,
              size: 16,
              color: AppColors.forestDeep,
            ),
            const SizedBox(width: 6),
            Text(
              'RIWAYAT PESANAN',
              style: AppTheme.mono(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: AppColors.mutedStone,
              ),
            ),
            const Spacer(),
            if (_isRefreshingOrders)
              const SizedBox(
                width: 16,
                height: 16,
                child: CircularProgressIndicator(strokeWidth: 2),
              )
            else
              IconButton(
                onPressed: () => _loadProfile(silent: true),
                tooltip: 'Muat ulang riwayat',
                icon: const Icon(
                  Icons.refresh_rounded,
                  size: 18,
                  color: AppColors.forestDeep,
                ),
                visualDensity: VisualDensity.compact,
                constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
                padding: EdgeInsets.zero,
              ),
          ],
        ),
        const SizedBox(height: 10),
        if (_orders.isEmpty)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Center(
                child: Text(
                  'Belum ada riwayat pesanan.',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ),
            ),
          )
        else
          ..._orders.take(6).map(_buildOrderHistoryCard),
      ],
    );
  }

  Widget _buildSavedAddressCard(CustomerAddress addr) {
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: _manageAddresses,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(
                    Icons.bookmark_border_rounded,
                    size: 18,
                    color: AppColors.forestDeep,
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      addr.label,
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                  ),
                  if (addr.isPrimary)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.mintTint,
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: const Text(
                        'Utama',
                        style: TextStyle(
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
                const SizedBox(height: 3),
                Text(
                  addr.regionLine,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: AppColors.mutedStone,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildOrderHistoryCard(Map<String, dynamic> raw) {
    final code = raw['order_code']?.toString() ?? '-';
    final status = raw['order_status']?.toString() ?? '-';
    final isActive = status != 'completed' && status != 'cancelled';
    final service = raw['service'] is Map
        ? Map<String, dynamic>.from(raw['service'] as Map)
        : <String, dynamic>{};
    final property = raw['property_size'] is Map
        ? Map<String, dynamic>.from(raw['property_size'] as Map)
        : <String, dynamic>{};
    final pricing = raw['pricing'] is Map
        ? Map<String, dynamic>.from(raw['pricing'] as Map)
        : <String, dynamic>{};
    final mitra = raw['mitra'] is Map
        ? Map<String, dynamic>.from(raw['mitra'] as Map)
        : <String, dynamic>{};
    final scheduledAt = DateTime.tryParse(raw['scheduled_at']?.toString() ?? '');
    final total = pricing['total_price'] is num
        ? (pricing['total_price'] as num).toInt()
        : int.tryParse('${pricing['total_price'] ?? 0}') ?? 0;

    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(
          color: isActive ? AppColors.emeraldActive : AppColors.borderHairline,
          width: isActive ? 1.3 : 1,
        ),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: () async {
          await Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => OrderDetailPage(orderCode: code),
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
                      isActive
                          ? '#$code · Pesanan Aktif'
                          : scheduledAt != null
                          ? '#$code · ${AppFormatters.dateTime(scheduledAt)} WIB'
                          : '#$code',
                      style: AppTheme.mono(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: isActive
                            ? AppColors.emeraldActive
                            : AppColors.mutedStone,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${service['service_name'] ?? '-'} · ${property['size_name'] ?? '-'}',
                      style: Theme.of(context).textTheme.labelLarge,
                    ),
                    if ((mitra['full_name']?.toString() ?? '').isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        'Mitra: ${mitra['full_name']}',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 10),
              if (isActive)
                const Icon(
                  Icons.chevron_right_rounded,
                  color: AppColors.forestDeep,
                )
              else
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      AppFormatters.currency(total),
                      style: AppTheme.mono(
                        fontSize: 13,
                        color: AppColors.charcoalSlate,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      statusLabel(status),
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: status == 'cancelled'
                            ? AppColors.coralDanger
                            : AppColors.emeraldActive,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isMember = _profile != null;

    return SafeArea(
      child: RefreshIndicator(
        onRefresh: _loadProfile,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Akun & Riwayat Saya',
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                    color: AppColors.forestDeep,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: isMember ? AppColors.mintTint : AppColors.surfaceSand,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    isMember ? 'MEMBER' : 'TAMU',
                    style: AppTheme.mono(
                      fontSize: 10,
                      fontWeight: FontWeight.w800,
                      color: isMember
                          ? AppColors.forestDeep
                          : AppColors.mutedStone,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 18),
            if (_isLoading)
              const Padding(
                padding: EdgeInsets.all(40),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (_errorMessage != null)
              Column(
                children: [
                  const Icon(
                    Icons.cloud_off_outlined,
                    size: 45,
                    color: AppColors.mutedStone,
                  ),
                  const SizedBox(height: 12),
                  Text(_errorMessage!, textAlign: TextAlign.center),
                  const SizedBox(height: 12),
                  ElevatedButton(
                    onPressed: _loadProfile,
                    child: const Text('Coba Lagi'),
                  ),
                ],
              )
            else if (_profile == null)
              _buildGuestView()
            else
              _buildProfileView(),
          ],
        ),
      ),
    );
  }
}
