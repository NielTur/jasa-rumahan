import 'package:core/core.dart';
import 'package:flutter/material.dart';

import '../../service/customer_order_action_service.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_theme.dart';

/// Avatar lingkaran foto profil Mitra dengan fallback inisial nama.
class MitraAvatar extends StatelessWidget {
  final String name;
  final String? photoUrl;
  final double size;

  const MitraAvatar({
    super.key,
    required this.name,
    this.photoUrl,
    this.size = 50,
  });

  Widget _buildInitialFallback() {
    final trimmed = name.trim();
    final initial = trimmed.isNotEmpty ? trimmed[0].toUpperCase() : 'M';

    return Container(
      width: size,
      height: size,
      decoration: const BoxDecoration(
        color: AppColors.mintTint,
        shape: BoxShape.circle,
      ),
      alignment: Alignment.center,
      child: Text(
        initial,
        style: TextStyle(
          color: AppColors.forestDeep,
          fontWeight: FontWeight.w800,
          fontSize: size * 0.36,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final cleanUrl = photoUrl?.trim();
    final hasPhoto = cleanUrl != null && cleanUrl.isNotEmpty;

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: AppColors.borderHairline, width: 1.5),
      ),
      child: ClipOval(
        child: hasPhoto
            ? Image.network(
                cleanUrl,
                headers: ApiClient.imageHeadersFor(cleanUrl),
                width: size,
                height: size,
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => _buildInitialFallback(),
                loadingBuilder: (_, child, progress) {
                  if (progress == null) return child;
                  return _buildInitialFallback();
                },
              )
            : _buildInitialFallback(),
      ),
    );
  }
}

/// Format label rating nyata dari database: `★ 4.8 (3 ulasan)` atau `★ -` bila belum ada ulasan.
String formatMitraRatingLabel(dynamic averageRating, dynamic totalReviews) {
  final avg = averageRating is num
      ? averageRating.toDouble()
      : double.tryParse('${averageRating ?? ''}');
  final count = totalReviews is num
      ? totalReviews.toInt()
      : int.tryParse('${totalReviews ?? ''}') ?? 0;

  if (avg != null && count > 0) {
    return '★ ${avg.toStringAsFixed(1)} ($count ulasan)';
  }
  return '★ -';
}

/// Badge rating bintang nyata untuk Mitra (tidak pernah memakai angka dummy).
class MitraRatingBadge extends StatelessWidget {
  final dynamic averageRating;
  final dynamic totalReviews;

  const MitraRatingBadge({
    super.key,
    required this.averageRating,
    required this.totalReviews,
  });

  @override
  Widget build(BuildContext context) {
    final avg = averageRating is num
        ? averageRating.toDouble()
        : double.tryParse('${averageRating ?? ''}');
    final count = totalReviews is num
        ? totalReviews.toInt()
        : int.tryParse('${totalReviews ?? ''}') ?? 0;
    final hasRating = avg != null && count > 0;
    final label = formatMitraRatingLabel(averageRating, totalReviews);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: hasRating
            ? const Color(0xFFFFFBEB)
            : AppColors.surfaceSand.withValues(alpha: 0.8),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: hasRating
              ? const Color(0xFFFDE68A)
              : AppColors.borderHairline,
        ),
      ),
      child: Text(
        label,
        style: AppTheme.mono(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          color: hasRating ? const Color(0xFFB45309) : AppColors.mutedStone,
        ),
      ),
    );
  }
}

/// Kartu interaktif "Beri Rating Mitra" atau ringkasan "Rating Anda untuk Mitra"
/// untuk pesanan berstatus `completed` yang sudah memiliki mitra.
class MitraRatingSection extends StatefulWidget {
  final String orderCode;
  final Map<String, dynamic> order;
  final CustomerOrderActionService actionService;
  final ValueChanged<Map<String, dynamic>> onOrderUpdated;
  final String? guestPhone;
  final EdgeInsetsGeometry margin;

  const MitraRatingSection({
    super.key,
    required this.orderCode,
    required this.order,
    required this.actionService,
    required this.onOrderUpdated,
    this.guestPhone,
    this.margin = const EdgeInsets.only(bottom: 14),
  });

  @override
  State<MitraRatingSection> createState() => _MitraRatingSectionState();
}

class _MitraRatingSectionState extends State<MitraRatingSection> {
  final TextEditingController _reviewController = TextEditingController();
  int _selectedRating = 0;
  bool _submitting = false;

  static const Map<int, String> _reactionLabels = {
    1: 'Sangat Kurang',
    2: 'Kurang Memuaskan',
    3: 'Cukup Baik',
    4: 'Memuaskan',
    5: 'Sangat Memuaskan',
  };

  @override
  void dispose() {
    _reviewController.dispose();
    super.dispose();
  }

  Future<void> _submitRating() async {
    if (_submitting || _selectedRating < 1 || _selectedRating > 5) return;

    setState(() => _submitting = true);

    try {
      final updatedOrder = await widget.actionService.submitRating(
        widget.orderCode,
        rating: _selectedRating,
        review: _reviewController.text,
        phone: widget.guestPhone,
      );

      if (!mounted) return;

      setState(() => _submitting = false);
      widget.onOrderUpdated(updatedOrder);

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Terima kasih! Rating Anda untuk mitra telah dikirim.'),
        ),
      );
    } catch (error) {
      if (!mounted) return;
      setState(() => _submitting = false);

      final msg = error is ApiException ? error.message : error.toString();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(msg), backgroundColor: AppColors.coralDanger),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final status = widget.order['order_status']?.toString();
    final rawMitra = widget.order['mitra'];
    if (status != 'completed' || rawMitra is! Map || rawMitra.isEmpty) {
      return const SizedBox.shrink();
    }

    final rawRating = widget.order['rating'];
    final existingRating = rawRating is Map
        ? Map<String, dynamic>.from(rawRating)
        : null;

    if (existingRating != null) {
      return _buildSubmittedRatingCard(context, existingRating);
    }

    final canRate = widget.order['can_rate'] != false;
    if (!canRate) {
      return const SizedBox.shrink();
    }

    final mitraName = rawMitra['full_name']?.toString().trim() ?? 'Mitra';
    return _buildRatingFormCard(context, mitraName);
  }

  Widget _buildRatingFormCard(BuildContext context, String mitraName) {
    final reaction = _selectedRating > 0
        ? _reactionLabels[_selectedRating]!
        : 'Ketuk bintang (1–5) untuk menilai kinerja $mitraName';

    return Card(
      margin: widget.margin,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: const BorderSide(color: AppColors.amberWarning, width: 1.2),
      ),
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFFBEB),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(
                    Icons.star_rounded,
                    color: AppColors.amberWarning,
                    size: 20,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Beri Rating Mitra',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      Text(
                        'Penilaian Anda membantu menjaga kualitas layanan mitra.',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(5, (index) {
                final starValue = index + 1;
                final filled = starValue <= _selectedRating;

                return Semantics(
                  button: true,
                  selected: filled,
                  label: 'Bintang $starValue',
                  child: IconButton(
                    onPressed: _submitting
                        ? null
                        : () => setState(() => _selectedRating = starValue),
                    iconSize: 36,
                    splashRadius: 24,
                    tooltip: 'Beri $starValue bintang',
                    icon: Icon(
                      filled ? Icons.star_rounded : Icons.star_border_rounded,
                      color: filled
                          ? AppColors.amberWarning
                          : AppColors.mutedStone,
                    ),
                  ),
                );
              }),
            ),
            const SizedBox(height: 4),
            Text(
              reaction,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.labelLarge?.copyWith(
                color: _selectedRating > 0
                    ? AppColors.forestDeep
                    : AppColors.mutedStone,
              ),
            ),
            const SizedBox(height: 14),
            TextField(
              controller: _reviewController,
              enabled: !_submitting,
              maxLines: 2,
              maxLength: 500,
              decoration: const InputDecoration(
                labelText: 'Ulasan singkat (opsional)',
                hintText: 'Tulis kesan Anda terhadap hasil kerja mitra...',
              ),
            ),
            const SizedBox(height: 10),
            FilledButton.icon(
              onPressed: (_selectedRating == 0 || _submitting)
                  ? null
                  : _submitRating,
              icon: _submitting
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Icon(Icons.send_rounded, size: 18),
              label: Text(_submitting ? 'Mengirim...' : 'Kirim Rating'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSubmittedRatingCard(
    BuildContext context,
    Map<String, dynamic> ratingData,
  ) {
    final score = ratingData['rating'] is num
        ? (ratingData['rating'] as num).toInt()
        : int.tryParse('${ratingData['rating'] ?? ''}') ?? 0;
    final review = ratingData['review']?.toString().trim() ?? '';
    final reaction = _reactionLabels[score] ?? '';

    return Card(
      margin: widget.margin,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: const BorderSide(color: AppColors.emeraldActive, width: 1.2),
      ),
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    const Icon(
                      Icons.star_rounded,
                      color: AppColors.amberWarning,
                      size: 20,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      'Rating Anda untuk Mitra',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                  ],
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.mintTint,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    '$score / 5',
                    style: AppTheme.mono(
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      color: AppColors.forestDeep,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                ...List.generate(5, (index) {
                  final filled = index < score;
                  return Icon(
                    filled ? Icons.star_rounded : Icons.star_border_rounded,
                    size: 22,
                    color: filled
                        ? AppColors.amberWarning
                        : AppColors.mutedStone,
                  );
                }),
                if (reaction.isNotEmpty) ...[
                  const SizedBox(width: 8),
                  Text(
                    reaction,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: AppColors.forestDeep,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ],
            ),
            if (review.isNotEmpty) ...[
              const SizedBox(height: 10),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.canvasCream,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.borderHairline),
                ),
                child: Text(
                  '"$review"',
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
