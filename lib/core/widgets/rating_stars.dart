import 'package:banca_app/core/l10n/tr.dart';
import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

class RatingStars extends StatelessWidget {
  final double rating;
  final int? reviewCount;
  final double size;

  const RatingStars({
    super.key,
    required this.rating,
    this.reviewCount,
    this.size = 16,
  });

  String _formatCount(int count) {
    if (count >= 1000) {
      return '${(count / 1000).toStringAsFixed(1)}k';
    }
    return count.toString();
  }

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (int i = 1; i <= 5; i++)
          Icon(
            i <= rating.round()
                ? Icons.star
                : (i - 0.5 <= rating ? Icons.star_half : Icons.star_border),
            size: size,
            color: AppColors.rating,
          ),
        const SizedBox(width: 4),
        TrText(
          rating.toStringAsFixed(1),
          style: TextStyle(
            fontSize: size - 2,
            fontWeight: FontWeight.w600,
            color: AppColors.textPrimary,
          ),
        ),
        if (reviewCount != null) ...[
          const SizedBox(width: 4),
          TrText(
            '(${_formatCount(reviewCount!)})',
            style: TextStyle(fontSize: size - 2, color: AppColors.textHint),
          ),
        ],
      ],
    );
  }
}
