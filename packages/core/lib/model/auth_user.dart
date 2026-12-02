class AuthUser {
  final int userId;
  final String fullName;
  final String phone;
  final String? email;
  final String role;
  final String accountStatus;
  final int? mitraId;
  final String? verificationStatus;
  final String? photoUrl;
  final double? averageRating;
  final int totalReviews;

  const AuthUser({
    required this.userId,
    required this.fullName,
    required this.phone,
    required this.role,
    required this.accountStatus,
    this.email,
    this.mitraId,
    this.verificationStatus,
    this.photoUrl,
    this.averageRating,
    this.totalReviews = 0,
  });

  factory AuthUser.fromJson(Map<String, dynamic> json) {
    final rawPhoto = json['photo_url']?.toString().trim();
    final rawRating = json['average_rating'];
    final rawReviews = json['total_reviews'];

    return AuthUser(
      userId: json['user_id'] is num
          ? (json['user_id'] as num).toInt()
          : int.parse('${json['user_id']}'),
      fullName: json['full_name'] as String,
      phone: json['phone'] as String,
      email: json['email'] as String?,
      role: json['role'] as String,
      accountStatus: json['account_status'] as String,
      mitraId: json['mitra_id'] is num
          ? (json['mitra_id'] as num).toInt()
          : int.tryParse('${json['mitra_id'] ?? ''}'),
      verificationStatus: json['verification_status'] as String?,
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
