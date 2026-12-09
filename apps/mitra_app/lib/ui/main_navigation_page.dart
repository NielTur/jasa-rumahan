import 'package:core/core.dart';
import 'package:flutter/material.dart';

import '../service/dashboard_service.dart';
import '../service/mitra_notification_service.dart';
import '../service/mitra_offer_service.dart';
import '../service/mitra_order_service.dart';
import '../service/mitra_profile_service.dart';
import '../service/mitra_services_service.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import 'dashboard_page.dart';
import 'order_detail_page.dart';
import 'profile_page.dart';
import 'services_page.dart';
import 'widgets/incoming_offers_sheet.dart';

/// Navigasi utama Mitra App (3 tab: Beranda | Layanan | Profil):
/// - AppBar menampilkan ikon lonceng notifikasi ringkas di kanan atas dengan
///   badge merah gabungan (tawaran masuk + pengingat jadwal belum dibaca).
/// - Logout dipindahkan ke bagian paling bawah halaman Profil Mitra.
class MainNavigationPage extends StatefulWidget {
  final AuthUser user;
  final Future<void> Function() onLogout;
  final DashboardService? dashboardService;
  final MitraOfferService? offerService;
  final MitraOrderService? orderService;
  final MitraProfileService? profileService;
  final MitraServicesService? servicesService;
  final MitraNotificationService? notificationService;
  final DateTime Function()? nowProvider;

  const MainNavigationPage({
    super.key,
    required this.user,
    required this.onLogout,
    this.dashboardService,
    this.offerService,
    this.orderService,
    this.profileService,
    this.servicesService,
    this.notificationService,
    this.nowProvider,
  });

  @override
  State<MainNavigationPage> createState() => _MainNavigationPageState();
}

class _MainNavigationPageState extends State<MainNavigationPage> {
  late final MitraNotificationService _notificationService;

  int _selectedIndex = 0;
  int _incomingOffersCount = 0;
  int _unreadNotificationsCount = 0;

  /// Tick penyegaran per tab saat tab dipilih atau setelah aksi notifikasi.
  final List<int> _tabTicks = [0, 0, 0];

  /// Lazy-load tab agar saat pertama kali membuka Mitra App tidak menembakkan
  /// seluruh endpoint halaman secara bersamaan.
  final Set<int> _loadedTabs = {0};

  static const _titles = [
    'Beranda Mitra',
    'Layanan Saya',
    'Profil Mitra',
  ];

  int get _totalBadgeCount => _incomingOffersCount + _unreadNotificationsCount;

  @override
  void initState() {
    super.initState();
    _notificationService =
        widget.notificationService ?? MitraNotificationService();
    _loadUnreadNotificationsCount();
  }

  Future<void> _loadUnreadNotificationsCount() async {
    try {
      final feed = await _notificationService.getNotifications();
      if (!mounted) return;
      if (_unreadNotificationsCount != feed.unreadCount) {
        setState(() => _unreadNotificationsCount = feed.unreadCount);
      }
    } catch (_) {
      // Kegagalan muat notifikasi bersifat non-blocking agar dashboard tetap aman.
    }
  }

  void _selectTab(int index) {
    setState(() {
      _selectedIndex = index;
      _loadedTabs.add(index);
      _tabTicks[index]++;
    });
  }

  void _refreshDashboard() {
    if (!mounted) return;
    setState(() {
      _tabTicks[0]++;
    });
  }

  Future<void> _openIncomingOffers() async {
    var refreshedDuringSheet = false;
    final targetOrderCode = await showIncomingOffersSheet(
      context,
      offerService: widget.offerService,
      notificationService: _notificationService,
      onOffersCountChanged: (count) {
        if (mounted && _incomingOffersCount != count) {
          setState(() => _incomingOffersCount = count);
        }
      },
      onUnreadNotificationsChanged: (count) {
        if (mounted && _unreadNotificationsCount != count) {
          setState(() => _unreadNotificationsCount = count);
        }
      },
      onDataChanged: () {
        refreshedDuringSheet = true;
        _refreshDashboard();
      },
    );

    if (!mounted) return;
    if (!refreshedDuringSheet) {
      _refreshDashboard();
      _loadUnreadNotificationsCount();
    }

    if (targetOrderCode != null && targetOrderCode.isNotEmpty) {
      await Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => OrderDetailPage(
            orderCode: targetOrderCode,
            orderService: widget.orderService,
          ),
        ),
      );
      if (mounted) {
        _refreshDashboard();
        _loadUnreadNotificationsCount();
      }
    }
  }

  Widget _buildOffersAppBarAction() {
    final count = _totalBadgeCount;
    final hasBadge = count > 0;
    final badgeLabel = count > 9 ? '9+' : '$count';

    return Padding(
      padding: const EdgeInsets.only(right: 6),
      child: IconButton(
        key: const ValueKey('mitra_offers_notif_button'),
        tooltip: 'Tawaran & Pengingat',
        onPressed: _openIncomingOffers,
        icon: Stack(
          clipBehavior: Clip.none,
          children: [
            Icon(
              hasBadge
                  ? Icons.notifications_outlined
                  : Icons.notifications_none_rounded,
              size: 26,
              color: hasBadge ? AppColors.forestDeep : AppColors.charcoalSlate,
            ),
            if (hasBadge)
              Positioned(
                right: -5,
                top: -4,
                child: Container(
                  key: const ValueKey('mitra_offers_notif_badge'),
                  constraints: const BoxConstraints(
                    minWidth: 18,
                    minHeight: 18,
                  ),
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  decoration: BoxDecoration(
                    color: AppColors.coralDanger,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: Colors.white, width: 1.5),
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    badgeLabel,
                    style: AppTheme.mono(
                      fontSize: 10,
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                      height: 1.1,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final pages = <Widget>[
      DashboardPage(
        user: widget.user,
        refreshTick: _tabTicks[0],
        isActive: _selectedIndex == 0,
        pendingOffersCount: _incomingOffersCount,
        dashboardService: widget.dashboardService,
        orderService: widget.orderService,
        profileService: widget.profileService,
        servicesService: widget.servicesService,
        notificationService: _notificationService,
        nowProvider: widget.nowProvider,
        onOpenServicesTab: () => _selectTab(1),
        onOpenOffers: _openIncomingOffers,
        onOffersCountChanged: (count) {
          if (mounted && _incomingOffersCount != count) {
            setState(() => _incomingOffersCount = count);
          }
        },
        onUnreadNotificationsChanged: (count) {
          if (mounted && _unreadNotificationsCount != count) {
            setState(() => _unreadNotificationsCount = count);
          }
        },
      ),
      _loadedTabs.contains(1)
          ? ServicesPage(
              refreshTick: _tabTicks[1],
              service: widget.servicesService,
              onServicesChanged: _refreshDashboard,
            )
          : const SizedBox.shrink(),
      _loadedTabs.contains(2)
          ? ProfilePage(
              refreshTick: _tabTicks[2],
              onLogout: widget.onLogout,
              profileService: widget.profileService,
              orderService: widget.orderService,
              nowProvider: widget.nowProvider,
            )
          : const SizedBox.shrink(),
    ];

    return Scaffold(
      appBar: AppBar(
        title: Text(_titles[_selectedIndex]),
        actions: [_buildOffersAppBarAction()],
      ),
      body: IndexedStack(index: _selectedIndex, children: pages),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedIndex,
        onDestinationSelected: _selectTab,
        destinations: [
          NavigationDestination(
            icon: Badge(
              isLabelVisible: _totalBadgeCount > 0,
              backgroundColor: AppColors.coralDanger,
              child: const Icon(Icons.home_work_outlined),
            ),
            selectedIcon: Badge(
              isLabelVisible: _totalBadgeCount > 0,
              backgroundColor: AppColors.coralDanger,
              child: const Icon(Icons.home_work_rounded),
            ),
            label: 'Beranda',
          ),
          const NavigationDestination(
            icon: Icon(Icons.handyman_outlined),
            selectedIcon: Icon(Icons.handyman_rounded),
            label: 'Layanan',
          ),
          const NavigationDestination(
            icon: Icon(Icons.person_outline_rounded),
            selectedIcon: Icon(Icons.person_rounded),
            label: 'Profil',
          ),
        ],
      ),
    );
  }
}
