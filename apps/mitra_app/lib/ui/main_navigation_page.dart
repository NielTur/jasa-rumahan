import 'package:core/core.dart';
import 'package:flutter/material.dart';

import 'dashboard_page.dart';
import 'offers_page.dart';
import 'orders_page.dart';
import 'profile_page.dart';
import 'services_page.dart';

class MainNavigationPage extends StatefulWidget {
  final AuthUser user;
  final Future<void> Function() onLogout;

  const MainNavigationPage({
    super.key,
    required this.user,
    required this.onLogout,
  });

  @override
  State<MainNavigationPage> createState() => _MainNavigationPageState();
}

class _MainNavigationPageState extends State<MainNavigationPage> {
  int _selectedIndex = 0;

  /// Tick penyegaran per tab agar tombol Refresh hanya memuat ulang tab yang aktif.
  final List<int> _tabTicks = [0, 0, 0, 0, 0];

  /// Lazy-load tab agar saat pertama kali membuka Mitra App tidak menembakkan
  /// 5 halaman API secara bersamaan (mencegah antrean & timeout server lokal).
  final Set<int> _loadedTabs = {0};

  static const _titles = [
    'Beranda Mitra',
    'Tawaran Masuk',
    'Tugas Pesanan',
    'Layanan Saya',
    'Profil Mitra',
  ];

  void _selectTab(int index) {
    setState(() {
      _selectedIndex = index;
      _loadedTabs.add(index);
      _tabTicks[index]++;
    });
  }

  void _manualRefresh() {
    setState(() {
      _tabTicks[_selectedIndex]++;
    });
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        const SnackBar(
          content: Text('Memuat ulang data terbaru...'),
          duration: Duration(seconds: 1),
        ),
      );
  }

  void _handleOfferAccepted() {
    setState(() {
      _loadedTabs.add(2);
      _tabTicks[0]++;
      _tabTicks[2]++;
      _selectedIndex = 2;
    });
  }

  @override
  Widget build(BuildContext context) {
    final pages = <Widget>[
      DashboardPage(
        user: widget.user,
        refreshTick: _tabTicks[0],
        isActive: _selectedIndex == 0,
        onOpenOffersTab: () => _selectTab(1),
      ),
      _loadedTabs.contains(1)
          ? OffersPage(
              refreshTick: _tabTicks[1],
              isActive: _selectedIndex == 1,
              onOfferAccepted: _handleOfferAccepted,
              onOpenServicesTab: () => _selectTab(3),
            )
          : const SizedBox.shrink(),
      _loadedTabs.contains(2)
          ? OrdersPage(refreshTick: _tabTicks[2])
          : const SizedBox.shrink(),
      _loadedTabs.contains(3)
          ? ServicesPage(refreshTick: _tabTicks[3])
          : const SizedBox.shrink(),
      _loadedTabs.contains(4)
          ? ProfilePage(refreshTick: _tabTicks[4])
          : const SizedBox.shrink(),
    ];

    return Scaffold(
      appBar: AppBar(
        title: Text(_titles[_selectedIndex]),
        actions: [
          IconButton(
            tooltip: 'Muat Ulang',
            onPressed: _manualRefresh,
            icon: const Icon(Icons.refresh_rounded),
          ),
          IconButton(
            tooltip: 'Keluar',
            onPressed: () => widget.onLogout(),
            icon: const Icon(Icons.logout_rounded),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: IndexedStack(index: _selectedIndex, children: pages),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedIndex,
        onDestinationSelected: _selectTab,
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_work_outlined),
            selectedIcon: Icon(Icons.home_work_rounded),
            label: 'Beranda',
          ),
          NavigationDestination(
            icon: Icon(Icons.notifications_active_outlined),
            selectedIcon: Icon(Icons.notifications_active_rounded),
            label: 'Tawaran',
          ),
          NavigationDestination(
            icon: Icon(Icons.assignment_outlined),
            selectedIcon: Icon(Icons.assignment_rounded),
            label: 'Pesanan',
          ),
          NavigationDestination(
            icon: Icon(Icons.handyman_outlined),
            selectedIcon: Icon(Icons.handyman_rounded),
            label: 'Layanan',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline_rounded),
            selectedIcon: Icon(Icons.person_rounded),
            label: 'Profil',
          ),
        ],
      ),
    );
  }
}
