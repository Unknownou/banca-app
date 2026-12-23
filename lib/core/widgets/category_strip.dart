import 'package:flutter/material.dart';

import '../models/category.dart';
import '../theme/design_tokens.dart';
import 'category_chip.dart';

/// A fila de categorias, igual no ecrã inicial e no das categorias.
///
/// Havia duas filas, cada uma com chips de 70 px e folgas de 12 e 16: cinco
/// chips pedem 398 px e um ecrã de 390 tem 358 de largura útil, por isso a
/// quinta categoria aparecia cortada ("Outro…") nos dois sítios. Aqui, se as
/// categorias cabem, repartem-se pela largura; se não cabem, a fila rola.
class CategoryStrip extends StatelessWidget {
  final List<Category> categories;
  final String? selectedId;
  final ValueChanged<Category> onSelected;
  final EdgeInsetsGeometry padding;

  const CategoryStrip({
    super.key,
    required this.categories,
    required this.onSelected,
    this.selectedId,
    this.padding = AppSpacing.screen,
  });

  /// Abaixo disto a ilustração fica pequena demais para se ler.
  static const double _minimo = 56;
  static const double _maximo = 68;
  static const double _folga = AppSpacing.sm;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final n = categories.length;
        final util = constraints.maxWidth - padding.horizontal;
        final lado = n == 0 ? _maximo : (util - (n - 1) * _folga) / n;

        if (lado >= _minimo) {
          final tamanho = lado.clamp(_minimo, _maximo).toDouble();
          return Padding(
            padding: padding,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [for (final c in categories) _chip(c, tamanho)],
            ),
          );
        }

        // Não cabem: rola, com folga maior para se perceber que há mais.
        return SizedBox(
          height: 62 + AppSpacing.sm + AppSpacing.xl,
          child: ListView.separated(
            padding: padding,
            scrollDirection: Axis.horizontal,
            itemCount: n,
            separatorBuilder: (_, _) => const SizedBox(width: AppSpacing.xs),
            itemBuilder: (_, i) => _chip(categories[i], 62, labelWidth: 80),
          ),
        );
      },
    );
  }

  Widget _chip(Category c, double tamanho, {double? labelWidth}) =>
      CategoryChip(
        category: c,
        size: tamanho,
        labelWidth: labelWidth,
        isSelected: c.id == selectedId,
        onTap: () => onSelected(c),
      );
}
