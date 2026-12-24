import 'package:banca_app/core/l10n/tr.dart';
import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/design_tokens.dart';

/// O convite a abrir uma banca, no ecrã inicial.
class SellerBanner extends StatelessWidget {
  final VoidCallback onPressed;

  const SellerBanner({super.key, required this.onPressed});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.xl),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [AppColors.primary, Color(0xFF0A3D7A), AppColors.primaryDark],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          stops: [0.0, 0.6, 1.0],
        ),
        borderRadius: AppRadius.xlAll,
        boxShadow: [
          // Mais discreto do que o brilho de antes (35%): um banner que
          // ofusca os produtos por baixo dele está a competir com eles.
          BoxShadow(
            color: AppColors.primary.withValues(alpha: 0.2),
            blurRadius: 16,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Stack(
        children: [
          Positioned(
            right: -AppSpacing.xl,
            top: -AppSpacing.xl,
            child: Container(
              width: 100,
              height: 100,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white.withValues(alpha: 0.06),
              ),
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.sm,
                  vertical: AppSpacing.xs,
                ),
                decoration: const BoxDecoration(
                  color: AppColors.warmAccent,
                  borderRadius: AppRadius.xsAll,
                ),
                child: TrText(
                  'NOVO',
                  style: AppText.micro.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.5,
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              TrText(
                'Abra a sua banca\nonline hoje',
                style: AppText.headline.copyWith(color: Colors.white),
              ),
              const SizedBox(height: AppSpacing.sm),
              TrText(
                'Venda para todo Moçambique',
                style: AppText.body.copyWith(
                  color: Colors.white.withValues(alpha: 0.8),
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              ElevatedButton(
                onPressed: onPressed,
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.white,
                  foregroundColor: AppColors.primaryDark,
                  minimumSize: const Size(0, AppSizes.buttonCompact),
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.xl,
                  ),
                  textStyle: AppText.label,
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TrText('Começar agora'),
                    SizedBox(width: AppSpacing.sm),
                    Icon(Icons.arrow_forward, size: AppSizes.iconSm),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
