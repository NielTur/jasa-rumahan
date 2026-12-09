import 'package:core/core.dart';
import 'package:flutter/material.dart';

import '../../theme/app_colors.dart';

/// Pemetaan visual ilustrasi layanan & banner promo (Revisi Dosen #1 & #4).
class ServiceVisuals {
  ServiceVisuals._();

  static const String promoCleaning = 'assets/images/promo_home_cleaning.jpg';
  static const String promoGarden = 'assets/images/promo_garden_care.jpg';
  static const String serviceCleaning =
      'assets/images/service_home_cleaning.jpg';
  static const String serviceLawn = 'assets/images/service_lawn_mowing.jpg';
  static const String serviceTree = 'assets/images/service_tree_trimming.jpg';

  static String assetForServiceName(String name) {
    final lower = name.toLowerCase();
    if (lower.contains('tree') ||
        lower.contains('pohon') ||
        lower.contains('pangkas') ||
        lower.contains('ranting') ||
        lower.contains('tebang') ||
        lower.contains('trim')) {
      return serviceTree;
    }
    if (lower.contains('lawn') ||
        lower.contains('rumput') ||
        lower.contains('taman') ||
        lower.contains('semak') ||
        lower.contains('kebun')) {
      return serviceLawn;
    }
    return serviceCleaning;
  }

  static IconData iconForServiceName(String name) {
    final lower = name.toLowerCase();
    if (lower.contains('tree') ||
        lower.contains('pohon') ||
        lower.contains('pangkas')) {
      return Icons.park_outlined;
    }
    if (lower.contains('lawn') ||
        lower.contains('rumput') ||
        lower.contains('taman')) {
      return Icons.grass_rounded;
    }
    return Icons.cleaning_services_outlined;
  }
}

class AppIllustration extends StatelessWidget {
  final String assetPath;
  final String? imageUrl;
  final IconData fallbackIcon;
  final double? width;
  final double? height;
  final BorderRadius borderRadius;
  final BoxFit fit;

  const AppIllustration({
    super.key,
    required this.assetPath,
    this.imageUrl,
    this.fallbackIcon = Icons.home_repair_service_outlined,
    this.width,
    this.height,
    this.borderRadius = const BorderRadius.all(Radius.circular(14)),
    this.fit = BoxFit.cover,
  });

  Widget _buildAssetFallback() {
    return Image.asset(
      assetPath,
      width: width,
      height: height,
      fit: fit,
      errorBuilder: (_, _, _) => Container(
        width: width,
        height: height,
        color: AppColors.mintTint,
        alignment: Alignment.center,
        child: Icon(fallbackIcon, color: AppColors.forestDeep, size: 30),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final networkUrl = imageUrl?.trim();
    final hasNetworkImage = networkUrl != null && networkUrl.isNotEmpty;

    return ClipRRect(
      borderRadius: borderRadius,
      child: hasNetworkImage
          ? Image.network(
              networkUrl,
              headers: ApiClient.imageHeadersFor(networkUrl),
              width: width,
              height: height,
              fit: fit,
              errorBuilder: (_, _, _) => _buildAssetFallback(),
              loadingBuilder: (context, child, loadingProgress) {
                if (loadingProgress == null) return child;
                return _buildAssetFallback();
              },
            )
          : _buildAssetFallback(),
    );
  }
}
