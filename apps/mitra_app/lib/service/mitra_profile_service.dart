import 'package:core/core.dart';

class MitraProfile {
  final int userId;
  final int mitraId;
  final String fullName;
  final String phone;
  final String? bio;
  final String? serviceArea;
  final String? verificationStatus;
  final bool isAvailable;
  final String? photoUrl;
  final double? averageRating;
  final int totalReviews;

  const MitraProfile({
    required this.userId,
    required this.mitraId,
    required this.fullName,
    required this.phone,
    this.bio,
    this.serviceArea,
    this.verificationStatus,
    required this.isAvailable,
    this.photoUrl,
    this.averageRating,
    this.totalReviews = 0,
  });

  factory MitraProfile.fromJson(Map<String, dynamic> json) {
    final map = json['data'] is Map
        ? Map<String, dynamic>.from(json['data'] as Map)
        : json;
    final rawPhoto = map['photo_url']?.toString().trim();
    final rawRating = map['average_rating'];
    final rawReviews = map['total_reviews'];

    return MitraProfile(
      userId: map['user_id'] is num
          ? (map['user_id'] as num).toInt()
          : int.tryParse('${map['user_id']}') ?? 0,
      mitraId: map['mitra_id'] is num
          ? (map['mitra_id'] as num).toInt()
          : int.tryParse('${map['mitra_id']}') ?? 0,
      fullName: map['full_name']?.toString() ?? '-',
      phone: map['phone']?.toString() ?? '-',
      bio: map['bio']?.toString(),
      serviceArea: map['service_area']?.toString(),
      verificationStatus: map['verification_status']?.toString(),
      isAvailable: map['is_available'] == true,
      photoUrl: (rawPhoto != null && rawPhoto.isNotEmpty) ? rawPhoto : null,
      averageRating: rawRating is num
          ? rawRating.toDouble()
          : double.tryParse('${rawRating ?? ''}'),
      totalReviews: rawReviews is num
          ? rawReviews.toInt()
          : int.tryParse('${rawReviews ?? ''}') ?? 0,
    );
  }
}

class MitraAvailability {
  final int? id;
  final int dayOfWeek;
  final String startTime;
  final String endTime;
  final bool isActive;

  const MitraAvailability({
    this.id,
    required this.dayOfWeek,
    required this.startTime,
    required this.endTime,
    required this.isActive,
  });

  factory MitraAvailability.fromJson(Map<String, dynamic> json) {
    return MitraAvailability(
      id: json['id'] is num ? (json['id'] as num).toInt() : null,
      dayOfWeek: json['day_of_week'] is num
          ? (json['day_of_week'] as num).toInt()
          : int.tryParse('${json['day_of_week']}') ?? 0,
      startTime: json['start_time']?.toString() ?? '08:00',
      endTime: json['end_time']?.toString() ?? '20:00',
      isActive: json['is_active'] != false,
    );
  }

  Map<String, dynamic> toJson() => {
    'day_of_week': dayOfWeek,
    'start_time': startTime,
    'end_time': endTime,
    'is_active': isActive,
  };
}

class MitraProfileService {
  MitraProfileService({ApiClient? apiClient})
    : _apiClient = apiClient ?? ApiClient.instance;

  final ApiClient _apiClient;

  Future<MitraProfile> getProfile() async {
    final response = await _apiClient.get('/mitra/profile');

    if (response.data is! Map) {
      throw const ApiException(message: 'Format profil Mitra tidak sesuai.');
    }

    return MitraProfile.fromJson(
      Map<String, dynamic>.from(response.data as Map),
    );
  }

  Future<MitraProfile> updateProfile({
    String? bio,
    String? serviceArea,
    required bool isAvailable,
  }) async {
    final payload = <String, dynamic>{
      'is_available': isAvailable,
    };
    if (bio != null) {
      payload['bio'] = bio;
    }
    if (serviceArea != null) {
      payload['service_area'] = serviceArea.trim();
    }

    final response = await _apiClient.put('/mitra/profile', data: payload);

    if (response.data is! Map) {
      throw const ApiException(
        message: 'Format respons profil Mitra tidak sesuai.',
      );
    }

    return MitraProfile.fromJson(
      Map<String, dynamic>.from(response.data as Map),
    );
  }

  /// Unggah atau perbarui foto profil Mitra (multipart field `profile_photo`).
  Future<MitraProfile> uploadProfilePhoto({
    required List<int> fileBytes,
    required String fileName,
  }) async {
    final response = await _apiClient.postMultipart(
      '/mitra/profile/photo',
      fileBytes: fileBytes,
      fileName: fileName,
      fileField: 'profile_photo',
    );

    if (response.data is! Map) {
      throw const ApiException(
        message: 'Format respons foto profil Mitra tidak sesuai.',
      );
    }

    return MitraProfile.fromJson(
      Map<String, dynamic>.from(response.data as Map),
    );
  }

  Future<List<MitraAvailability>> getAvailabilities() async {
    final response = await _apiClient.get('/mitra/availabilities');
    return _parseAvailabilities(response.data);
  }

  Future<List<MitraAvailability>> updateAvailabilities(
    List<MitraAvailability> items,
  ) async {
    final response = await _apiClient.put(
      '/mitra/availabilities',
      data: {'availabilities': items.map((item) => item.toJson()).toList()},
    );

    return _parseAvailabilities(response.data);
  }

  List<MitraAvailability> _parseAvailabilities(dynamic body) {
    if (body is! Map || body['data'] is! List) {
      throw const ApiException(
        message: 'Format jadwal operasional tidak sesuai.',
      );
    }

    return (body['data'] as List)
        .whereType<Map>()
        .map(
          (item) => MitraAvailability.fromJson(Map<String, dynamic>.from(item)),
        )
        .toList();
  }
}
