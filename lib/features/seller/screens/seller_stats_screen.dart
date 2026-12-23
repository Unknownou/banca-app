import 'package:banca_app/core/l10n/tr.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../core/models/order.dart';
import '../../../core/providers/order_provider.dart';
import '../../../core/providers/auth_provider.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/price_tag.dart';

class SellerStatsScreen extends ConsumerWidget {
  const SellerStatsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final userId = ref.watch(authProvider).user?.id;
    final ordersAsync = ref.watch(sellerOrdersRealtimeProvider);

    return Scaffold(
      appBar: AppBar(title: const TrText('Estatísticas')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ordersAsync.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (e, _) => Center(child: TrText('Erro: $e')),
              data: (allOrders) {
                if (userId == null) return const Center(child: TrText('Inicie sessão para consultar as suas estatísticas.'));
                final orders = allOrders.where((order) => order.items.any((item) => item.sellerId == userId)).toList();
                final settledOrders = orders.where((order) =>
                    order.status == OrderStatus.confirmed ||
                    order.status == OrderStatus.preparing ||
                    order.status == OrderStatus.inTransit ||
                    order.status == OrderStatus.delivered).toList();
                final totalRevenue = settledOrders.fold<double>(
                  0,
                  (sum, order) => sum + order.totalAmount,
                );
                final totalOrders = orders.where((order) => order.status != OrderStatus.cancelled).length;
                final deliveredOrders = orders
                    .where((order) => order.status == OrderStatus.delivered)
                    .length;
                final soldUnits = settledOrders.expand((order) => order.items).where((item) => item.sellerId == userId).fold<int>(0, (sum, item) => sum + item.quantity);
                final customers = settledOrders.map((order) => order.buyerId).where((id) => id.isNotEmpty).toSet().length;

                return Column(
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: _KpiCard(
                            label: 'Vendas Total',
                            value: formatMt(totalRevenue),
                            icon: Icons.monetization_on_outlined,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _KpiCard(
                            label: 'Pedidos',
                            value: '$totalOrders',
                            icon: Icons.shopping_bag_outlined,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: _KpiCard(
                            label: 'Clientes',
                            value: '$customers',
                            icon: Icons.check_circle_outline,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _KpiCard(
                            label: 'Unidades vendidas',
                            value: '$soldUnits',
                            icon: Icons.inventory_2_outlined,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 24),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: TrText(
                        'Estado dos Meus Pedidos',
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Container(
                      height: 200,
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        borderRadius: BorderRadius.circular(16),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.04),
                            blurRadius: 8,
                          ),
                        ],
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                        children: [
                          _Bar(
                            height: _barHeight(
                              orders,
                              OrderStatus.pending,
                              totalOrders,
                            ),
                            label: 'Pendente',
                            count: orders
                                .where((o) => o.status == OrderStatus.pending)
                                .length,
                          ),
                          _Bar(
                            height: _barHeight(
                              orders,
                              OrderStatus.confirmed,
                              totalOrders,
                            ),
                            label: 'Confirmado',
                            count: orders
                                .where((o) => o.status == OrderStatus.confirmed)
                                .length,
                          ),
                          _Bar(
                            height: _barHeight(
                              orders,
                              OrderStatus.preparing,
                              totalOrders,
                            ),
                            label: 'Preparação',
                            count: orders
                                .where((o) => o.status == OrderStatus.preparing)
                                .length,
                          ),
                          _Bar(
                            height: _barHeight(
                              orders,
                              OrderStatus.inTransit,
                              totalOrders,
                            ),
                            label: 'Enviado',
                            count: orders
                                .where((o) => o.status == OrderStatus.inTransit)
                                .length,
                          ),
                          _Bar(
                            height: _barHeight(
                              orders,
                              OrderStatus.delivered,
                              totalOrders,
                            ),
                            label: 'Entregue',
                            count: orders
                                .where((o) => o.status == OrderStatus.delivered)
                                .length,
                          ),
                        ],
                      ),
                    ),
                  ],
                );
              },
            ),
            const SizedBox(height: 24),
            TrText(
              'Os Meus Produtos Mais Vendidos',
              style: GoogleFonts.plusJakartaSans(
                fontSize: 16,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 12),
            ordersAsync.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (e, _) => Center(child: TrText('Erro: $e')),
              data: (allOrders) {
                final orders = allOrders.where((order) => order.items.any((item) => item.sellerId == userId)).toList();
                final sellerId = userId;
                final byProduct =
                    <String, ({String name, int units, double revenue})>{};
                for (final order in orders) {
                  if (order.status == OrderStatus.cancelled) continue;
                  for (final item in order.items) {
                    if (item.sellerId != sellerId) continue;
                    final prev = byProduct[item.productId];
                    byProduct[item.productId] = (
                      name: item.productName,
                      units: (prev?.units ?? 0) + item.quantity,
                      revenue: (prev?.revenue ?? 0) + item.totalPrice,
                    );
                  }
                }
                final topProducts = byProduct.values.toList()
                  ..sort((a, b) => b.revenue.compareTo(a.revenue));

                if (topProducts.isEmpty) {
                  return const Center(
                    child: TrText(
                      'Ainda sem vendas',
                      style: TextStyle(color: AppColors.textHint),
                    ),
                  );
                }

                return Column(
                  children: List.generate(
                    topProducts.length < 3 ? topProducts.length : 3,
                    (i) => _TopProduct(
                      rank: i + 1,
                      name: topProducts[i].name,
                      sales: topProducts[i].units,
                      revenue: formatMt(topProducts[i].revenue),
                    ),
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  double _barHeight(List<Order> orders, OrderStatus status, int total) {
    if (total == 0) return 0.1;
    final count = orders.where((o) => o.status == status).length;
    return count / total;
  }
}

class _KpiCard extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;

  const _KpiCard({
    required this.label,
    required this.value,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(color: Colors.black.withValues(alpha: 0.04), blurRadius: 8),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: AppColors.primary, size: 24),
          const SizedBox(height: 10),
          TrText(
            value,
            style: GoogleFonts.plusJakartaSans(
              fontSize: 20,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 4),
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

class _Bar extends StatelessWidget {
  final double height;
  final String label;
  final int count;

  const _Bar({required this.height, required this.label, required this.count});

  @override
  Widget build(BuildContext context) {
    final barHeight = height > 0 ? height : 0.05;
    return Column(
      mainAxisAlignment: MainAxisAlignment.end,
      children: [
        TrText(
          '$count',
          style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 4),
        Container(
          width: 28,
          height: 120 * barHeight,
          decoration: BoxDecoration(
            color: AppColors.primary.withValues(alpha: 0.7 + (barHeight * 0.3)),
            borderRadius: BorderRadius.circular(6),
          ),
        ),
        const SizedBox(height: 6),
        TrText(
          label,
          style: const TextStyle(fontSize: 9, color: AppColors.textHint),
        ),
      ],
    );
  }
}

class _TopProduct extends StatelessWidget {
  final int rank;
  final String name;
  final int sales;
  final String revenue;

  const _TopProduct({
    required this.rank,
    required this.name,
    required this.sales,
    required this.revenue,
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
              radius: 16,
              backgroundColor: AppColors.primarySurface,
              child: TrText(
                '$rank',
                style: const TextStyle(
                  fontWeight: FontWeight.w700,
                  color: AppColors.primary,
                  fontSize: 14,
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  TrText(
                    name,
                    style: GoogleFonts.plusJakartaSans(
                      fontWeight: FontWeight.w600,
                      fontSize: 14,
                    ),
                  ),
                  TrText(
                    sales == 1 ? '1 vendido' : '$sales vendidos',
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.textHint,
                    ),
                  ),
                ],
              ),
            ),
            TrText(
              revenue,
              style: GoogleFonts.plusJakartaSans(
                fontWeight: FontWeight.w700,
                color: AppColors.primary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
