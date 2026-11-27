class ServiceItem {
  final int id;
  final int categoryId;
  final String serviceName;
  final String? description;
  final int durationMinutes;
  final int? startingPrice;

  const ServiceItem({
    required this.id,
    required this.categoryId,
    required this.serviceName,
    this.description,
    required this.durationMinutes,
    this.startingPrice,
  });

  factory ServiceItem.fromJson(Map<String, dynamic> json) {
    final rawPrice = json['starting_price'];
    return ServiceItem(
      id: json['id'] as int,
      categoryId: json['category_id'] as int,
      serviceName: json['service_name'] as String,
      description: json['description'] as String?,
      durationMinutes: json['duration_minutes'] as int,
      startingPrice: rawPrice is num
          ? rawPrice.toInt()
          : int.tryParse('${rawPrice ?? ''}'),
    );
  }
}
