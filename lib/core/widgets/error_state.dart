import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../errors/friendly_error.dart';
import '../l10n/tr.dart';
import '../theme/app_colors.dart';
import '../theme/design_tokens.dart';
import 'empty_state.dart';

/// A frase que se mostra a quem usa a app quando um pedido falha.
///
/// É o [friendlyError]: uma única tabela de mensagens para a app inteira (login,
/// notificações, carteira, ecrãs de dados...), em vez de uma por ecrã. Mantém-se
/// este nome por ser o que os ecrãs já importam.
String mensagemDeErro(Object? erro) =>
    friendlyError(erro ?? 'Erro desconhecido');

/// O estado de erro de um ecrã que carrega dados.
///
/// Em vez de `Center(child: Text('Erro: $e'))`. Com [onRetry], mostra um botão
/// "Tentar de novo". [compact] serve para erros dentro de uma secção (um passo
/// do checkout, por exemplo), onde o desenho grande ficava desproporcionado.
class ErrorState extends StatelessWidget {
  final Object? error;
  final VoidCallback? onRetry;
  final bool compact;

  const ErrorState({super.key, this.error, this.onRetry, this.compact = false});

  @override
  Widget build(BuildContext context) {
    // A excepção verdadeira vai para o registo de quem desenvolve, não para o
    // ecrã.
    if (kDebugMode) debugPrint('ErrorState: $error');

    final mensagem = mensagemDeErro(error);

    if (compact) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(
              Icons.cloud_off_outlined,
              size: AppSizes.iconLg,
              color: AppColors.textSecondary,
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  TrText(mensagem, style: AppText.bodyMuted),
                  if (onRetry != null)
                    TextButton(
                      onPressed: onRetry,
                      // Sem a folga lateral do botão, para o texto alinhar
                      // com a frase de cima.
                      style: TextButton.styleFrom(
                        padding: EdgeInsets.zero,
                        alignment: Alignment.centerLeft,
                      ),
                      child: const TrText('Tentar de novo'),
                    ),
                ],
              ),
            ),
          ],
        ),
      );
    }

    return EmptyState(
      icon: Icons.cloud_off_outlined,
      title: 'Não foi possível carregar',
      subtitle: mensagem,
      actionLabel: onRetry == null ? null : 'Tentar de novo',
      onAction: onRetry,
    );
  }
}
