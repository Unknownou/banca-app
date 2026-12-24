import 'package:banca_app/core/l10n/tr.dart';
import 'package:flutter/material.dart';

import '../models/category.dart';
import '../theme/app_colors.dart';
import '../theme/design_tokens.dart';

class CategoryChip extends StatelessWidget {
  final Category category;
  final bool isSelected;
  final VoidCallback? onTap;

  /// O lado do azulejo com a ilustração. A tira de categorias calcula-o para
  /// que as cinco caibam na largura do ecrã.
  final double size;

  /// A largura reservada ao rótulo. Por defeito, a do azulejo. Na fila com
  /// rolagem sobra espaço, e "Computadores" (~70 px a 11 px) não tem de
  /// encolher até ficar ilegível para caber em 62.
  final double? labelWidth;

  const CategoryChip({
    super.key,
    required this.category,
    this.isSelected = false,
    this.onTap,
    this.size = 62,
    this.labelWidth,
  });

  @override
  Widget build(BuildContext context) {
    final chipColor = category.color ?? AppColors.primary;

    return Semantics(
      button: true,
      selected: isSelected,
      label: category.name,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: SizedBox(
          width: labelWidth == null || labelWidth! < size ? size : labelWidth,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              AnimatedContainer(
                duration: AppMotion.base,
                curve: AppMotion.standard,
                width: size,
                height: size,
                padding: const EdgeInsets.all(AppSpacing.xs),
                decoration: BoxDecoration(
                  // A ilustração fica sempre sobre fundo claro. Antes, escolher
                  // pintava o quadrado de azul sólido — com uma figura azul por
                  // cima, ela desaparecia dentro do próprio destaque.
                  //
                  // No modo escuro o tom fraco da cor sobre o fundo escuro dava
                  // um azulejo quase preto, e as figuras (azuis) quase não se
                  // viam. Aí o azulejo passa a ter fundo claro, como as imagens
                  // dos cartões de produto.
                  color: isSelected
                      ? Colors.white
                      : AppColors.isDark
                      ? const Color(0xFFE9EFF8)
                      : chipColor.withValues(alpha: 0.08),
                  borderRadius: AppRadius.lgAll,
                  border: Border.all(
                    color: chipColor.withValues(alpha: isSelected ? 1 : 0.18),
                    width: isSelected ? 2 : 1.5,
                  ),
                  boxShadow: isSelected
                      ? [
                          BoxShadow(
                            color: chipColor.withValues(alpha: 0.28),
                            blurRadius: 10,
                            offset: const Offset(0, 4),
                          ),
                        ]
                      : null,
                ),
                child: _Ilustracao(category: category, cor: chipColor),
              ),
              const SizedBox(height: AppSpacing.sm),
              // O rótulo encolhe se não couber, em vez de quebrar ou cortar:
              // "Eletrónicos" mede ~62 px a 11 px e o azulejo de cinco-em-fila
              // tem ~65. (Um OverflowBox aqui rebentava o layout: dentro de
              // uma Column sem altura limite tenta ocupar altura infinita.)
              FittedBox(
                fit: BoxFit.scaleDown,
                child: TrText(
                  category.name,
                  maxLines: 1,
                  softWrap: false,
                  textAlign: TextAlign.center,
                  style: AppText.micro.copyWith(
                    fontWeight: isSelected ? FontWeight.w700 : FontWeight.w600,
                    color: isSelected ? chipColor : AppColors.textPrimary,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// A ilustração 3D da categoria, com o ícone como recurso.
///
/// Uma imagem em falta ou corrompida não pode deixar um buraco na fila: o
/// `errorBuilder` devolve o ícone que a app usava antes.
class _Ilustracao extends StatelessWidget {
  final Category category;
  final Color cor;

  const _Ilustracao({required this.category, required this.cor});

  @override
  Widget build(BuildContext context) {
    final caminho = category.assetPath;
    if (caminho == null) return _icone();

    return Image.asset(
      caminho,
      fit: BoxFit.contain,
      filterQuality: FilterQuality.medium,
      excludeFromSemantics: true,
      errorBuilder: (_, _, _) => _icone(),
    );
  }

  Widget _icone() => Icon(category.icon, color: cor, size: AppSizes.iconLg);
}
