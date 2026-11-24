import 'package:flutter/material.dart';
import 'package:core/core.dart';

import '../service/catalog_service.dart';
import 'account_page.dart';
import 'home_page.dart';
import 'order_detail_page.dart';
import 'orders_page.dart';

class MainNavigationPage extends StatefulWidget {
  final CatalogService? catalogService;

  const MainNavigationPage({super.key, this.catalogService});

  @override
  State<MainNavigationPage> createState() => _MainNavigationPageState();
}

class _MainNavigationPageState extends State<MainNavigationPage> {
  int _selectedIndex = 0;
  int _ordersRefreshKey = 0;

  Future<void> _handleOrderCreated(OrderResult result) async {
    setState(() {
      _ordersRefreshKey++;
      _selectedIndex = 1;
    });

    if (!mounted) return;

    // Alur D-25: pesanan baru berstatus waiting_payment, langsung buka detail untuk bayar.
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => OrderDetailPage(orderCode: result.orderCode),
      ),
    );

    if (!mounted) return;
    setState(() {
      _ordersRefreshKey++;
    });
  }

  @override
  Widget build(BuildContext context) {
    final pages = [
      HomePage(
        catalogService: widget.catalogService,
        onOrderCreated: _handleOrderCreated,
      ),
      OrdersPage(refreshKey: _ordersRefreshKey),
      const AccountPage(),
    ];

    return Scaffold(
      body: IndexedStack(index: _selectedIndex, children: pages),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedIndex,
        onDestinationSelected: (index) {
          setState(() {
            _selectedIndex = index;
            if (index == 1) {
              _ordersRefreshKey++;
            }
          });
        },
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home_rounded),
            label: 'Beranda',
          ),
          NavigationDestination(
            icon: Icon(Icons.receipt_long_outlined),
            selectedIcon: Icon(Icons.receipt_long_rounded),
            label: 'Pesanan',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline_rounded),
            selectedIcon: Icon(Icons.person_rounded),
            label: 'Akun',
          ),
        ],
      ),
    );
  }
}
