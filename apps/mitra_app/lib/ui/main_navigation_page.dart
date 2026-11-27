import 'package:core/core.dart';
import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import 'dashboard_page.dart';
import 'profile_page.dart';
import 'services_page.dart';

/// Navigasi utama Mitra App (CR-27):
/// Diselaraskan dengan desain ringkas 3 tab (Beranda | Layanan | Profil) agar
/// penawaran masuk dan tugas aktif langsung dapat direspons dari Beranda tanpa
/// berpindah banyak tab, sementara riwayat selesai tersedia di Profil.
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
  int _incomingOffersCount = 0;

  /// Tick penyegaran per tab agar tombol Refresh hanya memuat ulang tab aktif.
  final List<int> _tabTicks = [0, 0, 0];

  /// Lazy-load tab agar saat pertama kali membuka Mitra App tidak menembakkan
  /// seluruh halaman API secara bersamaan.
  final Set<int> _loadedTabs = {0};

  static const _titles = [
    'Beranda Mitra',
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

  @override
  Widget build(BuildContext context) {
    final pages = <Widget>[
      DashboardPage(
        user: widget.user,
        refreshTick: _tabTicks[0],
        isActive: _selectedIndex == 0,
        onOpenServicesTab: () => _selectTab(1),
        onOffersCountChanged: (count) {
          if (mounted && _incomingOffersCount != count) {
            setState(() => _incomingOffersCount = count);
          }
        },
      ),
      _loadedTabs.contains(1)
          ? ServicesPage(refreshTick: _tabTicks[1])
          : const SizedBox.shrink(),
      _loadedTabs.contains(2)
          ? ProfilePage(refreshTick: _tabTicks[2])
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
        destinations: [
          NavigationDestination(
            icon: Badge(
              isLabelVisible: _incomingOffersCount > 0,
              backgroundColor: AppColors.amberWarning,
              child: const Icon(Icons.home_work_outlined),
            ),
            selectedIcon: Badge(
              isLabelVisible: _incomingOffersCount > 0,
              backgroundColor: AppColors.amberWarning,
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
