import 'package:banca_app/core/l10n/tr.dart';
import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/design_tokens.dart';

/// O campo de pesquisa do ecrã inicial: não se escreve nele, toca-se e abre o
/// ecrã de pesquisa. Tem o aspecto de um campo para o utilizador saber o que
/// fazer com ele, mas é um botão e comporta-se como tal.
class SearchFieldButton extends StatelessWidget {
  final VoidCallback onTap;
  final String hint;

  const SearchFieldButton({
    super.key,
    required this.onTap,
    this.hint = 'O que procuras hoje?',
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: tr(context, 'Pesquisar produtos'),
      child: Material(
        color: AppColors.surface,
        borderRadius: AppRadius.mdAll,
        child: InkWell(
          onTap: onTap,
          borderRadius: AppRadius.mdAll,
          child: Container(
            constraints: const BoxConstraints(minHeight: AppSizes.touch),
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
            decoration: BoxDecoration(
              borderRadius: AppRadius.mdAll,
              border: Border.all(color: AppColors.border),
              boxShadow: AppShadows.card,
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.search,
                  color: AppColors.primary,
                  size: AppSizes.iconLg,
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: TrText(
                    hint,
                    style: AppText.body.copyWith(color: AppColors.textHint),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                const Icon(
                  Icons.tune,
                  color: AppColors.textSecondary,
                  size: AppSizes.iconMd,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
