import 'package:banca_app/core/l10n/tr.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../core/providers/order_provider.dart';
import '../../../core/providers/auth_provider.dart';
import '../../../core/models/order.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/price_tag.dart';

class SellerFinanceScreen extends ConsumerWidget {
  const SellerFinanceScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final userId = ref.watch(authProvider).user?.id;
    final ordersAsync = ref.watch(sellerOrdersRealtimeProvider);

    return Scaffold(
      appBar: AppBar(title: const TrText('Finanças')),
      body: ordersAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: TrText('Erro: $e')),
        data: (allOrders) {
          if (userId == null) return const Center(child: TrText('Inicie sessão para consultar as suas finanças.'));
          final orders = allOrders.where((order) => order.items.any((item) => item.sellerId == userId)).toList();
          final settledOrders = orders.where((order) =>
              order.status == OrderStatus.confirmed ||
              order.status == OrderStatus.preparing ||
              order.status == OrderStatus.inTransit ||
              order.status == OrderStatus.delivered).toList();
          final totalSales = settledOrders.fold<double>(
            0,
            (sum, order) => sum + order.totalAmount,
          );
          final commission = settledOrders.fold<double>(
            0,
            (sum, order) => sum + (order.commissionAmount ?? 0),
          );
          final balance = settledOrders.fold<double>(
            0,
            (sum, order) => sum + (order.sellerNetAmount ?? 0),
          );
          final hasFinancialData = settledOrders.every((order) =>
              order.commissionAmount != null && order.sellerNetAmount != null);
          final pendingOrders = orders.where((order) => order.status == OrderStatus.pending).toList();
          final pendingAmount = pendingOrders.fold<double>(0, (sum, order) => sum + order.totalAmount);

          return SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [AppColors.primary, AppColors.primaryDark],
                    ),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Column(
                    children: [
                      const TrText(
                        'Rendimento líquido registado',
                        style: TextStyle(fontSize: 14, color: Colors.white70),
                      ),
                      const SizedBox(height: 8),
                      TrText(
                        formatMt(balance),
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 32,
                          fontWeight: FontWeight.w800,
                          color: Colors.white,
                          letterSpacing: -0.5,
                        ),
                      ),
                      if (!hasFinancialData) ...[
                        const SizedBox(height: 8),
                        const TrText(
                          'Os valores líquidos ainda não estão disponíveis para todas as encomendas.',
                          textAlign: TextAlign.center,
                          style: TextStyle(fontSize: 11, color: Colors.white70),
                        ),
                      ],
                      const SizedBox(height: 16),
                      ElevatedButton(
                        onPressed: null,
                        /* onPressed: () {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: TrText(
                                'Levantamentos ainda não estão disponíveis.',
                              ),
                              backgroundColor: AppColors.primary,
                            ),
                          );
                        }, */
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.white,
                          foregroundColor: AppColors.primary,
                        ),
                        child: const TrText('Levantamentos indisponíveis'),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: _InfoCard(
                        label: 'Vendas pagas',
                        value: formatMt(totalSales),
                        icon: Icons.arrow_upward,
                        color: AppColors.success,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _InfoCard(
                        label: 'Comissões registadas',
                        value: formatMt(commission),
                        icon: Icons.percent,
                        color: AppColors.warning,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                _InfoCard(label: 'Pedidos por pagar', value: '${pendingOrders.length} · ${formatMt(pendingAmount)}', icon: Icons.hourglass_empty, color: AppColors.warning),
                const SizedBox(height: 24),
                TrText(
                  'Movimentos das Minhas Encomendas',
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 12),
                ...orders
                    .where((order) => order.status != OrderStatus.cancelled && (order.sellerNetAmount != null || order.commissionAmount != null))
                    .take(5)
                    .expand(
                      (order) => [
                        _TransactionItem(
                          title: 'Venda #${order.orderNumber}',
                          subtitle: order.items
                              .map((i) => i.productName)
                              .join(', '),
                          amount: order.sellerNetAmount == null ? 'Líquido n/d' : '+${formatMt(order.sellerNetAmount!)}',
                          date: _formatDate(order.createdAt),
                          isCredit: order.sellerNetAmount != null,
                        ),
                        _TransactionItem(
                          title: 'Comissão BANCA',
                          subtitle: 'Pedido #${order.orderNumber}',
                          amount: order.commissionAmount == null ? 'Comissão n/d' : '-${formatMt(order.commissionAmount!)}',
                          date: _formatDate(order.createdAt),
                          isCredit: false,
                        ),
                      ],
                    ),
              ],
            ),
          );
        },
      ),
    );
  }

  String _formatDate(DateTime date) {
    final now = DateTime.now();
    final diff = now.difference(date);
    if (diff.inDays == 0) return 'Hoje';
    if (diff.inDays == 1) return 'Ontem';
    return '${date.day.toString().padLeft(2, '0')} ${_monthName(date.month)}';
  }

  String _monthName(int month) {
    const months = [
      '',
      'Jan',
      'Fev',
      'Mar',
      'Abr',
      'Mai',
      'Jun',
      'Jul',
      'Ago',
      'Set',
      'Out',
      'Nov',
      'Dez',
    ];
    return months[month];
  }
}

class _InfoCard extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final Color color;

  const _InfoCard({
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        boxShadow: [
          BoxShadow(color: Colors.black.withValues(alpha: 0.04), blurRadius: 8),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: color, size: 22),
          const SizedBox(height: 8),
          TrText(
            value,
            style: GoogleFonts.plusJakartaSans(
              fontSize: 16,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 2),
          TrText(
            label,
            style: const TextStyle(
              fontSize: 12,
              color: AppColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}

class _TransactionItem extends StatelessWidget {
  final String title;
  final String subtitle;
  final String amount;
  final String date;
  final bool isCredit;

  const _TransactionItem({
    required this.title,
    required this.subtitle,
    required this.amount,
    required this.date,
    required this.isCredit,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(12),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.03),
              blurRadius: 6,
            ),
          ],
        ),
        child: Row(
          children: [
            CircleAvatar(
              radius: 18,
              backgroundColor: isCredit
                  ? AppColors.success.withValues(alpha: 0.1)
                  : AppColors.error.withValues(alpha: 0.1),
              child: Icon(
                isCredit ? Icons.arrow_downward : Icons.arrow_upward,
                size: 18,
                color: isCredit ? AppColors.success : AppColors.error,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  TrText(
                    title,
                    style: GoogleFonts.plusJakartaSans(
                      fontWeight: FontWeight.w600,
                      fontSize: 14,
                    ),
                  ),
                  TrText(
                    subtitle,
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.textHint,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                TrText(
                  amount,
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    color: isCredit ? AppColors.success : AppColors.error,
                  ),
                ),
                TrText(
                  date,
                  style: const TextStyle(
                    fontSize: 11,
                    color: AppColors.textHint,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
