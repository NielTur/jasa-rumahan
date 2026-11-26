class OrderMessageItem {
  final int id;
  final String senderRole;
  final String senderName;
  final String body;
  final DateTime? createdAt;

  const OrderMessageItem({
    required this.id,
    required this.senderRole,
    required this.senderName,
    required this.body,
    required this.createdAt,
  });

  factory OrderMessageItem.fromJson(Map<String, dynamic> json) {
    return OrderMessageItem(
      id: json['id'] is num
          ? (json['id'] as num).toInt()
          : int.tryParse('${json['id']}') ?? 0,
      senderRole: json['sender_role']?.toString() ?? 'customer',
      senderName: json['sender_name']?.toString() ?? '-',
      body: json['body']?.toString() ?? '',
      createdAt: DateTime.tryParse(json['created_at']?.toString() ?? ''),
    );
  }
}

class OrderChatThread {
  final String orderCode;
  final String orderStatus;
  final bool canSend;
  final List<OrderMessageItem> messages;

  const OrderChatThread({
    required this.orderCode,
    required this.orderStatus,
    required this.canSend,
    required this.messages,
  });

  factory OrderChatThread.fromJson(Map<String, dynamic> json) {
    final raw = json['data'] is Map
        ? Map<String, dynamic>.from(json['data'] as Map)
        : json;
    final list = raw['messages'] is List ? raw['messages'] as List : const [];

    return OrderChatThread(
      orderCode: raw['order_code']?.toString() ?? '',
      orderStatus: raw['order_status']?.toString() ?? '',
      canSend: raw['can_send'] == true,
      messages: list
          .whereType<Map>()
          .map((item) => OrderMessageItem.fromJson(Map<String, dynamic>.from(item)))
          .toList(),
    );
  }
}
