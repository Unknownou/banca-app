import 'package:banca_app/core/l10n/tr.dart';
import 'package:flutter/material.dart';

import '../extensions/meticais.dart';
import '../theme/app_colors.dart';
import '../theme/design_tokens.dart';

String formatMt(double value) => Meticais(value).formatted;

class PriceTag extends StatelessWidget {
  final double price;
  final double? originalPrice;
  final double fontSize;

  const PriceTag({
    super.key,
    required this.price,
    this.originalPrice,
    this.fontSize = AppFontSize.body,
  });

  @override
  Widget build(BuildContext context) {
    final hasDiscount = originalPrice != null && originalPrice! > price;
    return Wrap(
      spacing: AppSpacing.sm,
      runSpacing: AppSpacing.hair,
      crossAxisAlignment: WrapCrossAlignment.end,
      children: [
        TrText(
          formatMt(price),
          style: AppText.price.copyWith(fontSize: fontSize),
        ),
        if (hasDiscount)
          TrText(
            formatMt(originalPrice!),
            style: AppText.small.copyWith(
              // O preço riscado desce um degrau da escala, em vez de um
              // número solto (fontSize - 2 dava 12, 18 ou 22 conforme o caso).
              fontSize: fontSize > AppFontSize.large
                  ? AppFontSize.body
                  : AppFontSize.small,
              decoration: TextDecoration.lineThrough,
              decorationColor: AppColors.textSecondary,
            ),
          ),
      ],
    );
  }
}
