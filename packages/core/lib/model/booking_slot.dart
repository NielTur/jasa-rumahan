class BookingSlot {
  final DateTime start;
  final DateTime end;
  final bool available;

  const BookingSlot({
    required this.start,
    required this.end,
    required this.available,
  });

  factory BookingSlot.fromJson(Map<String, dynamic> json) {
    return BookingSlot(
      start: DateTime.parse(json['start'] as String),
      end: DateTime.parse(json['end'] as String),
      available: json['available'] as bool,
    );
  }

  String get label {
    final startTime = _formatWibTime(start);
    final endTime = _formatWibTime(end);

    return '$startTime - $endTime';
  }

  // Pastikan selalu diformat dalam WIB (UTC+7), bukan UTC mentah.
  String _formatWibTime(DateTime dateTime) {
    final wib = dateTime.toUtc().add(const Duration(hours: 7));
    final hour = wib.hour.toString().padLeft(2, '0');
    final minute = wib.minute.toString().padLeft(2, '0');

    return '$hour:$minute';
  }
}
