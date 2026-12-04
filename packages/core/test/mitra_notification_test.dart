import 'package:core/core.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('MitraNotification', () {
    test('mem-parsing seluruh field JSON dan memetakan typeLabel Bahasa Indonesia', () {
      final h1 = MitraNotification.fromJson({
        'id': 11,
        'order_code': 'JR-H1001',
        'type': 'schedule_reminder_h1',
        'title': 'Pengingat Jadwal Besok · #JR-H1001',
        'body': 'Besok pukul 10:00 WIB Anda memiliki jadwal Bersih Rumah.',
        'triggered_by': 'system',
        'scheduled_at': '2026-12-05T10:00:00+07:00',
        'read_at': null,
        'is_read': false,
        'created_at': '2026-12-04T09:00:00+07:00',
      });

      expect(h1.id, 11);
      expect(h1.orderCode, 'JR-H1001');
      expect(h1.type, 'schedule_reminder_h1');
      expect(h1.typeLabel, 'Pengingat H-1');
      expect(h1.title, 'Pengingat Jadwal Besok · #JR-H1001');
      expect(h1.body, contains('10:00 WIB'));
      expect(h1.triggeredBy, 'system');
      expect(h1.scheduledAt, isNotNull);
      expect(h1.readAt, isNull);
      expect(h1.isRead, isFalse);
      expect(h1.createdAt, isNotNull);

      final today = MitraNotification.fromJson({
        'id': 12,
        'order_code': 'JR-TDY02',
        'type': 'schedule_reminder_today',
        'title': 'Pengingat Jadwal Hari Ini · #JR-TDY02',
        'body': 'Hari ini pukul 09:00 WIB.',
        'triggered_by': 'system',
        'is_read': true,
        'read_at': '2026-12-04T08:05:00+07:00',
      });
      expect(today.typeLabel, 'Pengingat Hari-H 08:00');
      expect(today.isRead, isTrue);
      expect(today.readAt, isNotNull);

      final manual = MitraNotification.fromJson({
        'id': 13,
        'order_code': 'JR-ADM03',
        'type': 'schedule_reminder_manual',
        'title': 'Pengingat Jadwal · #JR-ADM03',
        'body': 'Simulasi pengingat dari Admin.',
        'triggered_by': 'admin',
        'is_read': false,
      });
      expect(manual.typeLabel, 'Simulasi Admin');
      expect(manual.triggeredBy, 'admin');
    });

    test('tahan banting terhadap field null, tipe angka string, dan copyWith', () {
      final notif = MitraNotification.fromJson({
        'id': '25',
        'order_code': '   ',
        'type': 'unknown_type',
        'title': '',
        'body': null,
        'triggered_by': null,
        'read_at': '2026-12-04T10:00:00+07:00',
      });

      expect(notif.id, 25);
      expect(notif.orderCode, isNull);
      expect(notif.title, 'Pengingat Jadwal');
      expect(notif.body, '');
      expect(notif.triggeredBy, 'system');
      expect(notif.typeLabel, 'Pengingat Jadwal');
      expect(notif.isRead, isTrue);

      final updated = notif.copyWith(isRead: false);
      expect(updated.isRead, isFalse);
      expect(updated.id, 25);
    });
  });
}
