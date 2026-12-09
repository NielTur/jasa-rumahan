// apps/customer_app/test/widget_test.dart
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:core/core.dart';
import 'package:customer_app/main.dart';
import 'package:customer_app/service/auth_service.dart';
import 'package:customer_app/service/booking_service.dart';
import 'package:customer_app/service/catalog_service.dart';
import 'package:customer_app/service/customer_address_service.dart';
import 'package:customer_app/service/customer_order_action_service.dart';
import 'package:customer_app/service/order_history_service.dart';
import 'package:customer_app/theme/app_theme.dart';
import 'package:customer_app/ui/account_page.dart';
import 'package:customer_app/ui/booking_page.dart';
import 'package:customer_app/ui/main_navigation_page.dart';
import 'package:customer_app/ui/midtrans_payment_webview_page.dart';
import 'package:customer_app/ui/order_detail_page.dart';
import 'package:customer_app/ui/order_tracking_page.dart';
import 'package:customer_app/ui/widgets/catalog_widgets.dart';
import 'package:customer_app/ui/widgets/mitra_rating_widgets.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';

class FakeCatalogService extends CatalogService {
  FakeCatalogService({this.failDetailCount = 0});

  int failDetailCount;
  int detailCalls = 0;

  @override
  Future<List<ServiceCategory>> getCategories() async {
    return const [
      ServiceCategory(
        id: 1,
        categoryName: 'Perawatan Rumah',
        description: 'Pembersihan ruangan dan perabot rumah tangga',
      ),
    ];
  }

  @override
  Future<List<ServiceItem>> getServices({int? categoryId}) async {
    return const [
      ServiceItem(
        id: 1,
        categoryId: 1,
        serviceName: 'Bersih Rumah Menyeluruh',
        durationMinutes: 120,
      ),
      ServiceItem(
        id: 2,
        categoryId: 1,
        serviceName: 'Menyapu & Mengepel Lantai',
        durationMinutes: 90,
      ),
    ];
  }

  @override
  Future<ServiceDetail> getServiceDetail(int serviceId) async {
    detailCalls++;
    if (detailCalls <= failDetailCount) {
      throw const ApiException(message: 'Koneksi ke server terputus.');
    }

    return ServiceDetail(
      id: serviceId,
      categoryId: 1,
      serviceName: serviceId == 2
          ? 'Menyapu & Mengepel Lantai'
          : 'Bersih Rumah Menyeluruh',
      description: 'Layanan kebersihan profesional',
      durationMinutes: 120,
      addons: const [],
      prices: const [
        ServicePriceGroup(
          propertyTypeId: 1,
          typeName: 'Rumah',
          sizes: [
            ServicePriceSize(
              propertySizeId: 10,
              sizeName: 'Rumah Kecil',
              price: 75000,
            ),
            ServicePriceSize(
              propertySizeId: 11,
              sizeName: 'Rumah Sedang',
              price: 110000,
            ),
          ],
        ),
        ServicePriceGroup(
          propertyTypeId: 2,
          typeName: 'Apartemen',
          sizes: [
            ServicePriceSize(
              propertySizeId: 20,
              sizeName: 'Apartemen Kecil',
              price: 65000,
            ),
            ServicePriceSize(
              propertySizeId: 21,
              sizeName: 'Apartemen Sedang',
              price: 95000,
            ),
            ServicePriceSize(
              propertySizeId: 22,
              sizeName: 'Apartemen Besar',
              price: 130000,
            ),
          ],
        ),
      ],
    );
  }
}

class FakeBookingService extends BookingService {
  List<int> lastServiceIds = const [];

  @override
  Future<CustomerProfile?> getCustomerProfile() async => null;

  @override
  Future<OrderQuote> getQuote({
    required int serviceId,
    List<int>? serviceIds,
    required int propertySizeId,
    Map<int, int> addonQuantities = const {},
  }) async {
    final ids = (serviceIds != null && serviceIds.isNotEmpty)
        ? List<int>.from(serviceIds)
        : <int>[serviceId];
    lastServiceIds = ids;

    final total = ids.length * 75000;
    return OrderQuote(
      serviceId: ids.first,
      serviceName: ids.length == 1
          ? 'Bersih Rumah Menyeluruh'
          : ids.map((id) => 'Jasa #$id').join(', '),
      propertySizeId: propertySizeId,
      sizeName: 'Rumah Kecil',
      durationMinutes: ids.length == 1 ? 120 : 120 + (ids.length - 1) * 30,
      pricing: QuotePricing(
        servicePrice: total,
        addonsTotal: 0,
        totalPrice: total,
      ),
      addons: const [],
      services: ids
          .map(
            (id) => QuoteServiceLine(
              serviceId: id,
              serviceName: 'Jasa #$id',
              price: 75000,
              durationMinutes: 120,
            ),
          )
          .toList(),
    );
  }
}

class FakeAuthService extends AuthService {
  @override
  Future<CustomerProfile> getProfile() async {
    return const CustomerProfile(
      userId: 7,
      fullName: 'Siti Rahma',
      phone: '081234567890',
      role: 'customer',
      accountStatus: 'active',
    );
  }

  @override
  Future<void> logout() async {
    await UserInfo.clearToken();
  }
}

class FakeCustomerAddressService extends CustomerAddressService {
  @override
  Future<List<CustomerAddress>> getAddresses() async => const [];
}

class FakeEmptyOrderHistoryService extends OrderHistoryService {
  @override
  Future<List<Map<String, dynamic>>> getOrders() async => const [];
}

class FakeOrderHistoryService extends OrderHistoryService {
  FakeOrderHistoryService(this.currentOrder);

  Map<String, dynamic> currentOrder;

  @override
  Future<Map<String, dynamic>> getOrderDetail(String orderCode) async {
    return Map<String, dynamic>.from(currentOrder);
  }

  @override
  Future<List<Map<String, dynamic>>> getStatusHistory(String orderCode) async {
    return const [];
  }
}

class FakeOrderActionService extends CustomerOrderActionService {
  FakeOrderActionService(this.historyService);

  final FakeOrderHistoryService historyService;
  int? lastRating;
  String? lastReview;
  String? lastPhone;

  @override
  Future<Map<String, dynamic>> confirmCompletion({
    required String orderCode,
  }) async {
    final updated = Map<String, dynamic>.from(historyService.currentOrder)
      ..['order_status'] = 'completed'
      ..['can_rate'] = true;
    historyService.currentOrder = updated;
    return updated;
  }

  @override
  Future<Map<String, dynamic>> submitRating(
    String orderCode, {
    required int rating,
    String? review,
    String? phone,
  }) async {
    lastRating = rating;
    lastReview = review?.trim();
    lastPhone = phone;

    final mitra = Map<String, dynamic>.from(
      historyService.currentOrder['mitra'] as Map,
    );
    final prevCount = (mitra['total_reviews'] as num?)?.toInt() ?? 0;
    final prevAvg = (mitra['average_rating'] as num?)?.toDouble() ?? 0.0;
    final nextCount = prevCount + 1;
    final nextAvg = ((prevAvg * prevCount) + rating) / nextCount;
    mitra['average_rating'] = double.parse(nextAvg.toStringAsFixed(1));
    mitra['total_reviews'] = nextCount;

    final updated = Map<String, dynamic>.from(historyService.currentOrder)
      ..['mitra'] = mitra
      ..['rating'] = {
        'rating': rating,
        'review': (review != null && review.trim().isNotEmpty)
            ? review.trim()
            : null,
        'created_at': '2026-11-29T18:00:00+07:00',
      }
      ..['can_rate'] = false;

    historyService.currentOrder = updated;
    return updated;
  }
}

class FakeMutableOrderHistoryService extends OrderHistoryService {
  FakeMutableOrderHistoryService(this.orders);

  List<Map<String, dynamic>> orders;
  int getOrdersCalls = 0;

  @override
  Future<List<Map<String, dynamic>>> getOrders() async {
    getOrdersCalls++;
    return orders.map((item) => Map<String, dynamic>.from(item)).toList();
  }
}

void main() {
  // Penyimpanan lokal dipalsukan supaya halaman Pesanan tidak menunggu
  // SharedPreferences asli (yang tidak tersedia di lingkungan tes).
  setUp(() {
    GoogleFonts.config.allowRuntimeFetching = false;
    SharedPreferences.setMockInitialValues({});
  });

  Widget createTestApp({CatalogService? catalogService}) {
    return MyApp(catalogService: catalogService ?? FakeCatalogService());
  }

  test('ServiceCategory.fromJson memparsing image_url dengan tahan banting', () {
    final withImage = ServiceCategory.fromJson({
      'id': 1,
      'category_name': 'Bersih Rumah',
      'description': 'Layanan bersih rumah',
      'image_url': 'http://127.0.0.1:8000/api/service-categories/1/photo?v=1',
    });
    expect(
      withImage.imageUrl,
      'http://127.0.0.1:8000/api/service-categories/1/photo?v=1',
    );

    final emptyImage = ServiceCategory.fromJson({
      'id': 2,
      'category_name': 'Potong Rumput',
      'image_url': '   ',
    });
    expect(emptyImage.imageUrl, isNull);

    final nullImage = ServiceCategory.fromJson({
      'id': 3,
      'category_name': 'Pangkas Pohon',
    });
    expect(nullImage.imageUrl, isNull);
  });

  testWidgets(
    'Beranda menampilkan promo dengan indikator bawah, tanpa filter chip, dan kartu katalog ringkas',
    (tester) async {
      await tester.pumpWidget(createTestApp());
      await tester.pumpAndSettle();

      expect(find.text('Promo Spesial'), findsOneWidget);
      expect(find.text('Pilih layanan'), findsOneWidget);
      // Filter chip kategori di bawah "Pilih layanan" sudah dihapus.
      expect(find.byType(FilterChip), findsNothing);
      expect(find.text('Semua'), findsNothing);
      expect(find.byType(CategoryCatalogTile), findsOneWidget);
      expect(find.text('2 pilihan layanan'), findsOneWidget);
      // Chip daftar jasa di kartu katalog sudah dihapus agar tampilan ringkas.
      expect(find.text('Bersih Rumah Menyeluruh'), findsNothing);
      expect(find.text('Menyapu & Mengepel Lantai'), findsNothing);
      expect(find.text('Beranda'), findsOneWidget);

      // Indikator dot promo bisa diketuk untuk pindah ke slide ke-2.
      final slide2Dot = find.bySemanticsLabel('Slide promo 2');
      expect(slide2Dot, findsOneWidget);
      await tester.tap(slide2Dot);
      await tester.pumpAndSettle();
      expect(find.text('Taman Rapi & Rumput Segar'), findsOneWidget);
    },
  );

  testWidgets(
    'Mengetuk kartu kategori di Beranda langsung membuka Checkout Pesanan (BookingPage) dengan default kosong',
    (tester) async {
      final catalog = FakeCatalogService();
      await tester.pumpWidget(createTestApp(catalogService: catalog));
      await tester.pumpAndSettle();

      await tester.tap(find.byType(CategoryCatalogTile));
      await tester.pumpAndSettle();

      expect(find.byType(BookingPage), findsOneWidget);
      expect(find.text('Checkout Pesanan'), findsOneWidget);
      expect(find.text('Pilih Layanan Jasa'), findsOneWidget);
      expect(find.text('0 / 3 dipilih'), findsOneWidget);
      expect(find.text('Belum ada layanan dipilih'), findsOneWidget);
      expect(find.text('Rumah'), findsOneWidget);
      expect(find.text('Rumah Kecil'), findsNothing);
      expect(
        find.text('Pilih jenis properti untuk melihat pilihan ukuran.'),
        findsOneWidget,
      );
      expect(catalog.detailCalls, 1);
    },
  );

  testWidgets(
    'Mengetuk banner Promo Spesial langsung membuka Checkout Pesanan (BookingPage)',
    (tester) async {
      final catalog = FakeCatalogService();
      await tester.pumpWidget(createTestApp(catalogService: catalog));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Paket Bersih-Bersih Rumah'));
      await tester.pumpAndSettle();

      expect(find.byType(BookingPage), findsOneWidget);
      expect(find.text('Checkout Pesanan'), findsOneWidget);
      expect(find.text('0 / 3 dipilih'), findsOneWidget);
      expect(find.text('Rumah'), findsOneWidget);
      expect(find.text('Rumah Kecil'), findsNothing);
      expect(catalog.detailCalls, 1);
    },
  );

  testWidgets(
    'BookingPage menampilkan state error dan tombol Coba lagi saat gagal memuat detail awal',
    (tester) async {
      final catalog = FakeCatalogService(failDetailCount: 1);
      await tester.pumpWidget(
        MaterialApp(
          home: BookingPage(
            initialService: const ServiceItem(
              id: 1,
              categoryId: 1,
              serviceName: 'Bersih Rumah Menyeluruh',
              durationMinutes: 120,
            ),
            categoryName: 'Perawatan Rumah',
            catalogService: catalog,
            bookingService: FakeBookingService(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Koneksi ke server terputus.'), findsOneWidget);
      expect(find.text('Coba lagi'), findsOneWidget);

      await tester.tap(find.text('Coba lagi'));
      await tester.pumpAndSettle();

      expect(find.text('Pilih Layanan Jasa'), findsOneWidget);
      expect(find.text('0 / 3 dipilih'), findsOneWidget);
      expect(find.text('Rumah'), findsOneWidget);
      expect(catalog.detailCalls, 2);
    },
  );

  test('formatMitraRatingLabel menampilkan ★ - saat belum ada rating nyata', () {
    expect(formatMitraRatingLabel(null, 0), '★ -');
    expect(formatMitraRatingLabel(4.8, 0), '★ -');
    expect(formatMitraRatingLabel(4.8, 3), '★ 4.8 (3 ulasan)');
    expect(formatMitraRatingLabel(5, 1), '★ 5.0 (1 ulasan)');
  });

  testWidgets(
    'OrderDetailPage menampilkan rating ★ - lalu memunculkan form & menyimpan rating setelah konfirmasi selesai',
    (tester) async {
      final historyService = FakeOrderHistoryService({
        'order_code': 'JR-TEST01',
        'order_status': 'mitra_completed',
        'customer_phone': '081200001111',
        'service_address': 'Jl. Mawar No. 10, Jakarta',
        'duration_minutes': 120,
        'service': {'service_name': 'Bersih Rumah Menyeluruh'},
        'property_size': {'size_name': 'Rumah Kecil'},
        'pricing': {'service_price': 75000, 'total_price': 75000},
        'payment': {'payment_status': 'paid'},
        'mitra': {
          'full_name': 'Andi Pratama',
          'phone': '081234567890',
          'photo_url': null,
          'average_rating': null,
          'total_reviews': 0,
        },
        'rating': null,
        'can_rate': false,
      });
      final actionService = FakeOrderActionService(historyService);

      await tester.pumpWidget(
        MaterialApp(
          home: OrderDetailPage(
            orderCode: 'JR-TEST01',
            orderService: historyService,
            actionService: actionService,
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Sebelum selesai, kartu mitra tampil dengan rating ★ -, tombol Telepon & Chat 1 baris,
      // tanpa tombol Salin No. HP dan tanpa nomor HP mentah mitra.
      expect(find.text('Andi Pratama'), findsOneWidget);
      expect(find.text('★ -'), findsOneWidget);
      expect(find.text('Beri Rating Mitra'), findsNothing);
      expect(find.text('Telepon'), findsOneWidget);
      expect(find.text('Chat'), findsOneWidget);
      expect(find.text('Salin No. HP'), findsNothing);
      expect(find.text('Chat Mitra'), findsNothing);
      expect(find.textContaining('081234567890'), findsNothing);

      final teleponRect = tester.getRect(find.text('Telepon'));
      final chatRect = tester.getRect(find.text('Chat'));
      expect((teleponRect.center.dy - chatRect.center.dy).abs(), lessThan(2.0));
      expect(chatRect.left, greaterThan(teleponRect.right));

      // Konfirmasi pekerjaan selesai -> form Beri Rating Mitra langsung muncul.
      await tester.tap(find.text('Konfirmasi Pekerjaan Selesai'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Ya, Selesai'));
      await tester.pumpAndSettle();

      expect(find.text('Beri Rating Mitra'), findsOneWidget);

      // Pilih 5 bintang + isi ulasan lalu kirim rating.
      await tester.tap(find.bySemanticsLabel('Bintang 5'));
      await tester.pumpAndSettle();
      expect(find.text('Sangat Memuaskan'), findsOneWidget);

      await tester.enterText(
        find.byType(TextField),
        'Kerja sangat rapi dan ramah!',
      );
      await tester.ensureVisible(find.text('Kirim Rating'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Kirim Rating'));
      await tester.pumpAndSettle();

      expect(actionService.lastRating, 5);
      expect(actionService.lastReview, 'Kerja sangat rapi dan ramah!');
      expect(find.text('Rating Anda untuk Mitra'), findsOneWidget);
      expect(find.text('5 / 5'), findsOneWidget);
      expect(find.text('"Kerja sangat rapi dan ramah!"'), findsOneWidget);
      expect(find.text('★ 5.0 (1 ulasan)'), findsOneWidget);
    },
  );

  testWidgets(
    'OrderTrackingPage menampilkan info mitra & form rating untuk guest saat pesanan selesai',
    (tester) async {
      final historyService = FakeOrderHistoryService({
        'order_code': 'JR-GUEST99',
        'order_status': 'completed',
        'customer_phone': '081299988877',
        'mitra': {
          'full_name': 'Dewi Lestari',
          'phone': '081355566677',
          'photo_url': null,
          'average_rating': 4.5,
          'total_reviews': 2,
        },
        'rating': null,
        'can_rate': true,
      });
      final actionService = FakeOrderActionService(historyService);

      await tester.pumpWidget(
        MaterialApp(
          home: OrderTrackingPage(
            orderCode: 'JR-GUEST99',
            orderService: historyService,
            actionService: actionService,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Dewi Lestari'), findsOneWidget);
      expect(find.text('★ 4.5 (2 ulasan)'), findsOneWidget);
      expect(find.text('Beri Rating Mitra'), findsOneWidget);
      expect(find.text('Telepon'), findsOneWidget);
      expect(find.text('Chat'), findsOneWidget);
      expect(find.text('Salin No. HP'), findsNothing);
      expect(find.textContaining('081355566677'), findsNothing);

      final teleponRect = tester.getRect(find.text('Telepon'));
      final chatRect = tester.getRect(find.text('Chat'));
      expect((teleponRect.center.dy - chatRect.center.dy).abs(), lessThan(2.0));
      expect(chatRect.left, greaterThan(teleponRect.right));

      await tester.ensureVisible(find.bySemanticsLabel('Bintang 4'));
      await tester.pumpAndSettle();
      await tester.tap(find.bySemanticsLabel('Bintang 4'));
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.text('Kirim Rating'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Kirim Rating'));
      await tester.pumpAndSettle();

      expect(actionService.lastRating, 4);
      expect(actionService.lastPhone, '081299988877');
      expect(find.text('Rating Anda untuk Mitra'), findsOneWidget);
      expect(find.text('4 / 5'), findsOneWidget);
    },
  );

  testWidgets(
    'Kartu Mitra di OrderDetailPage menjaga privasi nomor HP, tombol Telepon/Chat 1 baris di layar 360px, dan menangani fallback panggilan',
    (tester) async {
      tester.view.physicalSize = const Size(360, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final emptyPhoneHistory = FakeOrderHistoryService({
        'order_code': 'JR-PRIV01',
        'order_status': 'on_the_way',
        'customer_phone': '081200001111',
        'service_address': 'Jl. Melati No. 5, Jakarta',
        'duration_minutes': 120,
        'service': {'service_name': 'Bersih Rumah Menyeluruh'},
        'property_size': {'size_name': 'Rumah Kecil'},
        'pricing': {'service_price': 75000, 'total_price': 75000},
        'payment': {'payment_status': 'paid'},
        'mitra': {
          'full_name': 'Rudi Hartono',
          'phone': '',
          'photo_url': null,
          'average_rating': 4.9,
          'total_reviews': 5,
        },
      });

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: OrderDetailPage(
            orderCode: 'JR-PRIV01',
            orderService: emptyPhoneHistory,
            actionService: FakeOrderActionService(emptyPhoneHistory),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Rudi Hartono'), findsOneWidget);
      expect(find.text('Terverifikasi'), findsOneWidget);
      expect(find.text('★ 4.9 (5 ulasan)'), findsOneWidget);
      expect(find.text('Salin No. HP'), findsNothing);
      expect(find.text('Chat Mitra'), findsNothing);
      expect(find.text('Riwayat Chat'), findsNothing);

      final teleponFinder = find.widgetWithText(OutlinedButton, 'Telepon');
      final chatFinder = find.widgetWithText(FilledButton, 'Chat');
      expect(teleponFinder, findsOneWidget);
      expect(chatFinder, findsOneWidget);

      await tester.ensureVisible(teleponFinder);
      await tester.pumpAndSettle();

      final tRect = tester.getRect(teleponFinder);
      final cRect = tester.getRect(chatFinder);
      expect((tRect.center.dy - cRect.center.dy).abs(), lessThan(2.0));
      expect(cRect.left, greaterThan(tRect.right));
      expect(tester.takeException(), isNull);

      // Nomor kosong -> SnackBar nomor belum tersedia.
      await tester.tap(teleponFinder);
      await tester.pumpAndSettle();
      expect(
        find.text('Nomor telepon mitra belum tersedia.'),
        findsOneWidget,
      );

      // Nomor terisi (termasuk spasi/tanda hubung) -> dibersihkan menjadi URI tel:
      // dan jika gagal meluncurkan dialer tampilkan pesan ramah tanpa membocorkan nomor.
      Uri? launchedUri;
      final validPhoneHistory = FakeOrderHistoryService({
        'order_code': 'JR-PRIV02',
        'order_status': 'confirmed',
        'customer_phone': '081200001111',
        'service_address': 'Jl. Melati No. 5, Jakarta',
        'duration_minutes': 120,
        'service': {'service_name': 'Bersih Rumah Menyeluruh'},
        'property_size': {'size_name': 'Rumah Kecil'},
        'pricing': {'service_price': 75000, 'total_price': 75000},
        'payment': {'payment_status': 'paid'},
        'mitra': {
          'full_name': 'Rudi Hartono',
          'phone': '0819-8765 4321',
          'photo_url': null,
          'average_rating': 4.9,
          'total_reviews': 5,
        },
      });

      await tester.pumpWidget(
        MaterialApp(
          key: const ValueKey('app-priv-2'),
          theme: AppTheme.lightTheme,
          home: OrderDetailPage(
            key: const ValueKey('order-priv-2'),
            orderCode: 'JR-PRIV02',
            orderService: validPhoneHistory,
            actionService: FakeOrderActionService(validPhoneHistory),
            onLaunchUrl: (uri) async {
              launchedUri = uri;
              return false;
            },
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.textContaining('0819'), findsNothing);
      await tester.ensureVisible(teleponFinder);
      await tester.pumpAndSettle();
      await tester.tap(teleponFinder);
      await tester.pumpAndSettle();

      expect(launchedUri, Uri(scheme: 'tel', path: '081987654321'));
      expect(
        find.text('Perangkat ini tidak mendukung panggilan telepon langsung.'),
        findsOneWidget,
      );
      expect(find.textContaining('081987654321'), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('Navigasi membuka halaman pesanan', (tester) async {
    await tester.pumpWidget(createTestApp());
    await tester.pumpAndSettle();

    await tester.tap(find.text('Pesanan'));
    await tester.pumpAndSettle();

    expect(find.text('Belum ada pesanan'), findsOneWidget);
  });

  testWidgets('Navigasi membuka halaman akun', (tester) async {
    await tester.pumpWidget(createTestApp());
    await tester.pumpAndSettle();

    await tester.tap(find.text('Akun'));
    await tester.pumpAndSettle();

    expect(find.text('Pengguna Tamu'), findsOneWidget);
  });

  testWidgets(
    'BookingPage default 0 layanan & properti kosong, tanpa awalan Mulai, validasi submit, dan maks 3 layanan',
    (tester) async {
      final booking = FakeBookingService();
      const fourServices = [
        ServiceItem(
          id: 1,
          categoryId: 1,
          serviceName: 'Bersih Rumah Menyeluruh',
          durationMinutes: 120,
          startingPrice: 65000,
        ),
        ServiceItem(
          id: 2,
          categoryId: 1,
          serviceName: 'Menyapu & Mengepel Lantai',
          durationMinutes: 90,
          startingPrice: 70000,
        ),
        ServiceItem(
          id: 3,
          categoryId: 1,
          serviceName: 'Membersihkan Dapur',
          durationMinutes: 90,
          startingPrice: 85000,
        ),
        ServiceItem(
          id: 4,
          categoryId: 1,
          serviceName: 'Membersihkan Kamar Mandi',
          durationMinutes: 60,
          startingPrice: 80000,
        ),
      ];

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: BookingPage(
            initialService: fourServices.first,
            categoryName: 'Perawatan Rumah',
            categoryServices: fourServices,
            catalogService: FakeCatalogService(),
            bookingService: booking,
            nowOverride: DateTime(2026, 12, 2, 14, 0),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // 1. Default kosong: 0 layanan, 0 properti/ukuran, total Rp 0, tanpa kata "Mulai ".
      expect(find.text('0 / 3 dipilih'), findsOneWidget);
      expect(find.text('Belum ada layanan dipilih'), findsOneWidget);
      expect(find.text('Rp 0'), findsOneWidget);
      expect(booking.lastServiceIds, isEmpty);

      expect(find.text('Rp 65.000'), findsOneWidget);
      expect(find.text('Rp 70.000'), findsOneWidget);
      expect(find.text('Rp 85.000'), findsOneWidget);
      expect(find.text('Rp 80.000'), findsOneWidget);
      expect(find.textContaining('Mulai '), findsNothing);

      expect(find.text('Rumah'), findsOneWidget);
      expect(find.text('Apartemen'), findsOneWidget);
      expect(
        find.text('Pilih jenis properti untuk melihat pilihan ukuran.'),
        findsOneWidget,
      );
      expect(find.text('Rumah Kecil'), findsNothing);

      // 2. Submit saat 0 layanan -> tampil pesan validasi layanan.
      await tester.tap(find.text('Lanjut ke Pembayaran'));
      await tester.pumpAndSettle();
      expect(
        find.text('Pilih minimal 1 layanan jasa terlebih dahulu.'),
        findsOneWidget,
      );

      // 3. Pilih jenis properti "Rumah" dulu (saat 0 layanan): daftar ukuran tampil kosong tanpa harga tunggal.
      await tester.ensureVisible(find.text('Rumah'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Rumah'));
      await tester.pumpAndSettle();

      expect(find.text('Rumah Kecil'), findsOneWidget);
      expect(find.text('Rumah Sedang'), findsOneWidget);
      expect(find.byIcon(Icons.radio_button_checked_rounded), findsNothing);
      expect(find.text('Rp 75.000'), findsNothing);

      // 4. Pilih layanan ke-1 -> ukuran tetap belum terpilih secara otomatis, total masih Rp 0.
      await tester.drag(find.byType(ListView), const Offset(0, 400));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Bersih Rumah Menyeluruh'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Bersih Rumah Menyeluruh'));
      await tester.pumpAndSettle();

      expect(find.text('1 / 3 dipilih'), findsOneWidget);
      expect(find.byIcon(Icons.radio_button_checked_rounded), findsNothing);
      expect(find.text('Rp 0'), findsOneWidget);

      // Submit saat 1 layanan tetapi 0 ukuran -> tampil pesan validasi ukuran properti.
      await tester.tap(find.text('Lanjut ke Pembayaran'));
      await tester.pumpAndSettle();
      expect(
        find.text('Pilih ukuran properti terlebih dahulu.'),
        findsOneWidget,
      );

      // 5. Pilih ukuran "Rumah Kecil" -> quote dihitung & total pembayaran muncul.
      await tester.drag(find.byType(ListView), const Offset(0, -350));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Rumah Kecil'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Rumah Kecil'));
      await tester.pumpAndSettle();

      expect(booking.lastServiceIds, [1]);
      expect(find.byIcon(Icons.radio_button_checked_rounded), findsOneWidget);
      expect(find.text('Rp 0'), findsNothing);
      expect(find.textContaining('Mulai '), findsNothing);

      // 6. Tambah layanan ke-2 dan ke-3 -> maksimal 3, layanan ke-4 ditolak.
      await tester.drag(find.byType(ListView), const Offset(0, 350));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Menyapu & Mengepel Lantai'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Menyapu & Mengepel Lantai'));
      await tester.pumpAndSettle();
      expect(find.text('2 / 3 dipilih'), findsOneWidget);
      expect(booking.lastServiceIds, [1, 2]);
      expect(find.text('Total Pembayaran (2 jasa)'), findsOneWidget);

      await tester.ensureVisible(find.text('Membersihkan Dapur'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Membersihkan Dapur'));
      await tester.pumpAndSettle();
      expect(find.text('3 / 3 dipilih'), findsOneWidget);
      expect(booking.lastServiceIds, [1, 2, 3]);
      expect(find.text('Total Pembayaran (3 jasa)'), findsOneWidget);

      await tester.ensureVisible(find.text('Membersihkan Kamar Mandi'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Membersihkan Kamar Mandi'));
      await tester.pumpAndSettle();
      expect(
        find.text('Maksimal 3 layanan jasa dalam satu pesanan.'),
        findsOneWidget,
      );
      expect(find.text('3 / 3 dipilih'), findsOneWidget);
      expect(booking.lastServiceIds, [1, 2, 3]);
      expect(find.textContaining('Mulai '), findsNothing);
    },
  );

  testWidgets(
    'BookingPage menampilkan UI Jadwal Kedatangan ringkas 2 kolom & bebas overflow pada layar sempit',
    (tester) async {
      const sampleService = ServiceItem(
        id: 1,
        categoryId: 1,
        serviceName: 'Bersih Rumah Menyeluruh',
        durationMinutes: 120,
        startingPrice: 65000,
      );

      // Layar lebar (>= 420px): 2 kolom berdampingan Tanggal & Jam Kedatangan + badge Hari ini.
      tester.view.physicalSize = const Size(800, 1000);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: BookingPage(
            initialService: sampleService,
            categoryName: 'Perawatan Rumah',
            categoryServices: const [sampleService],
            catalogService: FakeCatalogService(),
            bookingService: FakeBookingService(),
            nowOverride: DateTime(2026, 12, 2, 14, 0),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.text('Jadwal Kedatangan'));
      await tester.pumpAndSettle();

      expect(find.text('Jadwal Kedatangan'), findsOneWidget);
      expect(find.text('Tanggal'), findsOneWidget);
      expect(find.text('Jam Kedatangan'), findsOneWidget);
      expect(find.text('Rab, 2 Des 2026'), findsOneWidget);
      expect(find.text('Hari ini'), findsOneWidget);
      expect(find.text('16:00 WIB'), findsOneWidget);
      expect(
        find.textContaining('Est. selesai 18:00 WIB (±2 jam)', findRichText: true),
        findsOneWidget,
      );
      expect(
        find.textContaining('Jam operasional 08:00 – 20:00 WIB', findRichText: true),
        findsOneWidget,
      );

      // Elemen lama yang harus sudah dihapus.
      expect(find.text('Kalender'), findsNothing);
      expect(find.text('Pilih Jam'), findsNothing);
      expect(find.text('08:00'), findsNothing);
      expect(find.text('10:00'), findsNothing);
      expect(find.text('13:00'), findsNothing);
      expect(find.text('15:00'), findsNothing);
      expect(find.text('17:00'), findsNothing);

      // Pastikan label Tanggal dan Jam Kedatangan sejajar horizontal (2 kolom).
      final tanggalPos = tester.getTopLeft(find.text('Tanggal'));
      final jamPos = tester.getTopLeft(find.text('Jam Kedatangan'));
      expect((tanggalPos.dy - jamPos.dy).abs(), lessThan(2.0));
      expect(jamPos.dx, greaterThan(tanggalPos.dx));

      // Layar sangat sempit (< 420px): menyusun vertikal rapi bebas overflow,
      // serta setelah pukul 16:00 WIB otomatis bergeser ke besok tanpa badge Hari ini.
      tester.view.physicalSize = const Size(360, 900);
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: BookingPage(
            key: const ValueKey('narrow-booking'),
            initialService: sampleService,
            categoryName: 'Perawatan Rumah',
            categoryServices: const [sampleService],
            catalogService: FakeCatalogService(),
            bookingService: FakeBookingService(),
            nowOverride: DateTime(2026, 12, 2, 17, 0),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.text('Jadwal Kedatangan'));
      await tester.pumpAndSettle();

      expect(find.text('Kam, 3 Des 2026'), findsOneWidget);
      expect(find.text('Hari ini'), findsNothing);
      expect(find.text('09:00 WIB'), findsOneWidget);
      expect(
        find.textContaining('Est. selesai 11:00 WIB (±2 jam)', findRichText: true),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'BookingPage tombol info (i) membuka popup panduan ukuran Rumah & Apartemen dan tombol Mengerti menutupnya',
    (tester) async {
      const sampleService = ServiceItem(
        id: 1,
        categoryId: 1,
        serviceName: 'Bersih Rumah Menyeluruh',
        durationMinutes: 120,
        startingPrice: 65000,
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: BookingPage(
            initialService: sampleService,
            categoryName: 'Perawatan Rumah',
            categoryServices: const [sampleService],
            catalogService: FakeCatalogService(),
            bookingService: FakeBookingService(),
            nowOverride: DateTime(2026, 12, 2, 14, 0),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final infoButton = find.byTooltip('Panduan ukuran properti');
      expect(infoButton, findsOneWidget);

      await tester.ensureVisible(infoButton);
      await tester.pumpAndSettle();
      await tester.tap(infoButton);
      await tester.pumpAndSettle();

      final dialogFinder = find.byType(AlertDialog);
      expect(dialogFinder, findsOneWidget);
      expect(find.text('Panduan Ukuran Properti'), findsOneWidget);

      expect(find.text('Rumah Kecil'), findsOneWidget);
      expect(find.text('Rumah Sedang'), findsOneWidget);
      expect(find.text('Rumah Besar'), findsOneWidget);
      expect(find.text('Apartemen Kecil'), findsOneWidget);
      expect(find.text('Apartemen Sedang'), findsOneWidget);
      expect(find.text('Apartemen Besar'), findsOneWidget);

      expect(
        find.descendant(of: dialogFinder, matching: find.byType(ElevatedButton)),
        findsNothing,
      );

      final mengertiButton = find.descendant(
        of: dialogFinder,
        matching: find.widgetWithText(FilledButton, 'Mengerti'),
      );
      expect(mengertiButton, findsOneWidget);
      expect(tester.getSize(mengertiButton).height, lessThanOrEqualTo(44));

      await tester.tap(mengertiButton);
      await tester.pumpAndSettle();

      expect(find.byType(AlertDialog), findsNothing);
    },
  );

  testWidgets(
    'Sticky bottom bar BookingPage bersih & proporsional di layar 360x800 serta tampilkan warning SnackBar saat klik kosong',
    (tester) async {
      const sampleService = ServiceItem(
        id: 1,
        categoryId: 1,
        serviceName: 'Bersih Rumah Menyeluruh',
        durationMinutes: 120,
        startingPrice: 65000,
      );

      tester.view.physicalSize = const Size(360, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: BookingPage(
            initialService: sampleService,
            categoryName: 'Perawatan Rumah',
            categoryServices: const [sampleService],
            catalogService: FakeCatalogService(),
            bookingService: FakeBookingService(),
            nowOverride: DateTime(2026, 12, 2, 14, 0),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final bottomBarFinder = find.byKey(
        const ValueKey('booking-sticky-bottom-bar'),
      );
      expect(bottomBarFinder, findsOneWidget);

      // Tidak ada suffix teks petunjuk di sticky bottom bar.
      expect(
        find.descendant(
          of: bottomBarFinder,
          matching: find.text('Total Pembayaran'),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: bottomBarFinder,
          matching: find.textContaining('Pilih layanan'),
        ),
        findsNothing,
      );
      expect(
        find.descendant(
          of: bottomBarFinder,
          matching: find.textContaining('Pilih ukuran'),
        ),
        findsNothing,
      );

      final ctaButtonFinder = find.descendant(
        of: bottomBarFinder,
        matching: find.widgetWithText(FilledButton, 'Lanjut ke Pembayaran'),
      );
      expect(ctaButtonFinder, findsOneWidget);

      final ctaTextWidget = tester.widget<Text>(
        find.descendant(
          of: ctaButtonFinder,
          matching: find.text('Lanjut ke Pembayaran'),
        ),
      );
      expect(ctaTextWidget.overflow, isNot(TextOverflow.ellipsis));

      // Seluruh bounding box tombol harus berada di dalam bounding box bottom bar.
      final barRect = tester.getRect(bottomBarFinder);
      final buttonRect = tester.getRect(ctaButtonFinder);
      expect(buttonRect.left, greaterThanOrEqualTo(barRect.left));
      expect(buttonRect.right, lessThanOrEqualTo(barRect.right));
      expect(buttonRect.top, greaterThanOrEqualTo(barRect.top));
      expect(buttonRect.bottom, lessThanOrEqualTo(barRect.bottom));
      expect(tester.takeException(), isNull);

      // Mengetuk tombol saat 0 layanan -> warning SnackBar dengan ikon warning.
      await tester.tap(ctaButtonFinder);
      await tester.pumpAndSettle();
      expect(
        find.text('Pilih minimal 1 layanan jasa terlebih dahulu.'),
        findsOneWidget,
      );
      expect(find.byIcon(Icons.warning_amber_rounded), findsOneWidget);

      // Pilih 1 layanan, lalu ketuk tombol saat 0 ukuran properti -> warning SnackBar ukuran.
      await tester.tap(find.text('Bersih Rumah Menyeluruh'));
      await tester.pumpAndSettle();
      await tester.tap(ctaButtonFinder);
      await tester.pumpAndSettle();
      expect(
        find.text('Pilih ukuran properti terlebih dahulu.'),
        findsOneWidget,
      );
      expect(find.byIcon(Icons.warning_amber_rounded), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Tombol Logout di AccountPage berada di paling bawah di bawah RIWAYAT PESANAN dan dialog Keluar kompak',
    (tester) async {
      await UserInfo.saveToken('dummy-customer-token');

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: AccountPage(
            authService: FakeAuthService(),
            addressService: FakeCustomerAddressService(),
            orderHistoryService: FakeEmptyOrderHistoryService(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Siti Rahma'), findsOneWidget);
      expect(find.text('Beralih ke Mode Tamu (Logout)'), findsNothing);

      final logoutButtonFinder = find.widgetWithText(
        OutlinedButton,
        'Keluar dari Akun (Mode Tamu)',
      );
      expect(logoutButtonFinder, findsOneWidget);

      // Pastikan tombol logout tidak berada di dalam kartu profil bagian atas.
      final topProfileCard = find.ancestor(
        of: find.text('Siti Rahma'),
        matching: find.byType(Card),
      );
      expect(topProfileCard, findsOneWidget);
      expect(
        find.descendant(of: topProfileCard, matching: logoutButtonFinder),
        findsNothing,
      );

      // Pastikan posisi tombol logout berada di bawah seksi RIWAYAT PESANAN.
      final riwayatBottom = tester.getBottomLeft(find.text('RIWAYAT PESANAN'));
      final logoutTop = tester.getTopLeft(logoutButtonFinder);
      expect(logoutTop.dy, greaterThan(riwayatBottom.dy));

      await tester.ensureVisible(logoutButtonFinder);
      await tester.pumpAndSettle();
      await tester.tap(logoutButtonFinder);
      await tester.pumpAndSettle();

      expect(find.text('Beralih ke Mode Tamu'), findsOneWidget);

      final dialogFinder = find.byType(AlertDialog);
      expect(dialogFinder, findsOneWidget);
      expect(
        find.descendant(of: dialogFinder, matching: find.byType(ElevatedButton)),
        findsNothing,
      );

      final keluarButtonFinder = find.descendant(
        of: dialogFinder,
        matching: find.widgetWithText(FilledButton, 'Keluar'),
      );
      expect(keluarButtonFinder, findsOneWidget);

      final buttonSize = tester.getSize(keluarButtonFinder);
      final dialogSize = tester.getSize(dialogFinder);
      expect(buttonSize.width, lessThan(dialogSize.width * 0.6));
      expect(buttonSize.height, lessThanOrEqualTo(48));
    },
  );

  test(
    'classifyMidtransNavigation membedakan URL Midtrans, deep-link e-wallet, dan callback finish',
    () {
      expect(
        classifyMidtransNavigation(
          'https://app.sandbox.midtrans.com/snap/v4/redirection/abc123',
        ),
        MidtransNavigationAction.allow,
      );
      expect(
        classifyMidtransNavigation(
          'https://app.sandbox.midtrans.com/snap/v4/redirection/abc123?transaction_status=settlement',
        ),
        MidtransNavigationAction.allow,
      );
      expect(
        classifyMidtransNavigation('gojek://gopay/merchanttransfer?tref=123'),
        MidtransNavigationAction.externalApp,
      );
      expect(
        classifyMidtransNavigation('shopeeid://home?code=abc'),
        MidtransNavigationAction.externalApp,
      );
      expect(
        classifyMidtransNavigation('intent://scan/#Intent;scheme=dana;end'),
        MidtransNavigationAction.externalApp,
      );
      expect(
        classifyMidtransNavigation(
          'http://127.0.0.1:8000/payment/finish?order_id=JR-123&status_code=200&transaction_status=settlement',
        ),
        MidtransNavigationAction.finishAndClose,
      );
      expect(
        classifyMidtransNavigation(
          'https://merchant.example.com/checkout?transaction_status=capture',
        ),
        MidtransNavigationAction.finishAndClose,
      );
      expect(
        classifyMidtransNavigation('http://127.0.0.1:8000/finish'),
        MidtransNavigationAction.finishAndClose,
      );
    },
  );

  testWidgets(
    'Tab Akun otomatis memuat ulang riwayat pesanan terbaru saat berpindah tab',
    (tester) async {
      await AppFormatters.initialize();
      await UserInfo.saveToken('dummy-customer-token');

      final historyService = FakeMutableOrderHistoryService([
        {
          'order_code': 'JR-BC424V46',
          'order_status': 'cancelled',
          'scheduled_at': '2026-12-13T09:00:00+07:00',
          'service': {'service_name': 'Bersih Rumah Menyeluruh'},
          'property_size': {'size_name': 'Rumah Kecil'},
          'pricing': {'total_price': 175000},
        },
      ]);

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: MainNavigationPage(
            catalogService: FakeCatalogService(),
            authService: FakeAuthService(),
            addressService: FakeCustomerAddressService(),
            orderHistoryService: historyService,
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Pesanan baru masuk setelah aplikasi berjalan (mis. selesai dari tab lain).
      historyService.orders.insert(0, {
        'order_code': 'JR-AVP8Q2B5',
        'order_status': 'completed',
        'scheduled_at': '2026-12-06T10:00:00+07:00',
        'service': {'service_name': 'Bersih Rumah Menyeluruh'},
        'property_size': {'size_name': 'Rumah Kecil'},
        'pricing': {'total_price': 100000},
      });

      // Berpindah ke tab Akun harus otomatis memicu refresh dan menampilkan pesanan baru.
      await tester.tap(find.text('Akun'));
      await tester.pumpAndSettle();

      expect(historyService.getOrdersCalls, greaterThanOrEqualTo(2));
      expect(find.textContaining('#JR-AVP8Q2B5'), findsOneWidget);
      expect(find.textContaining('#JR-BC424V46'), findsOneWidget);
    },
  );
}
