import 'package:banca_app/core/l10n/tr.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../extensions/meticais.dart';
import '../theme/app_colors.dart';

String formatMt(double value) => Meticais(value).formatted;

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
    final hasDiscount = originalPrice != null && originalPrice! > price;
    return Wrap(
      spacing: 6,
      runSpacing: 2,
      crossAxisAlignment: WrapCrossAlignment.end,
      children: [
        TrText(
          formatMt(price),
          style: GoogleFonts.plusJakartaSans(
            fontSize: fontSize,
            fontWeight: FontWeight.w800,
            color: AppColors.textPrimary,
            letterSpacing: -0.2,
          ),
        ),
        if (hasDiscount)
          TrText(
            formatMt(originalPrice!),
            style: TextStyle(
              fontSize: fontSize - 2,
              color: AppColors.textSecondary,
              decoration: TextDecoration.lineThrough,
              decorationColor: AppColors.textSecondary,
            ),
          ),
      ],
    );
  }
}
