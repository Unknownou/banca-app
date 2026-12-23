import 'package:banca_app/core/l10n/tr.dart';
import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/design_tokens.dart';

class SectionHeader extends StatelessWidget {
  final String title;
  final VoidCallback? onSeeAll;

  const SectionHeader({super.key, required this.title, this.onSeeAll});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: AppSpacing.screen,
      child: Row(
        children: [
          Expanded(
            child: TrText(
              title,
              style: AppText.title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          if (onSeeAll != null)
            // A linha mede 48 px: é o mínimo para um toque com o dedo, e o título
            // fica centrado nela. O vazio que isto abria entre o título e o
            // conteúdo não vinha do botão em si, mas do espaço que os ecrãs
            // acrescentavam por baixo (16 px por cima dos 14 de folga do
            // próprio título). Depois de um SectionHeader, no máximo
            // `AppSpacing.xs`.
            Semantics(
              button: true,
              label: 'Ver tudo em $title',
              child: InkWell(
                onTap: onSeeAll,
                borderRadius: AppRadius.smAll,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: AppSizes.touch),
                  child: Padding(
                    padding: const EdgeInsets.only(left: AppSpacing.md),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        TrText(
                          'Ver tudo',
                          style: AppText.label.copyWith(
                            color: AppColors.primary,
                          ),
                        ),
                        const SizedBox(width: AppSpacing.xs),
                        const Icon(
                          Icons.arrow_forward_ios,
                          size: AppFontSize.micro,
                          color: AppColors.primary,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
