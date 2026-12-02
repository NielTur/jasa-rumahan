class ServiceCategory {
  final int id;
  final String categoryName;
  final String? description;
  final String? imageUrl;

  const ServiceCategory({
    required this.id,
    required this.categoryName,
    this.description,
    this.imageUrl,
  });

  factory ServiceCategory.fromJson(Map<String, dynamic> json) {
    final rawImageUrl = json['image_url']?.toString().trim();
    return ServiceCategory(
      id: (json['id'] as num).toInt(),
      categoryName: json['category_name'] as String,
      description: json['description'] as String?,
      imageUrl: (rawImageUrl != null && rawImageUrl.isNotEmpty)
          ? rawImageUrl
          : null,
    );
  }
}
