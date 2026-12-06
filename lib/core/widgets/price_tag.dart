import 'package:flutter/material.dart';
import '../theme/app_colors.dart';

class PriceTag extends StatelessWidget {
  final double price;
  final double? originalPrice;
  final double fontSize;

  const PriceTag({
    super.key,
    required this.price,
    this.originalPrice,
    this.fontSize = 14,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Text(
          '${price.toStringAsFixed(0)} MT',
          style: TextStyle(
            fontSize: fontSize,
            fontWeight: FontWeight.w700,
            color: AppColors.textPrimary,
          ),
        ),
        if (originalPrice != null && originalPrice! > price) ...[
          const SizedBox(width: 6),
          Text(
            '${originalPrice!.toStringAsFixed(0)} MT',
            style: TextStyle(
              fontSize: fontSize - 2,
              color: AppColors.textHint,
              decoration: TextDecoration.lineThrough,
              decorationColor: AppColors.textHint,
            ),
          ),
        ],
      ],
    );
  }
}
