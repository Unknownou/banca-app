import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../core/models/order.dart';
import '../../../core/providers/admin_provider.dart';
import '../../../core/theme/app_colors.dart';
import '../../../data/mock/mock_categories.dart';

class AdminReportsScreen extends ConsumerWidget {
  const AdminReportsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final statsAsync = ref.watch(adminStatsProvider);
    final ordersAsync = ref.watch(allOrdersProvider);
    final productsAsync = ref.watch(allProductsProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Relatórios'),
        automaticallyImplyLeading: false,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Resumo da Plataforma',
              style: GoogleFonts.plusJakartaSans(
                fontSize: 18,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 16),
            statsAsync.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (e, _) => Center(child: Text('Erro: $e')),
              data: (stats) => Column(
                children: [
                  _ReportCard(
                    title: 'Volume de Vendas',
                    value: '${stats.totalRevenue.toStringAsFixed(0)} MT',
                    icon: Icons.trending_up,
                    isPositive: true,
                  ),
                  _ReportCard(
                    title: 'Comissões Cobradas',
                    value: '${stats.totalCommissions.toStringAsFixed(0)} MT',
                    icon: Icons.percent,
                    isPositive: true,
                  ),
                  _ReportCard(
                    title: 'Pedidos Entregues',
                    value: '${stats.deliveredOrders} de ${stats.totalOrders}',
                    icon: Icons.check_circle_outline,
                    isPositive: stats.deliveredOrders > 0,
                  ),
                  _ReportCard(
                    title: 'Pedidos Pendentes',
                    value: '${stats.pendingOrders}',
                    icon: Icons.pending,
                    isPositive: false,
                  ),
                  _ReportCard(
                    title: 'Taxa de Conversão',
                    value: '${stats.conversionRate.toStringAsFixed(1)}%',
                    icon: Icons.shopping_cart,
                    isPositive: stats.conversionRate > 0,
                  ),
                  _ReportCard(
                    title: 'Produtos Activos',
                    value: '${stats.activeProducts} de ${stats.totalProducts}',
                    icon: Icons.inventory_2,
                    isPositive: true,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            Text(
              'Pedidos por Status',
              style: GoogleFonts.plusJakartaSans(
                fontSize: 18,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 12),
            ordersAsync.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (e, _) => Center(child: Text('Erro: $e')),
              data: (orders) {
                final statusCounts = <OrderStatus, int>{};
                for (final o in orders) {
                  statusCounts[o.status] = (statusCounts[o.status] ?? 0) + 1;
                }
                return Column(
                  children: OrderStatus.values.map((status) {
                    final count = statusCounts[status] ?? 0;
                    final percentage = orders.isNotEmpty
                        ? count / orders.length
                        : 0.0;
                    return _StatusBar(
                      label: status.label,
                      count: count,
                      percentage: percentage,
                    );
                  }).toList(),
                );
              },
            ),
            const SizedBox(height: 24),
            Text(
              'Produtos por Categoria',
              style: GoogleFonts.plusJakartaSans(
                fontSize: 18,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 12),
            productsAsync.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (e, _) => Center(child: Text('Erro: $e')),
              data: (products) {
                final categoryCounts = <String, int>{};
                for (final p in products) {
                  final catName =
                      mockCategories
                          .where((c) => c.id == p.categoryId)
                          .map((c) => c.name)
                          .firstOrNull ??
                      'Outro';
                  categoryCounts[catName] = (categoryCounts[catName] ?? 0) + 1;
                }
                final sorted = categoryCounts.entries.toList()
                  ..sort((a, b) => b.value.compareTo(a.value));
                final total = products.length;

                return Column(
                  children: sorted.map((entry) {
                    final percentage = total > 0 ? entry.value / total : 0.0;
                    return _CategoryReport(
                      name: entry.key,
                      percentage: percentage,
                      count: '${entry.value} produtos',
                    );
                  }).toList(),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _ReportCard extends StatelessWidget {
  final String title;
  final String value;
  final IconData icon;
  final bool isPositive;

  const _ReportCard({
    required this.title,
    required this.value,
    required this.icon,
    required this.isPositive,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        boxShadow: [
          BoxShadow(color: Colors.black.withValues(alpha: 0.03), blurRadius: 6),
        ],
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 20,
            backgroundColor: AppColors.primarySurface,
            child: Icon(icon, color: AppColors.primary, size: 20),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: GoogleFonts.inter(
                    fontSize: 13,
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  value,
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
          Icon(
            isPositive ? Icons.arrow_upward : Icons.arrow_downward,
            color: isPositive ? AppColors.success : AppColors.warning,
            size: 20,
          ),
        ],
      ),
    );
  }
}

class _StatusBar extends StatelessWidget {
  final String label;
  final int count;
  final double percentage;

  const _StatusBar({
    required this.label,
    required this.count,
    required this.percentage,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                label,
                style: GoogleFonts.inter(
                  fontWeight: FontWeight.w500,
                  fontSize: 13,
                ),
              ),
              Text(
                '$count',
                style: GoogleFonts.plusJakartaSans(
                  fontWeight: FontWeight.w600,
                  color: AppColors.primary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: percentage,
              backgroundColor: AppColors.surfaceVariant,
              color: AppColors.primary,
              minHeight: 8,
            ),
          ),
        ],
      ),
    );
  }
}

class _CategoryReport extends StatelessWidget {
  final String name;
  final double percentage;
  final String count;

  const _CategoryReport({
    required this.name,
    required this.percentage,
    required this.count,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(name, style: GoogleFonts.inter(fontWeight: FontWeight.w500)),
              Text(
                count,
                style: GoogleFonts.plusJakartaSans(
                  fontWeight: FontWeight.w600,
                  color: AppColors.primary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: percentage,
              backgroundColor: AppColors.surfaceVariant,
              color: AppColors.primary,
              minHeight: 8,
            ),
          ),
        ],
      ),
    );
  }
}
