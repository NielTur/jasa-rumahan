import 'dart:typed_data';

import 'package:core/core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mitra_app/service/auth_service.dart';
import 'package:mitra_app/service/dashboard_service.dart';
import 'package:mitra_app/service/mitra_offer_service.dart';
import 'package:mitra_app/service/mitra_order_service.dart';
import 'package:mitra_app/service/mitra_profile_service.dart';
import 'package:mitra_app/service/mitra_services_service.dart';
import 'package:mitra_app/theme/app_colors.dart';
import 'package:mitra_app/ui/main_navigation_page.dart';
import 'package:mitra_app/ui/profile_page.dart';
import 'package:mitra_app/ui/register_page.dart';

class _FakeAuthService extends AuthService {
  bool registerCalled = false;
  List<int>? lastPhotoBytes;
  String? lastPhotoFileName;

  @override
  Future<AuthUser> register({
    required String fullName,
    required String phone,
    required String password,
    required String passwordConfirmation,
    required String serviceArea,
    required List<int> photoBytes,
    required String photoFileName,
  }) async {
    registerCalled = true;
    lastPhotoBytes = photoBytes;
    lastPhotoFileName = photoFileName;
    return AuthUser(
      userId: 99,
      fullName: fullName,
      phone: phone,
      role: 'mitra',
      accountStatus: 'active',
      mitraId: 12,
      verificationStatus: 'approved',
      photoUrl: null,
      averageRating: null,
      totalReviews: 0,
    );
  }
}

class _FakeDashboardService extends DashboardService {
  _FakeDashboardService({
    List<Map<String, dynamic>> offers = const [],
    List<Map<String, dynamic>> orders = const [],
  }) : offers = List<Map<String, dynamic>>.from(offers),
       orders = List<Map<String, dynamic>>.from(orders);

  List<Map<String, dynamic>> offers;
  List<Map<String, dynamic>> orders;

  @override
  Future<DashboardData> getDashboardData() async {
    return DashboardData(
      offers: List<Map<String, dynamic>>.from(offers),
      orders: List<Map<String, dynamic>>.from(orders),
    );
  }
}

class _FakeOfferService extends MitraOfferService {
  _FakeOfferService(this._offers, {this.onAccept});

  final List<MitraOffer> _offers;
  final MitraOrder Function(int attemptId)? onAccept;

  @override
  Future<List<MitraOffer>> getOffers() async => List<MitraOffer>.from(_offers);

  @override
  Future<MitraOrder> acceptOffer(int attemptId) async {
    _offers.removeWhere((item) => item.attemptId == attemptId);
    if (onAccept != null) {
      return onAccept!(attemptId);
    }
    return MitraOrder.fromJson({
      'order_code': 'JR-ACC01',
      'order_status': 'confirmed',
      'scheduled_at': '2026-12-02T10:00:00+07:00',
      'service': {'service_name': 'Bersih Rumah Menyeluruh'},
      'property_size': {'size_name': 'Rumah Sedang'},
      'pricing': {'total_price': 150000},
      'payment': {'payment_status': 'paid'},
      'customer': {'name': 'Budi', 'phone': '081200000011'},
      'service_address': 'Jl. Mawar No. 1, Bekasi',
    });
  }
}

class _FakeProfileService extends MitraProfileService {
  _FakeProfileService(this._profile);

  final MitraProfile _profile;

  @override
  Future<MitraProfile> getProfile() async => _profile;
}

class _FakeServicesService extends MitraServicesService {
  @override
  Future<List<MitraServiceItem>> getServices() async => const [
    MitraServiceItem(
      id: 1,
      categoryId: 1,
      categoryName: 'Bersih-Bersih Rumah',
      serviceName: 'Bersih Rumah Menyeluruh',
      durationMinutes: 120,
      selected: true,
    ),
  ];
}

class _FakeOrderService extends MitraOrderService {
  _FakeOrderService(this._history, {this.detailOrder});

  final List<MitraOrder> _history;
  MitraOrder? detailOrder;

  @override
  Future<List<MitraOrder>> getOrders({bool history = false}) async {
    return history ? _history : const [];
  }

  @override
  Future<MitraOrder> getOrderDetail(String orderCode) async {
    if (detailOrder != null) return detailOrder!;
    return MitraOrder.fromJson({
      'order_code': orderCode,
      'order_status': 'confirmed',
      'scheduled_at': '2026-12-02T10:00:00+07:00',
      'service': {'service_name': 'Bersih Rumah Menyeluruh'},
      'property_size': {'size_name': 'Rumah Sedang'},
      'pricing': {'total_price': 150000},
      'payment': {'payment_status': 'paid'},
      'customer': {'name': 'Budi', 'phone': '081200000011'},
      'service_address': 'Jl. Mawar No. 1, Bekasi',
    });
  }
}

AuthUser _sampleUser() => const AuthUser(
  userId: 10,
  fullName: 'Fatur Mitra',
  phone: '089876543210',
  role: 'mitra',
  accountStatus: 'active',
  mitraId: 4,
  verificationStatus: 'approved',
  photoUrl: null,
  averageRating: null,
  totalReviews: 0,
);

MitraProfile _sampleProfile() => const MitraProfile(
  userId: 10,
  mitraId: 4,
  fullName: 'Fatur Mitra',
  phone: '089876543210',
  serviceArea: 'Bekasi',
  verificationStatus: 'approved',
  isAvailable: true,
  photoUrl: null,
  averageRating: null,
  totalReviews: 0,
);

void main() {
  setUpAll(() async {
    await AppFormatters.initialize();
  });

  test(
    'AuthUser & MitraProfile mem-parsing rating null vs terisi secara akurat',
    () {
      final userTanpaRating = AuthUser.fromJson({
        'user_id': 4,
        'full_name': 'Andi Pratama',
        'phone': '081200000021',
        'role': 'mitra',
        'account_status': 'active',
        'mitra_id': 1,
        'verification_status': 'approved',
        'photo_url': null,
        'average_rating': null,
        'total_reviews': 0,
      });
      expect(userTanpaRating.averageRating, isNull);
      expect(userTanpaRating.totalReviews, 0);

      final profilBerRating = MitraProfile.fromJson({
        'data': {
          'user_id': 4,
          'mitra_id': 1,
          'full_name': 'Andi Pratama',
          'phone': '081200000021',
          'service_area': 'Bekasi',
          'verification_status': 'approved',
          'is_available': true,
          'photo_url': 'http://127.0.0.1:8000/api/mitra/1/photo?v=abc',
          'average_rating': 4.8,
          'total_reviews': 5,
        },
      });
      expect(profilBerRating.photoUrl, contains('/api/mitra/1/photo'));
      expect(profilBerRating.averageRating, 4.8);
      expect(profilBerRating.totalReviews, 5);
    },
  );

  testWidgets('RegisterPage mewajibkan foto profil wajah sebelum mendaftar', (
    tester,
  ) async {
    final fakeAuth = _FakeAuthService();
    AuthUser? registeredUser;

    await tester.pumpWidget(
      MaterialApp(
        home: RegisterPage(
          authService: fakeAuth,
          onRegisterSuccess: (u) => registeredUser = u,
          onBackToLogin: () {},
          onPickPhoto: () async => (
            bytes: Uint8List.fromList([137, 80, 78, 71]),
            fileName: 'wajah-fatur.png',
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Isi seluruh field teks tanpa memilih foto
    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), 'Fatur Mitra');
    await tester.enterText(fields.at(1), '081299998888');
    await tester.enterText(fields.at(2), 'rahasia123');
    await tester.enterText(fields.at(3), 'rahasia123');
    await tester.enterText(fields.at(4), 'Bekasi');

    await tester.ensureVisible(find.text('Lanjut Pilih Layanan Jasa'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Lanjut Pilih Layanan Jasa'));
    await tester.pumpAndSettle();

    expect(fakeAuth.registerCalled, isFalse);
    expect(find.text('Foto profil wajah wajib diunggah.'), findsWidgets);

    // Pilih foto wajah -> submit berhasil
    await tester.ensureVisible(find.text('Pilih Foto Wajah'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Pilih Foto Wajah'));
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('Lanjut Pilih Layanan Jasa'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Lanjut Pilih Layanan Jasa'));
    await tester.pumpAndSettle();

    expect(fakeAuth.registerCalled, isTrue);
    expect(fakeAuth.lastPhotoFileName, 'wajah-fatur.png');
    expect(registeredUser?.fullName, 'Fatur Mitra');
  });

  testWidgets(
    'AppBar menampilkan ikon lonceng + badge angka merah tanpa pill Tawaran, Dashboard menampilkan kartu ajakan saat ada tawaran, dan Logout di bawah Profil',
    (tester) async {
      var loggedOut = false;
      final now = DateTime.utc(2026, 11, 29, 5, 0); // 12:00 WIB

      final completedToday = MitraOrder.fromJson({
        'order_code': 'JR-TODAY01',
        'order_status': 'completed',
        'scheduled_at': '2026-11-29T10:00:00+07:00',
        'service': {'service_name': 'Bersih Rumah Menyeluruh'},
        'property_size': {'size_name': 'Rumah Sedang'},
        'pricing': {'total_price': 150000},
        'customer': {'name': 'Budi', 'phone': '081200000011'},
      });

      await tester.pumpWidget(
        MaterialApp(
          home: MainNavigationPage(
            user: _sampleUser(),
            onLogout: () async => loggedOut = true,
            nowProvider: () => now,
            dashboardService: _FakeDashboardService(
              offers: const [
                {'attempt_id': 1},
              ],
            ),
            offerService: _FakeOfferService(const []),
            profileService: _FakeProfileService(_sampleProfile()),
            servicesService: _FakeServicesService(),
            orderService: _FakeOrderService([completedToday]),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // AppBar: ikon lonceng + badge merah angka '1', TANPA pill panjang 'Tawaran', Refresh, atau Logout
      final appBar = find.byType(AppBar);
      expect(
        find.descendant(of: appBar, matching: find.text('Tawaran')),
        findsNothing,
      );
      expect(
        find.descendant(
          of: appBar,
          matching: find.byIcon(Icons.refresh_rounded),
        ),
        findsNothing,
      );
      expect(
        find.descendant(
          of: appBar,
          matching: find.byIcon(Icons.logout_rounded),
        ),
        findsNothing,
      );
      final notifButton = find.byKey(const ValueKey('mitra_offers_notif_button'));
      final notifBadge = find.byKey(const ValueKey('mitra_offers_notif_badge'));
      expect(notifButton, findsOneWidget);
      expect(notifBadge, findsOneWidget);
      expect(
        find.descendant(of: notifBadge, matching: find.text('1')),
        findsOneWidget,
      );
      final badgeDecoration =
          tester.widget<Container>(notifBadge).decoration as BoxDecoration;
      expect(badgeDecoration.color, AppColors.coralDanger);

      // Pastikan tombol notifikasi muat rapi di dalam tinggi AppBar
      final appBarRect = tester.getRect(appBar);
      final buttonRect = tester.getRect(notifButton);
      expect(buttonRect.top, greaterThanOrEqualTo(appBarRect.top));
      expect(buttonRect.bottom, lessThanOrEqualTo(appBarRect.bottom));

      // Beranda: 2 KPI utama + rating ★ - + kartu ajakan Lihat Tawaran Masuk (bukan 'Belum ada tugas aktif')
      expect(find.text('Orderan Selesai'), findsOneWidget);
      expect(find.text('Pendapatan Hari Ini'), findsOneWidget);
      expect(find.text('Tawaran Baru'), findsNothing);
      expect(find.text('★ -'), findsOneWidget);
      expect(find.text('Rp 150.000'), findsOneWidget);
      expect(
        find.text('Ada 1 tawaran pesanan menunggu respon Anda'),
        findsOneWidget,
      );
      expect(
        find.text(
          'Terima tawaran terlebih dahulu agar pesanan langsung masuk ke Tugas Aktif.',
        ),
        findsOneWidget,
      );
      expect(find.text('Lihat Tawaran Masuk'), findsOneWidget);
      expect(find.textContaining('Belum ada tugas aktif'), findsNothing);

      // Pindah ke tab Profil -> tombol Keluar dari Akun di paling bawah
      await tester.tap(find.text('Profil'));
      await tester.pumpAndSettle();

      expect(find.byType(ProfilePage), findsOneWidget);
      final logoutButton = find.text('Keluar dari Akun');
      await tester.scrollUntilVisible(
        logoutButton,
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(logoutButton);
      await tester.pumpAndSettle();

      expect(find.text('Keluar dari akun Mitra?'), findsOneWidget);
      await tester.tap(find.text('Keluar'));
      await tester.pumpAndSettle();
      expect(loggedOut, isTrue);
    },
  );

  testWidgets(
    'Saat 0 tawaran masuk, AppBar menampilkan lonceng bersih tanpa badge merah dan Beranda menampilkan empty state biasa',
    (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: MainNavigationPage(
            user: _sampleUser(),
            onLogout: () async {},
            dashboardService: _FakeDashboardService(offers: const []),
            offerService: _FakeOfferService(const []),
            profileService: _FakeProfileService(_sampleProfile()),
            servicesService: _FakeServicesService(),
            orderService: _FakeOrderService(const []),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final appBar = find.byType(AppBar);
      expect(
        find.descendant(of: appBar, matching: find.text('Tawaran')),
        findsNothing,
      );
      expect(
        find.byKey(const ValueKey('mitra_offers_notif_button')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey('mitra_offers_notif_badge')),
        findsNothing,
      );
      expect(
        find.descendant(
          of: appBar,
          matching: find.byIcon(Icons.notifications_none_rounded),
        ),
        findsOneWidget,
      );

      expect(find.text('Lihat Tawaran Masuk'), findsNothing);
      expect(find.textContaining('Belum ada tugas aktif'), findsOneWidget);
      expect(find.text('Muat Ulang'), findsOneWidget);
    },
  );

  testWidgets(
    'AppBar memformat badge merah 9+ ketika tawaran lebih dari 9',
    (tester) async {
      final twelveOffers = List.generate(12, (i) => {'attempt_id': i + 1});

      await tester.pumpWidget(
        MaterialApp(
          home: MainNavigationPage(
            user: _sampleUser(),
            onLogout: () async {},
            dashboardService: _FakeDashboardService(offers: twelveOffers),
            offerService: _FakeOfferService(const []),
            profileService: _FakeProfileService(_sampleProfile()),
            servicesService: _FakeServicesService(),
            orderService: _FakeOrderService(const []),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final notifBadge = find.byKey(const ValueKey('mitra_offers_notif_badge'));
      expect(notifBadge, findsOneWidget);
      expect(
        find.descendant(of: notifBadge, matching: find.text('9+')),
        findsOneWidget,
      );
      expect(
        find.text('Ada 12 tawaran pesanan menunggu respon Anda'),
        findsOneWidget,
      );
    },
  );

  testWidgets(
    'Mengetuk Lihat Tawaran Masuk lalu Terima Order langsung menyegarkan Tugas Aktif Saat Ini dan menghapus badge merah',
    (tester) async {
      final rawOffer = {
        'attempt_id': 77,
        'attempt_number': 1,
        'order_code': 'JR-SYNC77',
        'service_name': 'Bersih Rumah Menyeluruh',
        'property_size_name': 'Rumah Sedang',
        'total_price': 150000,
        'duration_minutes': 120,
        'scheduled_at': '2026-12-02T10:00:00+07:00',
      };
      final rawAcceptedOrder = {
        'order_code': 'JR-SYNC77',
        'order_status': 'confirmed',
        'scheduled_at': '2026-12-02T10:00:00+07:00',
        'duration_minutes': 120,
        'service': {'service_name': 'Bersih Rumah Menyeluruh'},
        'property_size': {'size_name': 'Rumah Sedang'},
        'pricing': {'total_price': 150000},
        'payment': {'payment_status': 'paid'},
        'customer': {'name': 'Budi', 'phone': '081200000011'},
        'service_address': 'Jl. Mawar No. 1, Bekasi',
      };

      final dashboardService = _FakeDashboardService(offers: [rawOffer]);
      final orderService = _FakeOrderService(
        const [],
        detailOrder: MitraOrder.fromJson(rawAcceptedOrder),
      );
      final offerService = _FakeOfferService(
        [MitraOffer.fromJson(rawOffer)],
        onAccept: (_) {
          dashboardService.offers = [];
          dashboardService.orders = [rawAcceptedOrder];
          return MitraOrder.fromJson(rawAcceptedOrder);
        },
      );

      await tester.pumpWidget(
        MaterialApp(
          home: MainNavigationPage(
            user: _sampleUser(),
            onLogout: () async {},
            dashboardService: dashboardService,
            offerService: offerService,
            profileService: _FakeProfileService(_sampleProfile()),
            servicesService: _FakeServicesService(),
            orderService: orderService,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.byKey(const ValueKey('mitra_offers_notif_badge')),
        findsOneWidget,
      );
      await tester.drag(find.byType(ListView).first, const Offset(0, -250));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Lihat Tawaran Masuk'));
      await tester.pumpAndSettle();

      expect(find.text('Tawaran Pesanan Masuk'), findsOneWidget);
      await tester.ensureVisible(find.text('Terima Order'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Terima Order'));
      await tester.pumpAndSettle();

      // Konfirmasi dialog Terima Penawaran
      expect(find.text('Terima Penawaran?'), findsOneWidget);
      await tester.tap(find.text('Terima Order').last);
      await tester.pumpAndSettle();

      // Kembali dari halaman detail pesanan ke Beranda
      await tester.pageBack();
      await tester.pumpAndSettle();

      // Tugas Aktif Saat Ini langsung menampilkan pesanan diterima & badge hilang
      expect(find.text('TUGAS AKTIF · #JR-SYNC77'), findsOneWidget);
      expect(find.text('Lihat Tawaran Masuk'), findsNothing);
      expect(
        find.byKey(const ValueKey('mitra_offers_notif_badge')),
        findsNothing,
      );
    },
  );
}
