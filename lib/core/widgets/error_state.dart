import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../l10n/tr.dart';
import '../theme/app_colors.dart';
import '../theme/design_tokens.dart';
import 'empty_state.dart';

/// A frase que se mostra a quem usa a app quando um pedido falha.
///
/// Antes, cada ecrã escrevia `Erro: $e`, e o utilizador lia coisas como
/// "LateInitializationError: Field '' has not been initialized" ou o texto de
/// uma excepção do Postgres. Isso não o ajuda a fazer nada e dá a impressão de
/// uma app por acabar. Aqui a excepção fica de fora e diz-se o que fazer.
///
/// Distingue só o que muda a atitude de quem lê: sem rede (tentar de novo),
/// sessão ou permissão (entrar de novo) e o resto (a culpa não é dele).
String mensagemDeErro(Object? erro) {
  final t = '$erro'.toLowerCase();

  const rede = [
    'socketexception',
    'failed host lookup',
    'clientexception',
    'xmlhttprequest',
    'timeoutexception',
    'connection closed',
    'connection refused',
    'network is unreachable',
    'handshakeexception',
  ];
  if (rede.any(t.contains)) {
    return 'Sem ligação à internet. Verifique a rede e tente de novo.';
  }

  const sessao = [
    'jwt',
    'not authenticated',
    'unauthorized',
    'permission denied',
    '42501',
    'pgrst301',
  ];
  if (sessao.any(t.contains)) {
    return 'A sua sessão expirou ou não tem permissão. Entre de novo.';
  }

  return 'Algo correu mal do nosso lado. Tente de novo dentro de instantes.';
}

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
            const Icon(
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
