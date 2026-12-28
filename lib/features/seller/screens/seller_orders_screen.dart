import '../../../core/errors/friendly_error.dart';

import 'package:banca_app/core/l10n/tr.dart';
import 'package:flutter/material.dart';
import 'package:banca_app/core/widgets/error_state.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../core/models/order.dart';
import '../../../core/providers/order_provider.dart';
import '../../../core/theme/app_colors.dart';
import '../../chat/unread_messages.dart';

class SellerOrdersScreen extends ConsumerWidget {
  const SellerOrdersScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ordersAsync = ref.watch(sellerOrdersProvider);

    return ordersAsync.when(
      loading: () => Scaffold(
        appBar: AppBar(title: const TrText('Pedidos Recebidos')),
        body: const Center(child: CircularProgressIndicator()),
      ),
      error: (e, _) => Scaffold(
        appBar: AppBar(title: const TrText('Pedidos Recebidos')),
        body: ErrorState(
          error: e,
          onRetry: () => ref.invalidate(sellerOrdersProvider),
        ),
      ),
      data: (orders) {
        final pending = orders
            .where(
              (o) =>
                  o.status == OrderStatus.pending ||
                  o.status == OrderStatus.confirmed,
            )
            .toList();
        final preparing = orders
            .where((o) => o.status == OrderStatus.preparing)
            .toList();
        final shipped = orders
            .where((o) => o.status == OrderStatus.inTransit)
            .toList();
        final done = orders
            .where((o) => o.status == OrderStatus.delivered)
            .toList();

        return DefaultTabController(
          length: 4,
          child: Scaffold(
            appBar: AppBar(
              title: const TrText('Pedidos Recebidos'),
              bottom: TabBar(
                isScrollable: true,
                tabs: [
                  Tab(child: TrText('Novos (${pending.length})')),
                  Tab(child: TrText('Preparação (${preparing.length})')),
                  Tab(child: TrText('Enviados (${shipped.length})')),
                  Tab(child: TrText('Concluídos (${done.length})')),
                ],
              ),
            ),
            body: TabBarView(
              children: [
                _OrdersList(orders: pending, ref: ref),
                _OrdersList(orders: preparing, ref: ref),
                _OrdersList(orders: shipped, ref: ref),
                _OrdersList(orders: done, ref: ref),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _OrdersList extends StatelessWidget {
  final List<Order> orders;
  final WidgetRef ref;

  const _OrdersList({required this.orders, required this.ref});

  String _timeAgo(DateTime date) {
    final diff = DateTime.now().difference(date);
    if (diff.inMinutes < 60) return 'Há ${diff.inMinutes} min';
    if (diff.inHours < 24) return 'Há ${diff.inHours}h';
    if (diff.inDays < 7) return 'Há ${diff.inDays} dias';
    return '${date.day}/${date.month}/${date.year}';
  }

  @override
  Widget build(BuildContext context) {
    if (orders.isEmpty) {
      return Center(
        child: TrText(
          'Nenhum pedido',
          style: TextStyle(color: AppColors.textHint),
        ),
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.all(16),
      itemCount: orders.length,
      separatorBuilder: (_, __) => const SizedBox(height: 10),
      itemBuilder: (context, index) {
        final order = orders[index];
        return Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(14),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.04),
                blurRadius: 8,
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  TrText(
                    '#${order.orderNumber}',
                    style: GoogleFonts.plusJakartaSans(
                      fontWeight: FontWeight.w700,
                      fontSize: 14,
                    ),
                  ),
                  UnreadChip(order.id),
                  TrText(
                    _timeAgo(order.createdAt),
                    style: TextStyle(fontSize: 12, color: AppColors.textHint),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              TrText(
                'Comprador: ${order.buyerName.isEmpty ? order.buyerId : order.buyerName}',
                style: const TextStyle(fontSize: 14),
              ),
              const SizedBox(height: 4),
              ...order.items.map(
                (item) => Padding(
                  padding: const EdgeInsets.only(bottom: 2),
                  child: TrText(
                    '${item.productName} × ${item.quantity}',
                    style: TextStyle(
                      fontSize: 13,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ),
              ),
              const Divider(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  TrText(
                    order.formattedGrandTotal,
                    style: GoogleFonts.plusJakartaSans(
                      fontWeight: FontWeight.w700,
                      color: AppColors.primary,
                    ),
                  ),
                  _buildActionButton(context, order),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildActionButton(BuildContext context, Order order) {
    switch (order.status) {
      case OrderStatus.pending:
        return const TrText(
          'Aguarda pagamento',
          style: TextStyle(fontSize: 12),
        );
      case OrderStatus.confirmed:
      case OrderStatus.preparing:
        return Wrap(
          spacing: 8,
          children: [
            TextButton(
              onPressed: () => _updateStatus(
                context,
                order.id,
                OrderStatus.cancelled,
                'Cancelado',
              ),
              child: const TrText('Cancelar'),
            ),
            ElevatedButton(
              onPressed: () => context.push('/order/${order.id}'),
              child: const TrText('Entregar / ver código'),
            ),
          ],
        );
      case OrderStatus.inTransit:
        return TextButton(
          onPressed: () => context.push('/order/${order.id}'),
          child: const TrText('Acompanhar'),
        );
      case OrderStatus.delivered:
        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          decoration: BoxDecoration(
            color: AppColors.success.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(8),
          ),
          child: const TrText(
            'Concluído',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: AppColors.success,
            ),
          ),
        );
      case OrderStatus.cancelled:
        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          decoration: BoxDecoration(
            color: AppColors.error.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(8),
          ),
          child: const TrText(
            'Cancelado',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: AppColors.error,
            ),
          ),
        );
    }
  }

  Future<void> _updateStatus(
    BuildContext context,
    String orderId,
    OrderStatus status,
    String description,
  ) async {
    try {
      final actions = ref.read(orderActionsProvider);
      await actions.updateOrderStatus(
        orderId,
        status,
        description: description,
      );
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: TrText('Pedido actualizado: ${status.label}'),
            backgroundColor: AppColors.success,
          ),
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: TrText(friendlyError(e)),
            backgroundColor: AppColors.error,
          ),
        );
      }
    }
  }
}
