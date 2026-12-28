import '../../../core/errors/friendly_error.dart';

import 'package:banca_app/core/l10n/tr.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/extensions/meticais.dart';
import '../../../core/models/wallet.dart';
import '../../../core/providers/wallet_provider.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/price_tag.dart';
import '../../../core/providers/auth_provider.dart';
import '../../../core/utils/operator_detector.dart';
import '../../../core/widgets/app_snackbar.dart';
import '../../../data/di/repositories_module.dart';

class WalletScreen extends ConsumerStatefulWidget {
  const WalletScreen({super.key});

  @override
  ConsumerState<WalletScreen> createState() => _WalletScreenState();
}

class _WalletScreenState extends ConsumerState<WalletScreen> {
  @override
  Widget build(BuildContext context) {
    final walletAsync = ref.watch(walletProvider);

    return Scaffold(
      appBar: AppBar(
        title: const TrText('Minha Carteira'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            tooltip: tr(context, 'Actualizar'),
            onPressed: () {
              ref.invalidate(walletProvider);
              ref.invalidate(walletTransactionsProvider);
            },
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          ref.invalidate(walletProvider);
          ref.invalidate(walletTransactionsProvider);
          await ref.read(walletProvider.future);
        },
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildBalanceCard(walletAsync),
              const SizedBox(height: 20),
              _buildActionButtons(walletAsync.hasValue),
              const SizedBox(height: 28),
              TrText(
                'Histórico de Transacções',
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 16),
              _buildTransactionList(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildBalanceCard(AsyncValue<Wallet> walletAsync) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppColors.primary, AppColors.primaryDark],
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withValues(alpha: 0.3),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TrText(
            'Saldo Disponível',
            style: GoogleFonts.inter(fontSize: 14, color: Colors.white70),
          ),
          const SizedBox(height: 8),
          walletAsync.when(
            data: (wallet) => TrText(
              wallet.formattedBalance,
              style: GoogleFonts.plusJakartaSans(
                fontSize: 36,
                fontWeight: FontWeight.w800,
                color: Colors.white,
              ),
            ),
            loading: () => const SizedBox(
              height: 44,
              child: Align(
                alignment: Alignment.centerLeft,
                child: SizedBox(
                  width: 22,
                  height: 22,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Colors.white,
                  ),
                ),
              ),
            ),
            error: (_, _) => TrText(
              Meticais(0).formatted,
              style: GoogleFonts.plusJakartaSans(
                fontSize: 36,
                fontWeight: FontWeight.w800,
                color: Colors.white,
              ),
            ),
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(20),
            ),
            child: const TrText(
              'Moeda: MZN (Meticais)',
              style: TextStyle(color: Colors.white70, fontSize: 12),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildActionButtons(bool enabled) {
    return Row(
      children: [
        Expanded(
          child: _ActionButton(
            label: 'Depositar',
            icon: Icons.add_circle_outline,
            color: AppColors.success,
            onTap: enabled ? _showDepositSheet : null,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _ActionButton(
            label: 'Levantar',
            icon: Icons.arrow_circle_up_outlined,
            color: AppColors.primary,
            onTap: enabled ? _showWithdrawSheet : null,
          ),
        ),
      ],
    );
  }

  Future<void> _showDepositSheet() async {
    final done = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const _DepositSheet(),
    );
    if (done == true && mounted) {
      ref.invalidate(walletProvider);
      ref.invalidate(walletTransactionsProvider);
    }
  }

  Future<void> _showWithdrawSheet() async {
    final done = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const _WithdrawSheet(),
    );
    if (done == true && mounted) {
      ref.invalidate(walletProvider);
      ref.invalidate(walletTransactionsProvider);
    }
  }

  Widget _buildTransactionList() {
    final txAsync = ref.watch(walletTransactionsProvider);

    return txAsync.when(
      loading: () => const Padding(
        padding: EdgeInsets.all(32),
        child: Center(child: CircularProgressIndicator()),
      ),
      error: (e, _) => _emptyBox(
        icon: Icons.error_outline,
        title: 'Não foi possível carregar',
        subtitle: e.toString().replaceFirst('Exception: ', ''),
      ),
      data: (transactions) {
        if (transactions.isEmpty) {
          return _emptyBox(
            icon: Icons.receipt_long_outlined,
            title: 'Sem transacções ainda',
            subtitle: 'Faça um depósito para começar',
          );
        }
        return Column(
          children: transactions
              .map((tx) => _TransactionTile(transaction: tx))
              .toList(),
        );
      },
    );
  }

  Widget _emptyBox({
    required IconData icon,
    required String title,
    required String subtitle,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: AppColors.surfaceVariant,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        children: [
          Icon(icon, size: 48, color: Colors.grey[300]),
          const SizedBox(height: 12),
          TrText(
            title,
            style: GoogleFonts.inter(
              fontSize: 15,
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 4),
          TrText(
            subtitle,
            textAlign: TextAlign.center,
            style: GoogleFonts.inter(fontSize: 13, color: AppColors.textHint),
          ),
        ],
      ),
    );
  }
}

class _TransactionTile extends StatelessWidget {
  final WalletTransaction transaction;

  const _TransactionTile({required this.transaction});

  bool get _isCredit =>
      transaction.type == TransactionType.deposit ||
      transaction.type == TransactionType.sale ||
      transaction.type == TransactionType.refund ||
      transaction.type == TransactionType.escrowRelease;

  @override
  Widget build(BuildContext context) {
    final (statusLabel, statusColor) = switch (transaction.status) {
      TransactionStatus.completed => ('Concluído', AppColors.success),
      TransactionStatus.pending => ('Pendente', Colors.orange),
      TransactionStatus.failed => ('Falhou', Colors.red),
      TransactionStatus.refunded => ('Devolvido', AppColors.textSecondary),
    };

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: (_isCredit ? AppColors.success : AppColors.primary)
                  .withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(
              _isCredit ? Icons.arrow_downward : Icons.arrow_upward,
              size: 18,
              color: _isCredit ? AppColors.success : AppColors.primary,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TrText(
                  transaction.description,
                  style: GoogleFonts.inter(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 2),
                Row(
                  children: [
                    TrText(
                      '${transaction.createdAt.day}/${transaction.createdAt.month}/${transaction.createdAt.year}',
                      style: GoogleFonts.inter(
                        fontSize: 12,
                        color: AppColors.textHint,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: statusColor.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: TrText(
                        statusLabel,
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w600,
                          color: statusColor,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          TrText(
            '${_isCredit ? '+' : '-'}${transaction.formattedAmount}',
            style: GoogleFonts.plusJakartaSans(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: _isCredit ? AppColors.success : AppColors.textPrimary,
            ),
          ),
        ],
      ),
    );
  }
}

class _ActionButton extends StatelessWidget {
  final String label;
  final IconData icon;
  final Color color;
  final VoidCallback? onTap;

  const _ActionButton({
    required this.label,
    required this.icon,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final disabled = onTap == null;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 20),
          decoration: BoxDecoration(
            color: color.withValues(alpha: disabled ? 0.04 : 0.08),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: color.withValues(alpha: 0.2)),
          ),
          child: Column(
            children: [
              Icon(icon, color: disabled ? Colors.grey : color, size: 32),
              const SizedBox(height: 8),
              TrText(
                label,
                style: TextStyle(
                  fontWeight: FontWeight.w600,
                  color: disabled ? Colors.grey : color,
                  fontSize: 14,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DepositSheet extends ConsumerStatefulWidget {
  const _DepositSheet();

  @override
  ConsumerState<_DepositSheet> createState() => _DepositSheetState();
}

class _DepositSheetState extends ConsumerState<_DepositSheet> {
  final _amountController = TextEditingController();
  bool _submitting = false;
  String? _error;

  @override
  void dispose() {
    _amountController.dispose();
    super.dispose();
  }

  Future<void> _submit(double amount) async {
    setState(() {
      _submitting = true;
      _error = null;
    });

    try {
      final result = await ref
          .read(walletRepositoryProvider)
          .deposit(amountCents: (amount * 100).round());

      if (!mounted) return;

      final uri = Uri.tryParse(result.checkoutUrl ?? '');
      if (uri != null && uri.hasScheme) {
        // opened from a button: browsers block pages opened after a wait
        await showDialog<void>(
          context: context,
          builder: (ctx) => AlertDialog(
            title: const TrText('Concluir pagamento'),
            content: const TrText(
              'Abra a página da Paysuite, confirme o pagamento e volte à BANCA. O saldo actualiza automaticamente.',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(ctx).pop(),
                child: const TrText('Mais tarde'),
              ),
              ElevatedButton(
                onPressed: () {
                  launchUrl(uri, mode: LaunchMode.externalApplication);
                  Navigator.of(ctx).pop();
                },
                child: const TrText('Pagar agora'),
              ),
            ],
          ),
        );
        if (!mounted) return;
      }
      Navigator.of(context).pop(true);
      AppSnackbar.success(context, result.message);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = friendlyError(e);
        _submitting = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final amount = double.tryParse(_amountController.text.replaceAll(',', '.')) ?? 0;
    final fee = double.parse((amount * 0.03).toStringAsFixed(2));

    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      padding: EdgeInsets.only(
        left: 24,
        right: 24,
        top: 24,
        bottom: MediaQuery.of(context).viewInsets.bottom + 24,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.grey[300],
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          const SizedBox(height: 20),
          TrText(
            'Depositar via Paysuite',
            style: GoogleFonts.plusJakartaSans(
              fontSize: 20,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 20),
          const _AccountNumber(),
          const SizedBox(height: 16),
          TextField(
            controller: _amountController,
            keyboardType: TextInputType.number,
            enabled: !_submitting,
            decoration: const InputDecoration(
              hint: TrText('Valor (mínimo 10 MT)'),
              prefixIcon: Icon(Icons.payments_outlined),
              suffixText: 'MT',
            ),
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: 16),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            margin: const EdgeInsets.only(bottom: 16),
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(10),
            ),
            child: TrText(
              amount > 0 && amount < 10
                  ? 'Falta pouco: o depósito mínimo é de 10 MT.'
                  : 'Deposite a partir de 10 MT. A Paysuite cobra 3% de taxa e o saldo entra na carteira assim que o pagamento for aprovado.',
              style: const TextStyle(fontSize: 13),
            ),
          ),
          if (amount >= 10) ...[
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.surfaceVariant,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Column(
                children: [
                  _SummaryRow(label: 'Valor', value: formatMt(amount)),
                  _SummaryRow(
                    label: 'Taxa Paysuite (3%)',
                    value: Meticais(fee).formattedWithDecimals,
                    isNegative: true,
                  ),
                  const Divider(),
                  _SummaryRow(
                    label: 'Receberá na carteira',
                    value: Meticais(amount - fee).formattedWithDecimals,
                    isBold: true,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
          ],
          if (_error != null) ...[
            _ErrorBanner(message: _error!),
            const SizedBox(height: 16),
          ],
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: amount >= 10 && !_submitting
                  ? () => _submit(amount)
                  : null,
              child: _submitting
                  ? const SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const TrText('Depositar'),
            ),
          ),
          const SizedBox(height: 8),
          TrText(
            'Receberá um pedido de confirmação no seu telemóvel.',
            style: GoogleFonts.inter(fontSize: 12, color: AppColors.textHint),
          ),
        ],
      ),
    );
  }
}

class _WithdrawSheet extends ConsumerStatefulWidget {
  const _WithdrawSheet();

  @override
  ConsumerState<_WithdrawSheet> createState() => _WithdrawSheetState();
}

class _WithdrawSheetState extends ConsumerState<_WithdrawSheet> {
  final _amountController = TextEditingController();
  final _pin = TextEditingController();
  bool _submitting = false;
  String? _error;

  @override
  void dispose() {
    _amountController.dispose();
    _pin.dispose();
    super.dispose();
  }

  Future<void> _submit(double amount) async {
    setState(() {
      _submitting = true;
      _error = null;
    });

    try {
      final result = await ref
          .read(walletRepositoryProvider)
          .withdraw(amountCents: (amount * 100).round(), pin: _pin.text);

      if (!mounted) return;
      Navigator.of(context).pop(true);
      AppSnackbar.success(context, result.message);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = friendlyError(e);
        _submitting = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final amount = double.tryParse(_amountController.text.replaceAll(',', '.')) ?? 0;
    final balance = ref.watch(walletProvider).valueOrNull?.balance ?? 0;
    final overBalance = amount > balance;

    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      padding: EdgeInsets.only(
        left: 24,
        right: 24,
        top: 24,
        bottom: MediaQuery.of(context).viewInsets.bottom + 24,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.grey[300],
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          const SizedBox(height: 20),
          TrText(
            'Levantar para Mobile Money',
            style: GoogleFonts.plusJakartaSans(
              fontSize: 20,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: AppColors.success.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(8),
            ),
            child: const Row(
              children: [
                Icon(Icons.check_circle, color: AppColors.success, size: 16),
                SizedBox(width: 8),
                TrText(
                  'Sem taxas de levantamento!',
                  style: TextStyle(
                    color: AppColors.success,
                    fontWeight: FontWeight.w600,
                    fontSize: 13,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          TrText(
            'Saldo disponível: ${Meticais(balance).formatted}',
            style: GoogleFonts.inter(
              fontSize: 13,
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 20),
          const _AccountNumber(),
          const SizedBox(height: 16),
          TextField(
            controller: _amountController,
            keyboardType: TextInputType.number,
            enabled: !_submitting,
            decoration: const InputDecoration(
              hint: TrText('Valor (min 100 MT, max 50.000 MT/dia)'),
              prefixIcon: Icon(Icons.payments_outlined),
              suffixText: 'MT',
            ),
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _pin,
            obscureText: true,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(
              label: TrText('PIN de segurança (se definiu um)'),
            ),
          ),
          if (amount >= 100) ...[
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.surfaceVariant,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Column(
                children: [
                  _SummaryRow(
                    label: 'Valor a levantar',
                    value: '${amount.toStringAsFixed(0)} MT',
                  ),
                  _SummaryRow(label: 'Taxa', value: '0 MT (grátis!)'),
                  const Divider(),
                  _SummaryRow(
                    label: 'Receberá no telefone',
                    value: '${amount.toStringAsFixed(0)} MT',
                    isBold: true,
                  ),
                ],
              ),
            ),
          ],
          if (overBalance) ...[
            const SizedBox(height: 16),
            const _ErrorBanner(message: 'Saldo insuficiente'),
          ],
          if (_error != null) ...[
            const SizedBox(height: 16),
            _ErrorBanner(message: _error!),
          ],
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed:
                  amount >= 100 &&
                      amount <= 50000 &&
                      !overBalance &&
                      !_submitting
                  ? () => _submit(amount)
                  : null,
              child: _submitting
                  ? const SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const TrText('Levantar'),
            ),
          ),
        ],
      ),
    );
  }
}

class _ErrorBanner extends StatelessWidget {
  final String message;

  const _ErrorBanner({required this.message});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.red.shade50,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        children: [
          Icon(Icons.error_outline, color: Colors.red.shade700, size: 20),
          const SizedBox(width: 8),
          Expanded(
            child: TrText(
              message,
              style: TextStyle(color: Colors.red.shade700, fontSize: 13),
            ),
          ),
        ],
      ),
    );
  }
}

/// The mobile-money number of the account. It cannot be edited.
class _AccountNumber extends ConsumerWidget {
  const _AccountNumber();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final phone = ref.watch(authProvider).user?.phone ?? '';
    final operator = OperatorDetector.detect(phone);
    return InputDecorator(
      decoration: InputDecoration(
        label: TrText('Número da conta (${operator.shortName})'),
        prefixIcon: const Icon(Icons.phone_outlined),
      ),
      child: TrText(OperatorDetector.formatDisplay(phone)),
    );
  }
}

class _SummaryRow extends StatelessWidget {
  final String label;
  final String value;
  final bool isBold;
  final bool isNegative;

  const _SummaryRow({
    required this.label,
    required this.value,
    this.isBold = false,
    this.isNegative = false,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          TrText(
            label,
            style: TextStyle(
              fontSize: 13,
              fontWeight: isBold ? FontWeight.w600 : FontWeight.w400,
              color: AppColors.textSecondary,
            ),
          ),
          TrText(
            isNegative ? '-$value' : value,
            style: TextStyle(
              fontSize: 14,
              fontWeight: isBold ? FontWeight.w700 : FontWeight.w500,
              color: isNegative ? Colors.red : AppColors.textPrimary,
            ),
          ),
        ],
      ),
    );
  }
}
