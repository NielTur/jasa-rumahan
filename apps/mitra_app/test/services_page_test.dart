import 'dart:async';
import 'dart:ui' show PointerDeviceKind;

import 'package:core/core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mitra_app/main.dart';
import 'package:mitra_app/service/mitra_services_service.dart';
import 'package:mitra_app/theme/app_theme.dart';
import 'package:mitra_app/ui/services_page.dart';

class _FakeMitraServicesService extends MitraServicesService {
  List<MitraServiceItem> items;
  final List<List<int>> updateCalls = [];
  Completer<List<MitraServiceItem>>? pendingUpdate;
  Object? updateError;

  _FakeMitraServicesService(this.items);

  @override
  Future<List<MitraServiceItem>> getServices() async => items;

  @override
  Future<List<MitraServiceItem>> updateServices(List<int> serviceIds) async {
    updateCalls.add(List<int>.from(serviceIds));

    if (pendingUpdate != null) {
      return pendingUpdate!.future;
    }

    if (updateError != null) {
      throw updateError!;
    }

    final selectedSet = serviceIds.toSet();
    items = items
        .map(
          (item) => MitraServiceItem(
            id: item.id,
            categoryId: item.categoryId,
            categoryName: item.categoryName,
            serviceName: item.serviceName,
            description: item.description,
            durationMinutes: item.durationMinutes,
            selected: selectedSet.contains(item.id),
          ),
        )
        .toList();
    return items;
  }
}

List<MitraServiceItem> _sampleServices({Set<int> selectedIds = const {1}}) {
  return [
    MitraServiceItem(
      id: 1,
      categoryId: 1,
      categoryName: 'Bersih-Bersih Rumah',
      serviceName: 'Bersih Rumah Menyeluruh',
      description: 'Pembersihan menyeluruh',
      durationMinutes: 120,
      selected: selectedIds.contains(1),
    ),
    MitraServiceItem(
      id: 2,
      categoryId: 1,
      categoryName: 'Bersih-Bersih Rumah',
      serviceName: 'Menyapu & Mengepel Lantai',
      description: 'Penyapuan dan pengepelan',
      durationMinutes: 90,
      selected: selectedIds.contains(2),
    ),
    MitraServiceItem(
      id: 3,
      categoryId: 4,
      categoryName: 'Pembersihan barang elektronik rumah',
      serviceName: 'Cuci AC Split',
      description: 'Pembersihan unit indoor dan outdoor',
      durationMinutes: 90,
      selected: selectedIds.contains(3),
    ),
  ];
}

Widget _wrapPage(Widget child) {
  return MaterialApp(
    scrollBehavior: const AppScrollBehavior(),
    theme: AppTheme.lightTheme,
    home: Scaffold(body: child),
  );
}

void main() {
  testWidgets(
    'Halaman luar Layanan Saya tidak menampilkan tombol simpan dan memperbaiki subtitle kategori 4',
    (WidgetTester tester) async {
      final fakeService = _FakeMitraServicesService(_sampleServices());

      await tester.pumpWidget(_wrapPage(ServicesPage(service: fakeService)));
      await tester.pumpAndSettle();

      expect(find.text('Simpan Pilihan Layanan Jasa'), findsNothing);
      expect(find.text('Lanjut ke Beranda Mitra'), findsNothing);
      expect(find.text('1 / 5 jasa'), findsOneWidget);
      expect(
        find.text(
          'Pembersihan ruangan, lantai, dapur, sofa, dan perabot (2 layanan)',
        ),
        findsOneWidget,
      );
      expect(
        find.text(
          'Pilih layanan yang kamu kuasai di kategori ini (1 layanan)',
        ),
        findsOneWidget,
      );
    },
  );

  testWidgets(
    'Simpan langsung di dalam kategori mengirim API, menonaktifkan tombol saat proses, dan menyegarkan halaman luar',
    (WidgetTester tester) async {
      final fakeService = _FakeMitraServicesService(_sampleServices());
      final completer = Completer<List<MitraServiceItem>>();
      fakeService.pendingUpdate = completer;

      await tester.pumpWidget(_wrapPage(ServicesPage(service: fakeService)));
      await tester.pumpAndSettle();

      await tester.tap(find.text('1. Bersih-Bersih Rumah'));
      await tester.pumpAndSettle();

      expect(find.text('Simpan Pilihan Layanan'), findsOneWidget);
      expect(find.text('Selesai Pilih di Kategori Ini'), findsNothing);

      await tester.tap(find.text('Menyapu & Mengepel Lantai'));
      await tester.pump();

      await tester.tap(find.text('Simpan Pilihan Layanan'));
      await tester.pump();

      // Tombol dinonaktifkan saat request berlangsung (F-5).
      final buttonFinder = find.ancestor(
        of: find.text('Menyimpan...'),
        matching: find.bySubtype<ButtonStyleButton>(),
      );
      expect(buttonFinder, findsOneWidget);
      final buttonWidget = tester.widget<ButtonStyleButton>(buttonFinder);
      expect(buttonWidget.onPressed, isNull);
      expect(fakeService.updateCalls, hasLength(1));
      expect(fakeService.updateCalls.single, containsAll([1, 2]));

      // Selesaikan respons API dari backend.
      completer.complete(_sampleServices(selectedIds: const {1, 2}));
      await tester.pumpAndSettle();

      expect(find.text('Pilihan layanan berhasil disimpan.'), findsOneWidget);
      expect(find.text('2 / 5 jasa'), findsOneWidget);
      expect(find.text('Menyapu & Mengepel Lantai'), findsOneWidget);
      expect(find.text('Simpan Pilihan Layanan'), findsNothing);
    },
  );

  testWidgets(
    'Error saat simpan di dalam kategori menampilkan pesan tanpa menutup halaman',
    (WidgetTester tester) async {
      final fakeService = _FakeMitraServicesService(_sampleServices())
        ..updateError = const ApiException(
          message: 'Server gagal menyimpan pilihan.',
        );

      await tester.pumpWidget(_wrapPage(ServicesPage(service: fakeService)));
      await tester.pumpAndSettle();

      await tester.tap(find.text('2. Pembersihan barang elektronik rumah'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Cuci AC Split'));
      await tester.pump();

      await tester.tap(find.text('Simpan Pilihan Layanan'));
      await tester.pumpAndSettle();

      expect(find.text('Server gagal menyimpan pilihan.'), findsOneWidget);
      expect(find.text('Simpan Pilihan Layanan'), findsOneWidget);
    },
  );

  testWidgets(
    'Mode onboarding menampilkan tombol Lanjut ke Beranda Mitra dan memvalidasi minimal 1 layanan',
    (WidgetTester tester) async {
      final fakeService = _FakeMitraServicesService(
        _sampleServices(selectedIds: const {}),
      );
      var completed = false;

      await tester.pumpWidget(
        MaterialApp(
          scrollBehavior: const AppScrollBehavior(),
          theme: AppTheme.lightTheme,
          home: ServicesPage(
            isOnboarding: true,
            service: fakeService,
            onOnboardingCompleted: () => completed = true,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Lanjut ke Beranda Mitra'), findsOneWidget);
      expect(find.text('Simpan Pilihan Layanan Jasa'), findsNothing);

      // Belum ada layanan terpilih: gagal lanjut.
      await tester.tap(find.text('Lanjut ke Beranda Mitra'));
      await tester.pumpAndSettle();
      expect(completed, isFalse);

      // Pilih & simpan 1 layanan di dalam kategori.
      await tester.tap(find.text('2. Pembersihan barang elektronik rumah'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Cuci AC Split'));
      await tester.pump();
      await tester.tap(find.text('Simpan Pilihan Layanan'));
      await tester.pumpAndSettle();

      expect(find.text('1 / 5 jasa'), findsOneWidget);

      await tester.tap(find.text('Lanjut ke Beranda Mitra'));
      await tester.pump();
      expect(completed, isTrue);
    },
  );

  test('AppScrollBehavior mendukung mouse, trackpad, touch, dan stylus', () {
    const behavior = AppScrollBehavior();
    expect(
      behavior.dragDevices,
      containsAll({
        PointerDeviceKind.touch,
        PointerDeviceKind.mouse,
        PointerDeviceKind.trackpad,
        PointerDeviceKind.stylus,
      }),
    );
  });
}
