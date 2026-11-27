import 'package:core/core.dart';

class MitraServiceItem {
  final int id;
  final int categoryId;
  final String categoryName;
  final String serviceName;
  final String? description;
  final int durationMinutes;
  final bool selected;

  const MitraServiceItem({
    required this.id,
    required this.categoryId,
    required this.categoryName,
    required this.serviceName,
    this.description,
    required this.durationMinutes,
    required this.selected,
  });

  static String _fallbackCategoryName(int categoryId) {
    return switch (categoryId) {
      1 => 'Bersih-Bersih Rumah',
      2 => 'Pemotongan Rumput',
      3 => 'Pemangkasan Pohon',
      _ => 'Layanan Jasa',
    };
  }

  factory MitraServiceItem.fromJson(Map<String, dynamic> json) {
    final catId = json['category_id'] is num
        ? (json['category_id'] as num).toInt()
        : int.tryParse('${json['category_id']}') ?? 0;

    final rawCatName = json['category_name']?.toString().trim();
    final resolvedCatName = (rawCatName != null && rawCatName.isNotEmpty)
        ? rawCatName
        : _fallbackCategoryName(catId);

    return MitraServiceItem(
      id: json['id'] is num
          ? (json['id'] as num).toInt()
          : int.tryParse('${json['id']}') ?? 0,
      categoryId: catId,
      categoryName: resolvedCatName,
      serviceName: json['service_name']?.toString() ?? '-',
      description: json['description']?.toString(),
      durationMinutes: json['duration_minutes'] is num
          ? (json['duration_minutes'] as num).toInt()
          : int.tryParse('${json['duration_minutes']}') ?? 120,
      selected: json['selected'] == true,
    );
  }
}

class MitraServicesService {
  MitraServicesService({ApiClient? apiClient})
    : _apiClient = apiClient ?? ApiClient.instance;

  final ApiClient _apiClient;

  Future<List<MitraServiceItem>> getServices() async {
    final response = await _apiClient.get('/mitra/services');
    return _parseServices(response.data);
  }

  Future<List<MitraServiceItem>> updateServices(List<int> serviceIds) async {
    final response = await _apiClient.put(
      '/mitra/services',
      data: {'service_ids': serviceIds},
    );

    return _parseServices(response.data);
  }

  List<MitraServiceItem> _parseServices(dynamic body) {
    if (body is! Map || body['data'] is! List) {
      throw const ApiException(
        message: 'Format katalog jasa dari server tidak sesuai.',
      );
    }

    return (body['data'] as List)
        .whereType<Map>()
        .map(
          (item) => MitraServiceItem.fromJson(Map<String, dynamic>.from(item)),
        )
        .toList();
  }
}
