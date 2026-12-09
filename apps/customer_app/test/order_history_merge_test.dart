import 'dart:convert';

import 'package:core/core.dart';
import 'package:customer_app/service/customer_chat_service.dart';
import 'package:customer_app/service/customer_order_action_service.dart';
import 'package:customer_app/service/order_history_service.dart';
import 'package:customer_app/service/payment_service.dart';
import 'package:customer_app/theme/app_theme.dart';
import 'package:customer_app/ui/order_detail_page.dart';
import 'package:customer_app/ui/orders_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';

Map<String, dynamic> _sampleOrder({
  required String code,
  String status = 'searching_mitra',
  String? createdAt,
  int? id,
  String? scheduledAt,
  String serviceName = 'Bersih Rumah Menyeluruh',
  String sizeName = 'Rumah Kecil',
  int totalPrice = 75000,
  String customerPhone = '081234567890',
  String sourceTag = 'server',
  Map<String, dynamic>? mitra,
  bool canRate = false,
}) {
  return {
    'id': ?id,
    'order_code': code,
    'order_status': status,
    'created_at': ?createdAt,
    'scheduled_at': ?scheduledAt,
    'duration_minutes': 120,
    'customer': {'name': 'Budi', 'phone': customerPhone},
    'service_address': 'Jl. Melati No. 12, Jakarta',
    'service': {'service_name': serviceName},
    'property_size': {'size_name': sizeName},
    'pricing': {'service_price': totalPrice, 'total_price': totalPrice},
    'payment': {'payment_status': 'paid'},
    'mitra': ?mitra,
    'rating': null,
    'can_rate': canRate,
    'source_tag': sourceTag,
  };
}

class _CapturingActionService extends CustomerOrderActionService {
  String? lastPhone;
  int? lastRating;

  @override
  Future<Map<String, dynamic>> submitRating(
    String orderCode, {
    required int rating,
    String? review,
    String? phone,
  }) async {
    lastRating = rating;
    lastPhone = phone;
    return _sampleOrder(
      code: orderCode,
      status: 'completed',
      customerPhone: phone ?? '089988887777',
      mitra: {
        'full_name': 'Andi Pratama',
        'phone': '081200009999',
        'average_rating': 5.0,
        'total_reviews': 1,
      },
      canRate: false,
    )..['rating'] = {
      'rating': rating,
      'review': review?.trim().isNotEmpty == true ? review!.trim() : null,
      'created_at': '2026-12-09T12:00:00+07:00',
    };
  }
}

void main() {
  setUp(() {
    GoogleFonts.config.allowRuntimeFetching = false;
    SharedPreferences.setMockInitialValues({});
  });

  group('OrderHistoryService.getOrders() merge saat login', () {
    test(
      'menggabungkan /customer/orders + guest_orders lokal, dedup case-insensitive (prioritas server), skip 404/error, dan urut terbaru dulu',
      () async {
        await UserInfo.saveToken('token-customer-x');

        // Simulasikan penyimpanan lokal dengan kode duplikat beda huruf besar/kecil,
        // pesanan beda nomor HP yang valid, dan 2 pesanan stale/error.
        SharedPreferences.setMockInitialValues({
          'auth_token': 'token-customer-x',
          'guest_orders': jsonEncode([
            {'order_code': 'jr-claimed1', 'phone': '081234567890'},
            {'order_code': 'JR-GUESTNEW', 'phone': '089988887777'},
            {'order_code': 'JR-STALE404', 'phone': '089900001111'},
            {'order_code': 'JR-NETERR01', 'phone': '089900002222'},
            {'order_code': 'JR-GUESTOLD', 'phone': '089977776666'},
          ]),
        });

        final trackedCodes = <String>[];

        final service = OrderHistoryService(
          getRequest: (path, {queryParameters}) async {
            expect(path, '/customer/orders');
            expect(queryParameters, {'per_page': 50});
            return {
              'data': [
                _sampleOrder(
                  code: 'JR-CLAIMED1',
                  createdAt: '2026-12-08T10:00:00+07:00',
                  sourceTag: 'server-claimed',
                ),
                _sampleOrder(
                  code: 'JR-ACCT0002',
                  createdAt: '2026-12-09T08:00:00+07:00',
                  sourceTag: 'server-owned',
                ),
              ],
            };
          },
          postRequest: (path, {data}) async {
            expect(path, '/orders/track');
            final payload = Map<String, dynamic>.from(data as Map);
            final code = payload['order_code'] as String;
            trackedCodes.add(code);

            if (code == 'JR-GUESTNEW') {
              expect(payload['phone'], '089988887777');
              return {
                'data': _sampleOrder(
                  code: 'JR-GUESTNEW',
                  createdAt: '2026-12-09T11:30:00+07:00',
                  customerPhone: '089988887777',
                  sourceTag: 'guest-track',
                ),
              };
            }
            if (code == 'JR-GUESTOLD') {
              expect(payload['phone'], '089977776666');
              return {
                'data': _sampleOrder(
                  code: 'JR-GUESTOLD',
                  createdAt: '2026-12-07T09:00:00+07:00',
                  customerPhone: '089977776666',
                  sourceTag: 'guest-track',
                ),
              };
            }
            if (code == 'JR-STALE404') {
              throw const ApiException(
                message: 'Pesanan tidak ditemukan.',
                statusCode: 404,
              );
            }
            throw const ApiException(message: 'Koneksi ke server timeout.');
          },
        );

        final orders = await service.getOrders();

        // JR-CLAIMED1 sudah ada di /customer/orders -> TIDAK boleh memanggil /orders/track lagi.
        expect(trackedCodes, [
          'JR-GUESTNEW',
          'JR-STALE404',
          'JR-NETERR01',
          'JR-GUESTOLD',
        ]);

        // Urutan hasil harus terbaru ke terlama berdasarkan created_at.
        expect(
          orders.map((o) => o['order_code']).toList(),
          ['JR-GUESTNEW', 'JR-ACCT0002', 'JR-CLAIMED1', 'JR-GUESTOLD'],
        );

        // Entri yang terduplikasi wajib memakai data dari server (/customer/orders).
        final claimed = orders.firstWhere(
          (o) => o['order_code'] == 'JR-CLAIMED1',
        );
        expect(claimed['source_tag'], 'server-claimed');
      },
    );

    test(
      'pengurutan fallback memakai id desc lalu scheduled_at desc ketika created_at kosong',
      () async {
        await UserInfo.saveToken('token-customer-x');
        await UserInfo.saveGuestOrder(
          orderCode: 'JR-ID-HIGH',
          phone: '089911112222',
        );

        final byIdService = OrderHistoryService(
          getRequest: (path, {queryParameters}) async => {
            'data': [
              _sampleOrder(code: 'JR-ID-LOW', id: 10),
            ],
          },
          postRequest: (path, {data}) async => {
            'data': _sampleOrder(code: 'JR-ID-HIGH', id: 25),
          },
        );

        final byId = await byIdService.getOrders();
        expect(
          byId.map((o) => o['order_code']).toList(),
          ['JR-ID-HIGH', 'JR-ID-LOW'],
        );

        final byScheduleService = OrderHistoryService(
          getRequest: (path, {queryParameters}) async => {
            'data': [
              _sampleOrder(
                code: 'JR-SCH-OLD',
                scheduledAt: '2026-12-10T09:00:00+07:00',
              ),
            ],
          },
          postRequest: (path, {data}) async => {
            'data': _sampleOrder(
              code: 'JR-ID-HIGH',
              scheduledAt: '2026-12-12T15:00:00+07:00',
            ),
          },
        );

        final bySchedule = await byScheduleService.getOrders();
        expect(
          bySchedule.map((o) => o['order_code']).toList(),
          ['JR-ID-HIGH', 'JR-SCH-OLD'],
        );
      },
    );

    test(
      'mode tamu (tanpa token) tetap mengambil lewat /orders/track tanpa memanggil /customer/orders',
      () async {
        await UserInfo.saveGuestOrder(
          orderCode: 'JR-G-FIRST',
          phone: '081111111111',
        );
        await UserInfo.saveGuestOrder(
          orderCode: 'JR-G-SECOND',
          phone: '082222222222',
        );

        var getCalled = false;
        final service = OrderHistoryService(
          getRequest: (path, {queryParameters}) async {
            getCalled = true;
            return {'data': []};
          },
          postRequest: (path, {data}) async {
            final payload = Map<String, dynamic>.from(data as Map);
            return {
              'data': _sampleOrder(
                code: payload['order_code'] as String,
                customerPhone: payload['phone'] as String,
              ),
            };
          },
        );

        final orders = await service.getOrders();

        expect(getCalled, isFalse);
        // saveGuestOrder menempatkan entri terbaru di indeks 0.
        expect(
          orders.map((o) => o['order_code']).toList(),
          ['JR-G-SECOND', 'JR-G-FIRST'],
        );
      },
    );
  });

  group('OrderHistoryService detail & status-history fallback saat login', () {
    test(
      'getOrderDetail() fallback ke POST /orders/track dengan nomor HP lokal saat GET /orders/{code} 404',
      () async {
        await UserInfo.saveToken('token-customer-x');
        await UserInfo.saveGuestOrder(
          orderCode: 'JR-GUESTY',
          phone: '089988887777',
        );

        final calls = <String>[];
        Map<String, dynamic>? trackPayload;

        final service = OrderHistoryService(
          getRequest: (path, {queryParameters}) async {
            calls.add('GET $path');
            throw const ApiException(
              message: 'Pesanan tidak ditemukan.',
              statusCode: 404,
            );
          },
          postRequest: (path, {data}) async {
            calls.add('POST $path');
            trackPayload = Map<String, dynamic>.from(data as Map);
            return {
              'data': _sampleOrder(
                code: 'JR-GUESTY',
                customerPhone: '089988887777',
              ),
            };
          },
        );

        final detail = await service.getOrderDetail('jr-guesty');

        expect(calls, ['GET /orders/JR-GUESTY', 'POST /orders/track']);
        expect(trackPayload, {
          'order_code': 'JR-GUESTY',
          'phone': '089988887777',
        });
        expect(detail['order_code'], 'JR-GUESTY');
      },
    );

    test(
      'getOrderDetail() meneruskan 404 bila tidak ada nomor HP lokal dan tidak fallback pada error 500',
      () async {
        await UserInfo.saveToken('token-customer-x');

        var postCalled = false;
        final notFoundService = OrderHistoryService(
          getRequest: (path, {queryParameters}) async {
            throw const ApiException(
              message: 'Pesanan tidak ditemukan.',
              statusCode: 404,
            );
          },
          postRequest: (path, {data}) async {
            postCalled = true;
            return {'data': {}};
          },
        );

        await expectLater(
          () => notFoundService.getOrderDetail('JR-UNKNOWN'),
          throwsA(
            isA<ApiException>().having((e) => e.statusCode, 'statusCode', 404),
          ),
        );
        expect(postCalled, isFalse);

        await UserInfo.saveGuestOrder(
          orderCode: 'JR-ERR500',
          phone: '089911112222',
        );

        final serverErrorService = OrderHistoryService(
          getRequest: (path, {queryParameters}) async {
            throw const ApiException(
              message: 'Server sedang mengalami gangguan.',
              statusCode: 500,
            );
          },
          postRequest: (path, {data}) async {
            postCalled = true;
            return {'data': {}};
          },
        );

        await expectLater(
          () => serverErrorService.getOrderDetail('JR-ERR500'),
          throwsA(
            isA<ApiException>().having((e) => e.statusCode, 'statusCode', 500),
          ),
        );
        expect(postCalled, isFalse);
      },
    );

    test(
      'getStatusHistory() fallback ke query phone saat 404 dan langsung memakai phone pada polling berikutnya',
      () async {
        await UserInfo.saveToken('token-customer-x');
        await UserInfo.saveGuestOrder(
          orderCode: 'JR-GUESTY',
          phone: '089988887777',
        );

        final capturedQueries = <Map<String, dynamic>?>[];

        final service = OrderHistoryService(
          getRequest: (path, {queryParameters}) async {
            expect(path, '/orders/JR-GUESTY/status-history');
            capturedQueries.add(queryParameters);

            if (queryParameters == null) {
              throw const ApiException(
                message: 'Pesanan tidak ditemukan.',
                statusCode: 404,
              );
            }

            return {
              'data': [
                {
                  'old_status': null,
                  'new_status': 'waiting_payment',
                  'note': 'Pesanan dibuat.',
                  'created_at': '2026-12-09T09:00:00+07:00',
                },
              ],
            };
          },
        );

        final first = await service.getStatusHistory('JR-GUESTY');
        expect(first, hasLength(1));
        expect(capturedQueries, [
          null,
          {'phone': '089988887777'},
        ]);

        // Polling kedua tidak lagi mengirim permintaan tanpa phone (mencegah throttle 429).
        final second = await service.getStatusHistory('JR-GUESTY');
        expect(second, hasLength(1));
        expect(capturedQueries, [
          null,
          {'phone': '089988887777'},
          {'phone': '089988887777'},
        ]);
      },
    );
  });

  group('Layanan aksi, chat, dan pembayaran membawa fallback phone saat login', () {
    test(
      'CustomerOrderActionService mengirim phone lokal pada cancel, confirmCompletion, dan submitRating untuk pesanan tamu',
      () async {
        await UserInfo.saveToken('token-customer-x');
        await UserInfo.saveGuestOrder(
          orderCode: 'JR-GUESTY',
          phone: '089988887777',
        );

        final recorded = <Map<String, dynamic>>[];
        final actionService = CustomerOrderActionService(
          postRequest: (path, {data}) async {
            final map = Map<String, dynamic>.from(data as Map);
            recorded.add({'path': path, 'data': map});
            return {'data': _sampleOrder(code: 'JR-GUESTY')};
          },
        );

        await actionService.cancelOrder(
          orderCode: 'JR-GUESTY',
          reason: 'Ubah jadwal',
        );
        await actionService.confirmCompletion(orderCode: 'JR-GUESTY');
        await actionService.submitRating(
          'JR-GUESTY',
          rating: 5,
          review: 'Mantap',
        );

        // Pesanan akun sendiri (tidak ada di guest_orders) tidak perlu phone.
        await actionService.confirmCompletion(orderCode: 'JR-OWNED1');
        await actionService.submitRating('JR-OWNED1', rating: 4);

        expect(recorded, [
          {
            'path': '/orders/JR-GUESTY/cancel',
            'data': {'phone': '089988887777', 'reason': 'Ubah jadwal'},
          },
          {
            'path': '/orders/JR-GUESTY/confirm-completion',
            'data': {'phone': '089988887777'},
          },
          {
            'path': '/orders/JR-GUESTY/rating',
            'data': {'rating': 5, 'phone': '089988887777', 'review': 'Mantap'},
          },
          {
            'path': '/orders/JR-OWNED1/confirm-completion',
            'data': <String, dynamic>{},
          },
          {
            'path': '/orders/JR-OWNED1/rating',
            'data': {'rating': 4},
          },
        ]);
      },
    );

    test(
      'CustomerChatService mengirim phone lokal untuk pesanan tamu saat login dan tetap bersih untuk pesanan akun',
      () async {
        await UserInfo.saveToken('token-customer-x');
        await UserInfo.saveGuestOrder(
          orderCode: 'JR-GUESTY',
          phone: '089988887777',
        );

        final getCalls = <Map<String, dynamic>>[];
        final postCalls = <Map<String, dynamic>>[];

        final chatService = CustomerChatService(
          getRequest: (path, {queryParameters}) async {
            getCalls.add({'path': path, 'query': queryParameters});
            return {
              'data': {
                'order_code': 'JR-GUESTY',
                'order_status': 'confirmed',
                'can_send': true,
                'messages': [],
              },
            };
          },
          postRequest: (path, {data}) async {
            postCalls.add({
              'path': path,
              'data': Map<String, dynamic>.from(data as Map),
            });
            return {
              'data': {
                'id': 1,
                'sender_role': 'customer',
                'sender_name': 'Budi',
                'body': 'Halo Pak',
                'created_at': '2026-12-09T10:00:00+07:00',
              },
            };
          },
        );

        await chatService.getMessages('JR-GUESTY');
        await chatService.sendMessage(orderCode: 'JR-GUESTY', body: 'Halo Pak');
        await chatService.getMessages('JR-OWNED1');
        await chatService.sendMessage(orderCode: 'JR-OWNED1', body: 'Siap');

        expect(getCalls, [
          {
            'path': '/orders/JR-GUESTY/messages',
            'query': {'phone': '089988887777'},
          },
          {'path': '/orders/JR-OWNED1/messages', 'query': null},
        ]);
        expect(postCalls, [
          {
            'path': '/orders/JR-GUESTY/messages',
            'data': {'body': 'Halo Pak', 'phone': '089988887777'},
          },
          {
            'path': '/orders/JR-OWNED1/messages',
            'data': {'body': 'Siap'},
          },
        ]);
      },
    );

    test(
      'PaymentService mengirim phone lokal pada createCheckout dan getStatus untuk pesanan tamu saat login',
      () async {
        await UserInfo.saveToken('token-customer-x');
        await UserInfo.saveGuestOrder(
          orderCode: 'JR-GUESTY',
          phone: '089988887777',
        );

        final postCalls = <Map<String, dynamic>>[];
        final getCalls = <Map<String, dynamic>>[];

        final paymentService = PaymentService(
          postRequest: (path, {data}) async {
            postCalls.add({
              'path': path,
              'data': Map<String, dynamic>.from(data as Map),
            });
            return {
              'data': {
                'snap_token': 'snap-123',
                'redirect_url': 'https://app.sandbox.midtrans.com/snap/v4/123',
                'gateway_order_id': 'JR-GUESTY-1',
              },
            };
          },
          getRequest: (path, {queryParameters}) async {
            getCalls.add({'path': path, 'query': queryParameters});
            return {
              'data': {
                'order_code': 'JR-GUESTY',
                'order_status': 'waiting_payment',
                'tracking_stage': 'waiting_payment',
                'payment': {'payment_status': 'pending'},
              },
            };
          },
        );

        await paymentService.createCheckout('JR-GUESTY');
        await paymentService.getStatus('JR-GUESTY');
        await paymentService.createCheckout('JR-OWNED1');
        await paymentService.getStatus('JR-OWNED1');

        expect(postCalls, [
          {
            'path': '/orders/JR-GUESTY/payments',
            'data': {'phone': '089988887777'},
          },
          {
            'path': '/orders/JR-OWNED1/payments',
            'data': <String, dynamic>{},
          },
        ]);
        expect(getCalls, [
          {
            'path': '/orders/JR-GUESTY/payment',
            'query': {'phone': '089988887777'},
          },
          {'path': '/orders/JR-OWNED1/payment', 'query': null},
        ]);
      },
    );
  });

  group('Integrasi UI pesanan gabungan saat login', () {
    testWidgets(
      'OrdersPage menampilkan pesanan akun + tamu gabungan dan membuka OrderDetailPage via fallback 404',
      (tester) async {
        await AppFormatters.initialize();
        await UserInfo.saveToken('token-customer-x');
        await UserInfo.saveGuestOrder(
          orderCode: 'JR-GUESTY',
          phone: '089988887777',
        );

        final historyService = OrderHistoryService(
          getRequest: (path, {queryParameters}) async {
            if (path == '/customer/orders') {
              return {
                'data': [
                  _sampleOrder(
                    code: 'JR-ACCT01',
                    status: 'completed',
                    createdAt: '2026-12-08T10:00:00+07:00',
                    scheduledAt: '2026-12-08T12:00:00+07:00',
                    serviceName: 'Potong Rumput',
                  ),
                ],
              };
            }
            if (path == '/orders/JR-GUESTY') {
              throw const ApiException(
                message: 'Pesanan tidak ditemukan.',
                statusCode: 404,
              );
            }
            throw const ApiException(message: 'Not found', statusCode: 404);
          },
          postRequest: (path, {data}) async {
            expect(path, '/orders/track');
            return {
              'data': _sampleOrder(
                code: 'JR-GUESTY',
                status: 'completed',
                createdAt: '2026-12-09T11:00:00+07:00',
                scheduledAt: '2026-12-09T13:00:00+07:00',
                serviceName: 'Bersih Rumah Menyeluruh',
                customerPhone: '089988887777',
              ),
            };
          },
        );

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.lightTheme,
            home: Scaffold(
              body: OrdersPage(orderHistoryService: historyService),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('#JR-GUESTY'), findsOneWidget);
        expect(find.text('#JR-ACCT01'), findsOneWidget);

        // Pesanan tamu yang lebih baru tampil di atas pesanan akun yang lebih lama.
        final guestPos = tester.getTopLeft(find.text('#JR-GUESTY'));
        final acctPos = tester.getTopLeft(find.text('#JR-ACCT01'));
        expect(guestPos.dy, lessThan(acctPos.dy));

        // Mengetuk pesanan tamu gabungan membuka OrderDetailPage tanpa error 404.
        await tester.tap(find.text('#JR-GUESTY'));
        await tester.pumpAndSettle();

        expect(find.byType(OrderDetailPage), findsOneWidget);
        expect(find.text('Bersih Rumah Menyeluruh'), findsOneWidget);
        expect(find.text('Pesanan tidak ditemukan.'), findsNothing);
      },
    );

    testWidgets(
      'OrderDetailPage meneruskan customer.phone dari OrderResource ke submitRating',
      (tester) async {
        final historyService = OrderHistoryService(
          getRequest: (path, {queryParameters}) async => {
            'data': _sampleOrder(
              code: 'JR-RATE01',
              status: 'completed',
              customerPhone: '089988887777',
              mitra: {
                'full_name': 'Andi Pratama',
                'phone': '081200009999',
                'average_rating': null,
                'total_reviews': 0,
              },
              canRate: true,
            ),
          },
        );
        await UserInfo.saveToken('token-customer-x');

        final actionService = _CapturingActionService();

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.lightTheme,
            home: OrderDetailPage(
              orderCode: 'JR-RATE01',
              orderService: historyService,
              actionService: actionService,
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.bySemanticsLabel('Bintang 5'));
        await tester.pumpAndSettle();
        await tester.ensureVisible(find.text('Kirim Rating'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Kirim Rating'));
        await tester.pumpAndSettle();

        expect(actionService.lastRating, 5);
        expect(actionService.lastPhone, '089988887777');
      },
    );
  });
}
