import 'package:core/core.dart';

class CustomerAddressService {
  final ApiClient _apiClient = ApiClient.instance;

  Future<List<CustomerAddress>> getAddresses() async {
    final response = await _apiClient.get('/customer/addresses');
    final body = response.data;

    if (body is! Map || body['data'] is! List) {
      throw const ApiException(message: 'Format daftar alamat tidak sesuai.');
    }

    return (body['data'] as List)
        .whereType<Map>()
        .map((item) => CustomerAddress.fromJson(Map<String, dynamic>.from(item)))
        .toList();
  }

  Future<CustomerAddress> createAddress({
    required String label,
    required String recipientName,
    required String recipientPhone,
    required String province,
    required String city,
    required String fullAddress,
    bool isPrimary = false,
  }) async {
    final response = await _apiClient.post(
      '/customer/addresses',
      data: {
        'label': label,
        'recipient_name': recipientName.trim(),
        'recipient_phone': recipientPhone.trim(),
        'province': province.trim(),
        'city': city.trim(),
        'full_address': fullAddress.trim(),
        'is_primary': isPrimary,
      },
    );

    return _parseSingle(response.data);
  }

  Future<CustomerAddress> updateAddress({
    required int id,
    required String label,
    required String recipientName,
    required String recipientPhone,
    required String province,
    required String city,
    required String fullAddress,
    bool isPrimary = false,
  }) async {
    final response = await _apiClient.put(
      '/customer/addresses/$id',
      data: {
        'label': label,
        'recipient_name': recipientName.trim(),
        'recipient_phone': recipientPhone.trim(),
        'province': province.trim(),
        'city': city.trim(),
        'full_address': fullAddress.trim(),
        'is_primary': isPrimary,
      },
    );

    return _parseSingle(response.data);
  }

  CustomerAddress _parseSingle(dynamic body) {
    if (body is! Map || body['data'] is! Map) {
      throw const ApiException(message: 'Format alamat dari server tidak sesuai.');
    }
    return CustomerAddress.fromJson(
      Map<String, dynamic>.from(body['data'] as Map),
    );
  }
}
