import 'package:banca_app/core/l10n/tr.dart';
import 'package:flutter/material.dart';

import '../theme/design_tokens.dart';

/// O tom de uma etiqueta de estado.
enum StatusTone { neutral, info, success, warning, error }

/// Uma etiqueta de estado ("Pendente", "Em trânsito", "Entregue").
///
/// Cada tom traz o par texto/fundo já escolhido, e todos passam 4,5:1. Antes,
/// cada ecrã tingia o fundo com a cor do estado e escrevia o texto com essa
/// mesma cor: o laranja de `AppColors.warning` sobre o seu próprio fundo a 10%
/// dá cerca de 2:1 — "Pendente" mal se lia.
class StatusChip extends StatelessWidget {
  final String label;
  final StatusTone tone;

  const StatusChip({
    super.key,
    required this.label,
    this.tone = StatusTone.neutral,
  });

  /// Par (fundo, texto) de cada tom. Público para o teste de contraste.
  static const cores = {
    StatusTone.neutral: (Color(0xFFF0F2F5), Color(0xFF475569)),
    StatusTone.info: (Color(0xFFE6EFFA), Color(0xFF0756B8)),
    StatusTone.success: (Color(0xFFDCFCE7), Color(0xFF15803D)),
    StatusTone.warning: (Color(0xFFFEF3C7), Color(0xFF92400E)),
    StatusTone.error: (Color(0xFFFEE2E2), Color(0xFFB91C1C)),
  };

  @override
  Widget build(BuildContext context) {
    final (fundo, texto) = cores[tone]!;
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.xs,
      ),
      decoration: BoxDecoration(color: fundo, borderRadius: AppRadius.smAll),
      child: TrText(
        label,
        style: AppText.small.copyWith(
          color: texto,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}
