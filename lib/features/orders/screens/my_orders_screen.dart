import 'package:banca_app/core/l10n/tr.dart';
import 'package:flutter/material.dart';
import 'package:banca_app/core/widgets/error_state.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/models/order.dart';
import '../../../core/providers/order_provider.dart';
import '../../../core/theme/app_colors.dart';
import '../../chat/unread_messages.dart';
import '../../../core/theme/design_tokens.dart';
import '../../../core/widgets/status_chip.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/shimmer_loading.dart';

class MyOrdersScreen extends ConsumerWidget {
  const MyOrdersScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ordersAsync = ref.watch(buyerOrdersProvider);

    return DefaultTabController(
      length: 3,
      child: Scaffold(
        appBar: AppBar(
          title: const TrText('Meus Pedidos'),
          bottom: const TabBar(
            labelPadding: EdgeInsets.symmetric(horizontal: 8),
            tabs: [
              Tab(child: TrText('Em andamento')),
              Tab(child: TrText('Concluídos')),
              Tab(child: TrText('Cancelados')),
            ],
          ),
        ),
        body: ordersAsync.when(
          loading: () => const ListShimmer(),
          error: (e, _) => ErrorState(
            error: e,
            onRetry: () => ref.invalidate(buyerOrdersProvider),
          ),
          data: (orders) => TabBarView(
            children: [
              _OrderList(
                orders: orders
                    .where(
                      (o) =>
                          o.status != OrderStatus.delivered &&
                          o.status != OrderStatus.cancelled,
                    )
                    .toList(),
                emptyIcon: Icons.local_shipping_outlined,
                emptyTitle: 'Sem pedidos em andamento',
                emptySubtitle: 'Os seus pedidos activos\naparecerão aqui',
              ),
              _OrderList(
                orders: orders
                    .where((o) => o.status == OrderStatus.delivered)
                    .toList(),
                emptyIcon: Icons.check_circle_outline,
                emptyTitle: 'Sem pedidos concluídos',
                emptySubtitle: 'Quando um pedido for entregue\naparecerá aqui',
              ),
              _OrderList(
                orders: orders
                    .where((o) => o.status == OrderStatus.cancelled)
                    .toList(),
                emptyIcon: Icons.cancel_outlined,
                emptyTitle: 'Sem pedidos cancelados',
                emptySubtitle: 'Esperamos que nunca precise\nde cancelar!',
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _OrderList extends StatelessWidget {
  final List<Order> orders;
  final IconData emptyIcon;
  final String emptyTitle;
  final String emptySubtitle;

  const _OrderList({
    required this.orders,
    required this.emptyIcon,
    required this.emptyTitle,
    required this.emptySubtitle,
  });

  @override
  Widget build(BuildContext context) {
    if (orders.isEmpty) {
      return EmptyState(
        icon: emptyIcon,
        title: emptyTitle,
        subtitle: emptySubtitle,
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.all(16),
      itemCount: orders.length,
      separatorBuilder: (_, __) => const SizedBox(height: 12),
      itemBuilder: (context, index) {
        final order = orders[index];
        return GestureDetector(
          onTap: () => context.push('/order/${order.id}'),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 300),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(16),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.04),
                  blurRadius: 8,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    TrText('#${order.orderNumber}', style: AppText.subtitle),
                    StatusChip(
                      label: order.status.label,
                      tone: _tone(order.status),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.md),
                ...order.items.map(
                  (item) => Padding(
                    padding: const EdgeInsets.only(bottom: 4),
                    child: TrText(
                      '${item.quantity}x ${item.productName}',
                      style: AppText.bodyMuted,
                    ),
                  ),
                ),
                const Divider(height: 20),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    TrText(order.formattedGrandTotal, style: AppText.price),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        UnreadChip(order.id),
                        Icon(Icons.chevron_right, color: AppColors.textHint),
                      ],
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  StatusTone _tone(OrderStatus status) {
    switch (status) {
      case OrderStatus.pending:
        return StatusTone.warning;
      case OrderStatus.confirmed:
      case OrderStatus.preparing:
      case OrderStatus.inTransit:
        return StatusTone.info;
      case OrderStatus.delivered:
        return StatusTone.success;
      case OrderStatus.cancelled:
        return StatusTone.error;
    }
  }
}
