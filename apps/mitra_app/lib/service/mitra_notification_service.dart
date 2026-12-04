import 'package:core/core.dart';

class MitraNotificationFeed {
  final int unreadCount;
  final List<MitraNotification> items;

  const MitraNotificationFeed({
    required this.unreadCount,
    required this.items,
  });
}

class MitraNotificationService {
  MitraNotificationService({ApiClient? apiClient})
    : _apiClient = apiClient ?? ApiClient.instance;

  final ApiClient _apiClient;

  /// Mengambil daftar pengingat jadwal terbaru beserta jumlah yang belum dibaca.
  Future<MitraNotificationFeed> getNotifications() async {
    final response = await _apiClient.get('/mitra/notifications');
    final data = _unwrapObject(response.data);
    final rawItems = data['items'] is List ? data['items'] as List : const [];

    final items = rawItems
        .whereType<Map>()
        .map(
          (item) => MitraNotification.fromJson(Map<String, dynamic>.from(item)),
        )
        .toList();

    final rawUnread = data['unread_count'];
    final unreadCount = rawUnread is num
        ? rawUnread.toInt()
        : int.tryParse('${rawUnread ?? ''}') ??
              items.where((item) => !item.isRead).length;

    return MitraNotificationFeed(unreadCount: unreadCount, items: items);
  }

  /// Menandai 1 notifikasi sebagai sudah dibaca dan mengembalikan `unread_count` terbaru.
  Future<int> markAsRead(int id) async {
    final response = await _apiClient.post('/mitra/notifications/$id/read');
    final data = _unwrapObject(response.data);
    final rawUnread = data['unread_count'];
    if (rawUnread is num) return rawUnread.toInt();
    return int.tryParse('${rawUnread ?? ''}') ?? 0;
  }

  /// Menandai seluruh notifikasi unread Mitra sebagai sudah dibaca.
  /// Mengembalikan jumlah baris yang diperbarui (`updated_count`).
  Future<int> markAllAsRead() async {
    final response = await _apiClient.post('/mitra/notifications/read-all');
    final data = _unwrapObject(response.data);
    final rawUpdated = data['updated_count'];
    if (rawUpdated is num) return rawUpdated.toInt();
    return int.tryParse('${rawUpdated ?? ''}') ?? 0;
  }

  Map<String, dynamic> _unwrapObject(dynamic body) {
    if (body is Map && body['data'] is Map) {
      return Map<String, dynamic>.from(body['data'] as Map);
    }
    if (body is Map) {
      return Map<String, dynamic>.from(body);
    }
    throw const ApiException(
      message: 'Format notifikasi pengingat dari server tidak sesuai.',
    );
  }
}
