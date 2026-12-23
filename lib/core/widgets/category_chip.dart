import 'package:banca_app/core/l10n/tr.dart';
import 'package:flutter/material.dart';

import '../models/category.dart';
import '../theme/app_colors.dart';

class CategoryChip extends StatelessWidget {
  final Category category;
  final bool isSelected;
  final VoidCallback? onTap;

  const CategoryChip({
    super.key,
    required this.category,
    this.isSelected = false,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final chipColor = category.color ?? AppColors.primary;

    return Semantics(
      button: true,
      selected: isSelected,
      label: category.name,
      child: GestureDetector(
        onTap: onTap,
        child: SizedBox(
          width: 84,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                width: 62,
                height: 62,
                decoration: BoxDecoration(
                  // A ilustração fica sempre sobre fundo claro. Antes, escolher
                  // pintava o quadrado de azul sólido — com um ícone 3D também
                  // azul, a figura desaparecia dentro do próprio destaque.
                  color: isSelected
                      ? Colors.white
                      : chipColor.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(18),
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
                padding: const EdgeInsets.all(4),
                child: _Ilustracao(category: category, cor: chipColor),
              ),
              const SizedBox(height: 8),
              TrText(
                category.name,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 11,
                  height: 1.15,
                  fontWeight: isSelected ? FontWeight.w700 : FontWeight.w600,
                  color: isSelected ? chipColor : AppColors.textPrimary,
                ),
                textAlign: TextAlign.center,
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

  Widget _icone() => Icon(category.icon, color: cor, size: 26);
}
