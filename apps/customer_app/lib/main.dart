import 'dart:ui' show PointerDeviceKind;

import 'package:flutter/material.dart';
import 'package:core/core.dart';
import 'package:google_fonts/google_fonts.dart';

import 'theme/app_theme.dart';
import 'ui/main_navigation_page.dart';
import 'service/catalog_service.dart';

/// Mendukung gesture drag/swipe halus via touch, mouse, trackpad, dan stylus (Web/Desktop).
class AppScrollBehavior extends MaterialScrollBehavior {
  const AppScrollBehavior();

  @override
  Set<PointerDeviceKind> get dragDevices => const {
    PointerDeviceKind.touch,
    PointerDeviceKind.mouse,
    PointerDeviceKind.trackpad,
    PointerDeviceKind.stylus,
  };
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  GoogleFonts.config.allowRuntimeFetching = false;
  UserInfo.configureScope('customer');
  await AppFormatters.initialize();
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  final CatalogService? catalogService;

  const MyApp({super.key, this.catalogService});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'KlikBeres Jasa Rumahan',
      debugShowCheckedModeBanner: false,
      scrollBehavior: const AppScrollBehavior(),
      theme: AppTheme.lightTheme,
      home: MainNavigationPage(catalogService: catalogService),
    );
  }
}
