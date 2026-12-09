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

  testWidgets(
    'Regresi CR-40: menambah jasa ke-3 di Pemotongan Rumput dan ke-4 di Pemangkasan Pohon mengirim seluruh ID lintas kategori dan menyegarkan Layanan Saya (2/5 -> 3/5 -> 4/5)',
    (WidgetTester tester) async {
      final crossCategoryItems = <MitraServiceItem>[
        const MitraServiceItem(
          id: 1,
          categoryId: 1,
          categoryName: 'Bersih-Bersih Rumah',
          serviceName: 'Bersih Rumah Menyeluruh',
          description: 'Pembersihan lengkap ruangan',
          durationMinutes: 120,
          selected: true,
        ),
        const MitraServiceItem(
          id: 4,
          categoryId: 1,
          categoryName: 'Bersih-Bersih Rumah',
          serviceName: 'Menyapu & Mengepel Lantai',
          description: 'Penyapuan dan pengepelan lantai',
          durationMinutes: 120,
          selected: true,
        ),
        const MitraServiceItem(
          id: 5,
          categoryId: 1,
          categoryName: 'Bersih-Bersih Rumah',
          serviceName: 'Membersihkan Barang & Perabot',
          description: 'Pembersihan lemari dan perabot',
          durationMinutes: 120,
          selected: false,
        ),
        const MitraServiceItem(
          id: 2,
          categoryId: 2,
          categoryName: 'Pemotongan Rumput',
          serviceName: 'Pemotongan Rumput Halaman',
          description: 'Pemotongan rumput halaman rumah',
          durationMinutes: 120,
          selected: false,
        ),
        const MitraServiceItem(
          id: 8,
          categoryId: 2,
          categoryName: 'Pemotongan Rumput',
          serviceName: 'Perapian Taman & Semak Hias',
          description: 'Perapian semak hias',
          durationMinutes: 120,
          selected: false,
        ),
        const MitraServiceItem(
          id: 3,
          categoryId: 3,
          categoryName: 'Pemangkasan Pohon',
          serviceName: 'Pemangkasan Pohon & Ranting',
          description: 'Pemangkasan dahan pohon',
          durationMinutes: 120,
          selected: false,
        ),
        const MitraServiceItem(
          id: 10,
          categoryId: 3,
          categoryName: 'Pemangkasan Pohon',
          serviceName: 'Tebang Rapi & Angkut Ranting',
          description: 'Pemotongan cabang berlebih',
          durationMinutes: 120,
          selected: false,
        ),
      ];

      final fakeService = _FakeMitraServicesService(crossCategoryItems);
      var servicesChangedCount = 0;

      await tester.pumpWidget(
        _wrapPage(
          ServicesPage(
            service: fakeService,
            onServicesChanged: () => servicesChangedCount++,
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Awal: 2 jasa terpilih di Kategori 1 (Bersih-Bersih Rumah)
      expect(find.text('2 / 5 jasa'), findsOneWidget);
      expect(find.text('Bersih Rumah Menyeluruh'), findsOneWidget);
      expect(find.text('Menyapu & Mengepel Lantai'), findsOneWidget);

      // Langkah 1: Buka Kategori 2 (Pemotongan Rumput), pilih jasa ke-3 -> Simpan
      await tester.ensureVisible(find.text('2. Pemotongan Rumput'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('2. Pemotongan Rumput'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Pemotongan Rumput Halaman'));
      await tester.pump();
      expect(find.text('Total 3 / 5 jasa'), findsOneWidget);

      await tester.tap(find.text('Simpan Pilihan Layanan'));
      await tester.pumpAndSettle();

      expect(fakeService.updateCalls, hasLength(1));
      expect(fakeService.updateCalls[0], equals([1, 2, 4]));
      expect(servicesChangedCount, 1);
      expect(find.text('Pilihan layanan berhasil disimpan.'), findsOneWidget);
      expect(find.text('3 / 5 jasa'), findsOneWidget);
      expect(find.text('Pemotongan Rumput Halaman'), findsOneWidget);
      expect(find.text('Bersih Rumah Menyeluruh'), findsOneWidget);
      expect(find.text('Menyapu & Mengepel Lantai'), findsOneWidget);

      // Langkah 2: Buka Kategori 3 (Pemangkasan Pohon), pilih jasa ke-4 -> Simpan
      await tester.drag(find.byType(ListView).first, const Offset(0, -300));
      await tester.pumpAndSettle();
      await tester.tap(find.text('3. Pemangkasan Pohon'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Pemangkasan Pohon & Ranting'));
      await tester.pump();
      expect(find.text('Total 4 / 5 jasa'), findsOneWidget);

      await tester.tap(find.text('Simpan Pilihan Layanan'));
      await tester.pumpAndSettle();

      expect(fakeService.updateCalls, hasLength(2));
      expect(fakeService.updateCalls[1], equals([1, 2, 3, 4]));
      expect(servicesChangedCount, 2);
      expect(find.text('4 / 5 jasa'), findsOneWidget);
      expect(find.text('Pemangkasan Pohon & Ranting'), findsOneWidget);
      expect(find.text('Pemotongan Rumput Halaman'), findsOneWidget);
      expect(find.text('Bersih Rumah Menyeluruh'), findsOneWidget);
      expect(find.text('Menyapu & Mengepel Lantai'), findsOneWidget);
    },
  );
}
