class MitraNotification {
  final int id;
  final String? orderCode;
  final String type;
  final String title;
  final String body;
  final String triggeredBy;
  final DateTime? scheduledAt;
  final DateTime? readAt;
  final bool isRead;
  final DateTime? createdAt;

  const MitraNotification({
    required this.id,
    required this.type,
    required this.title,
    required this.body,
    this.orderCode,
    this.triggeredBy = 'system',
    this.scheduledAt,
    this.readAt,
    this.isRead = false,
    this.createdAt,
  });

  /// Label tipe pengingat dalam Bahasa Indonesia untuk tampilan UI Mitra.
  String get typeLabel {
    return switch (type) {
      'schedule_reminder_h1' => 'Pengingat H-1',
      'schedule_reminder_today' => 'Pengingat Hari-H 08:00',
      'schedule_reminder_manual' => 'Simulasi Admin',
      _ => triggeredBy == 'admin' ? 'Simulasi Admin' : 'Pengingat Jadwal',
    };
  }

  MitraNotification copyWith({
    bool? isRead,
    DateTime? readAt,
  }) {
    return MitraNotification(
      id: id,
      orderCode: orderCode,
      type: type,
      title: title,
      body: body,
      triggeredBy: triggeredBy,
      scheduledAt: scheduledAt,
      readAt: readAt ?? this.readAt,
      isRead: isRead ?? this.isRead,
      createdAt: createdAt,
    );
  }

  factory MitraNotification.fromJson(Map<String, dynamic> json) {
    final rawOrderCode = json['order_code']?.toString().trim();
    final rawTriggeredBy = json['triggered_by']?.toString().trim();
    final rawScheduled = json['scheduled_at'] ?? json['scheduled_for'];
    final parsedReadAt = DateTime.tryParse(json['read_at']?.toString() ?? '');
    final rawIsRead = json['is_read'];
    final resolvedIsRead = rawIsRead is bool ? rawIsRead : parsedReadAt != null;

    return MitraNotification(
      id: _notificationInt(json['id']),
      orderCode: (rawOrderCode != null && rawOrderCode.isNotEmpty)
          ? rawOrderCode
          : null,
      type: json['type']?.toString().trim() ?? '',
      title: _nonEmptyOr(json['title'], 'Pengingat Jadwal'),
      body: json['body']?.toString().trim() ?? '',
      triggeredBy: (rawTriggeredBy != null && rawTriggeredBy.isNotEmpty)
          ? rawTriggeredBy
          : 'system',
      scheduledAt: DateTime.tryParse(rawScheduled?.toString() ?? ''),
      readAt: parsedReadAt,
      isRead: resolvedIsRead,
      createdAt: DateTime.tryParse(json['created_at']?.toString() ?? ''),
    );
  }
}

int _notificationInt(dynamic value) =>
    value is num ? value.toInt() : int.tryParse('$value') ?? 0;

String _nonEmptyOr(dynamic value, String fallback) {
  final text = value?.toString().trim() ?? '';
  return text.isEmpty ? fallback : text;
}
