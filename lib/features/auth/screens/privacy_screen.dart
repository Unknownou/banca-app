import 'package:flutter/material.dart';

import '../../../core/l10n/tr.dart';

/// What BANCA keeps about people, why, and who else receives it.
class PrivacyScreen extends StatelessWidget {
  const PrivacyScreen({super.key});

  static const _sections = [
    (
      'Que dados guardamos',
      'Nome, número de telefone, província, endereços e a localização que decidir registar; fotografias de perfil, da loja e dos produtos; documentos de verificação de vendedores e estafetas; encomendas, pagamentos, avaliações e mensagens ao suporte.',
    ),
    (
      'Para que os usamos',
      'Para criar e proteger a sua conta, entregar encomendas, calcular o preço da entrega, pagar e receber, verificar vendedores e estafetas, responder ao suporte e prevenir fraude.',
    ),
    (
      'Localização do estafeta',
      'É partilhada apenas enquanto tem uma entrega em curso. O cliente e a loja vêem a posição dessa entrega; o histórico só é visto pela administração.',
    ),
    (
      'Quem mais os recebe',
      'O vendedor e o estafeta recebem o que precisam para a sua encomenda. Os pagamentos passam pela PaySuite, os códigos por SMS pela MozeSMS, os dados são alojados na Supabase, os alertas passam pela Google (Firebase) e a navegação abre o Google Maps.',
    ),
    (
      'Os seus direitos',
      'Pode ver e corrigir os seus dados no perfil e pedir o encerramento da conta ou a eliminação dos dados pelo suporte. Registos financeiros podem ter de ser conservados por obrigação legal.',
    ),
  ];

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const TrText('Política de Privacidade')),
    body: ListView(
      padding: const EdgeInsets.all(20),
      children: [
        for (final (title, text) in _sections) ...[
          TrText(
            title,
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 6),
          TrText(text, style: const TextStyle(height: 1.5)),
          const SizedBox(height: 18),
        ],
      ],
    ),
  );
}
