class CustomerAddress {
  final int? id;
  final String label;
  final String recipientName;
  final String recipientPhone;
  final String province;
  final String city;
  final String fullAddress;
  final bool isPrimary;

  const CustomerAddress({
    this.id,
    required this.label,
    required this.recipientName,
    required this.recipientPhone,
    required this.province,
    required this.city,
    required this.fullAddress,
    this.isPrimary = false,
  });

  factory CustomerAddress.fromJson(Map<String, dynamic> json) {
    return CustomerAddress(
      id: json['id'] is num
          ? (json['id'] as num).toInt()
          : int.tryParse('${json['id']}'),
      label: json['label']?.toString() ?? 'Rumah',
      recipientName: json['recipient_name']?.toString() ?? '',
      recipientPhone: json['recipient_phone']?.toString() ?? '',
      province: json['province']?.toString() ?? '',
      city: json['city']?.toString() ?? '',
      fullAddress: json['full_address']?.toString() ?? '',
      isPrimary: json['is_primary'] == true,
    );
  }

  String get regionLine {
    final parts = [
      if (city.trim().isNotEmpty) city.trim().toUpperCase(),
      if (province.trim().isNotEmpty) province.trim().toUpperCase(),
    ];
    return parts.join(', ');
  }

  String get combinedServiceAddress {
    final parts = [
      if (fullAddress.trim().isNotEmpty) fullAddress.trim(),
      if (city.trim().isNotEmpty) city.trim(),
      if (province.trim().isNotEmpty) province.trim(),
    ];
    return parts.join(', ');
  }
}
