import 'package:banca_app/core/l10n/tr.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/company_credits.dart';

class TermsScreen extends StatelessWidget {
  const TermsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const TrText('Termos e Condições')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TrText(
              'Termos e Condições de Uso',
              style: GoogleFonts.plusJakartaSans(
                fontSize: 22,
                fontWeight: FontWeight.w800,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 8),
            TrText(
              'Última actualização: Dezembro 2026',
              style: GoogleFonts.inter(fontSize: 13, color: AppColors.textHint),
            ),
            const SizedBox(height: 24),
            _buildSection(
              '1. Aceitação dos Termos',
              'Ao criar uma conta e utilizar a plataforma BANCA, o utilizador concorda com estes Termos e Condições. Se não concordar, não deve utilizar os nossos serviços.',
            ),
            _buildSection(
              '2. Descrição do Serviço',
              'O BANCA é um marketplace digital que conecta compradores e vendedores em Moçambique. A plataforma permite a compra e venda de produtos, gestão de pagamentos através de carteira digital e processamento de transacções via mobile money.',
            ),
            _buildSection(
              '3. Registo e Conta',
              '• O utilizador deve fornecer informações verdadeiras e actualizadas.\n'
                  '• Cada pessoa pode ter apenas uma conta.\n'
                  '• O utilizador é responsável pela segurança da sua conta e senha.\n'
                  '• Vendedores e estafetas só começam a operar depois de a BANCA verificar os seus documentos.',
            ),
            _buildSection(
              '4. Carteira Digital',
              '• Cada utilizador tem uma carteira digital em Meticais (MZN).\n'
                  '• Depósitos: taxa de 3% cobrada pela Paysuite.\n'
                  '• Levantamentos: sem taxa, mínimo 100 MT, máximo 50.000 MT/dia.\n'
                  '• O saldo na carteira não gera juros.',
            ),
            _buildSection(
              '5. Comissões e Taxas',
              '• A plataforma cobra 15% sobre o valor dos produtos de cada venda.\n'
                  '• Na entrega ao domicílio o comprador paga também a taxa de entrega, mostrada antes da compra.\n'
                  '• A taxa de entrega é do estafeta, menos a percentagem da plataforma.\n'
                  '• As comissões são deduzidas automaticamente quando a venda é concluída.',
            ),
            _buildSection(
              '6. Pagamentos e Códigos de Entrega',
              '• O valor pago fica retido pela BANCA até a encomenda ser entregue.\n'
                  '• O comprador recebe um código e só o deve dar quando tiver a encomenda nas mãos.\n'
                  '• Dar o código confirma a recepção e liberta o pagamento ao vendedor e ao estafeta.\n'
                  '• Se o código não for dado, o estafeta pode declarar a entrega com fotografia; o pagamento é libertado 48 horas depois se não houver contestação.\n'
                  '• Na recolha no local sem código, a BANCA analisa a prova e decide.\n'
                  '• Uma encomenda contestada fica retida até decisão da BANCA.',
            ),
            _buildSection(
              '7. Responsabilidades do Vendedor',
              '• Garantir que os produtos correspondem à descrição.\n'
                  '• Enviar os produtos dentro do prazo acordado.\n'
                  '• Manter informações de contacto actualizadas.\n'
                  '• Respeitar a legislação moçambicana sobre comércio.',
            ),
            _buildSection(
              '8. Responsabilidades do Comprador',
              '• Verificar a descrição do produto antes da compra.\n'
                  '• Confirmar a recepção do produto em bom estado.\n'
                  '• Reportar problemas dentro de 48 horas.\n'
                  '• Não utilizar a plataforma para fins fraudulentos.',
            ),
            _buildSection(
              '9. Cancelamento e Reembolsos',
              '• Na entrega, o comprador pode cancelar enquanto nenhum estafeta tiver aceite.\n'
                  '• O vendedor pode cancelar antes de entregar a encomenda.\n'
                  '• Reembolsos são processados para a carteira digital.\n'
                  '• Disputas são decididas pela equipa BANCA com base nas provas apresentadas.',
            ),
            _buildSection(
              '9-A. Estafetas e Empresas de Entrega',
              '• O registo exige documentos pessoais, fotografias do veículo e, para veículos a motor, carta de condução e matrícula.\n'
                  '• O primeiro a aceitar um pedido fica responsável por ele.\n'
                  '• O estafeta recebe o código do vendedor ao recolher e o código do cliente ao entregar.\n'
                  '• Uma entrega não recolhida em 3 horas volta à fila.\n'
                  '• Declarações falsas levam à suspensão da conta e à retenção do pagamento.',
            ),
            _buildSection(
              '10. Eliminação de Conta',
              '• O utilizador pode solicitar a eliminação da sua conta a qualquer momento.\n'
                  '• O saldo existente deve ser levantado antes da eliminação.\n'
                  '• Os dados pessoais serão eliminados conforme a lei de protecção de dados.',
            ),
            _buildSection(
              '11. Privacidade',
              '• Os dados pessoais são protegidos conforme a nossa Política de Privacidade.\n'
                  '• Não partilhamos dados pessoais com terceiros sem consentimento.\n'
                  '• O utilizador pode solicitar acesso ou eliminação dos seus dados.',
            ),
            _buildSection(
              '12. Contactos',
              'Para questões relacionadas com estes termos, contacte-nos:\n'
                  '• Email: suporte@banca.co.mz\n'
                  '• Telefone: +258 84 000 0000\n'
                  '• Website: www.banca.co.mz',
            ),
            const CompanyCredits(),
            const SizedBox(height: 32),
          ],
        ),
      ),
    );
  }

  Widget _buildSection(String title, String content) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TrText(
            title,
            style: GoogleFonts.plusJakartaSans(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 8),
          TrText(
            content,
            style: GoogleFonts.inter(
              fontSize: 14,
              height: 1.6,
              color: AppColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}
