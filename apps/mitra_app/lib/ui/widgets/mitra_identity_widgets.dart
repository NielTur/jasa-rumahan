import 'dart:typed_data';

import 'package:core/core.dart';
import 'package:flutter/material.dart';

import '../../theme/app_colors.dart';
import '../../theme/app_theme.dart';

/// Format label rating Mitra nyata dari backend (tanpa angka dummy).
/// Mengembalikan `★ -` jika belum ada ulasan (`averageRating == null` atau `totalReviews <= 0`).
String formatMitraRatingLabel({
  required double? averageRating,
  required int totalReviews,
  bool includeUlasanWord = false,
}) {
  if (averageRating == null || totalReviews <= 0) {
    return '★ -';
  }
  final formatted = averageRating.toStringAsFixed(1);
  return includeUlasanWord
      ? '★ $formatted ($totalReviews ulasan)'
      : '★ $formatted ($totalReviews)';
}

/// Menghasilkan maksimal 2 huruf inisial untuk fallback avatar Mitra.
String mitraInitials(String fullName) {
  final parts = fullName.trim().split(RegExp(r'\s+'));
  if (parts.isEmpty || parts.first.isEmpty) return 'M';
  if (parts.length == 1) return parts.first[0].toUpperCase();
  return '${parts.first[0]}${parts[1][0]}'.toUpperCase();
}

/// Avatar foto profil Mitra berbentuk lingkaran dengan fallback inisial aman offline.
class MitraAvatar extends StatelessWidget {
  final String? photoUrl;
  final Uint8List? memoryBytes;
  final String fullName;
  final double size;

  const MitraAvatar({
    super.key,
    required this.fullName,
    this.photoUrl,
    this.memoryBytes,
    this.size = 50,
  });

  @override
  Widget build(BuildContext context) {
    final trimmedUrl = photoUrl?.trim();
    final hasUrl = trimmedUrl != null && trimmedUrl.isNotEmpty;

    Widget content;
    if (memoryBytes != null && memoryBytes!.isNotEmpty) {
      content = Image.memory(
        memoryBytes!,
        width: size,
        height: size,
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => _initialsFallback(),
      );
    } else if (hasUrl) {
      content = Image.network(
        trimmedUrl,
        headers: ApiClient.imageHeadersFor(trimmedUrl),
        width: size,
        height: size,
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => _initialsFallback(),
        loadingBuilder: (context, child, loadingProgress) {
          if (loadingProgress == null) return child;
          return _initialsFallback();
        },
      );
    } else {
      content = _initialsFallback();
    }

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(
          color: AppColors.emeraldActive.withValues(alpha: 0.35),
          width: 1.5,
        ),
      ),
      child: ClipOval(child: content),
    );
  }

  Widget _initialsFallback() {
    return Container(
      width: size,
      height: size,
      color: AppColors.forestDeep,
      alignment: Alignment.center,
      child: Text(
        mitraInitials(fullName),
        style: TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.w800,
          fontSize: (size * 0.34).clamp(13, 24).toDouble(),
        ),
      ),
    );
  }
}

/// Badge rating bintang real dari SQL (`★ 4.8 (3)` / `★ 4.8 (3 ulasan)` atau `★ -`).
class MitraRatingBadge extends StatelessWidget {
  final double? averageRating;
  final int totalReviews;
  final bool includeUlasanWord;

  const MitraRatingBadge({
    super.key,
    required this.averageRating,
    required this.totalReviews,
    this.includeUlasanWord = false,
  });

  @override
  Widget build(BuildContext context) {
    final hasRating = averageRating != null && totalReviews > 0;
    final label = formatMitraRatingLabel(
      averageRating: averageRating,
      totalReviews: totalReviews,
      includeUlasanWord: includeUlasanWord,
    );
    // Pisahkan simbol '★ ' dari nilainya agar bintang berwarna emas sedangkan
    // Text.rich tetap cocok dengan teks persis '★ -' atau '★ 4.8 (3)'.
    final detailText = label.substring(2);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: hasRating
            ? AppColors.amberWarning.withValues(alpha: 0.12)
            : AppColors.surfaceSand,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: hasRating
              ? AppColors.amberWarning.withValues(alpha: 0.35)
              : AppColors.borderHairline,
        ),
      ),
      child: Text.rich(
        TextSpan(
          children: [
            TextSpan(
              text: '★ ',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: hasRating ? AppColors.amberWarning : AppColors.mutedStone,
              ),
            ),
            TextSpan(
              text: detailText,
              style: AppTheme.mono(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: hasRating ? AppColors.charcoalSlate : AppColors.mutedStone,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
