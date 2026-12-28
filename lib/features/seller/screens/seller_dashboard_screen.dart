import '../../../core/widgets/notification_bell.dart';

import 'dart:async';

import 'package:banca_app/core/l10n/tr.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../core/providers/auth_provider.dart';
import '../../../core/providers/order_provider.dart';
import '../../../core/providers/product_provider.dart';
import '../../../core/providers/store_provider.dart';
import '../../../core/models/order.dart';
import '../../../core/theme/app_colors.dart';
import '../../chat/unread_messages.dart';
import '../../../core/widgets/price_tag.dart';

class SellerDashboardScreen extends ConsumerStatefulWidget {
  const SellerDashboardScreen({super.key});

  @override
  ConsumerState<SellerDashboardScreen> createState() =>
      _SellerDashboardScreenState();
}

class _SellerDashboardScreenState extends ConsumerState<SellerDashboardScreen> {
  Timer? _poll;

  // a new order must show even when the live connection misses it
  @override
  void initState() {
    super.initState();
    _poll = Timer.periodic(
      const Duration(seconds: 30),
      (_) => ref.invalidate(sellerOrdersProvider),
    );
  }

  @override
  void dispose() {
    _poll?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(authProvider).user;
    final productsAsync = ref.watch(mySellerProductsProvider);
    final ordersAsync = ref.watch(sellerOrdersProvider);
    final storeName =
        productsAsync.valueOrNull?.firstOrNull?.sellerName ??
        'Loja do ${user?.name.split(' ').first ?? 'Vendedor'}';

    return Scaffold(
      appBar: AppBar(
        title: const TrText('A Minha Banca'),
        automaticallyImplyLeading: false,
        actions: [
          const NotificationBell(),
          IconButton(
            onPressed: () => context.push('/seller/settings'),
            icon: const Icon(Icons.settings_outlined),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () => ref.refresh(sellerOrdersProvider.future),
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // paid orders the seller still has to see through
              ...() {
                final active = (ordersAsync.valueOrNull ?? const <Order>[])
                    .where(
                      (o) =>
                          o.status == OrderStatus.confirmed ||
                          o.status == OrderStatus.preparing ||
                          o.status == OrderStatus.inTransit,
                    )
                    .length;
                final news = unreadFor(
                  ref.watch(unreadMessagesProvider),
                  ordersAsync.valueOrNull,
                );
                if (active == 0 && news == 0) return const <Widget>[];
                return <Widget>[
                  Card(
                    color: AppColors.primarySurface,
                    margin: const EdgeInsets.only(bottom: 12),
                    child: ListTile(
                      leading: OrderCounterIcon(
                        Icons.shopping_bag_outlined,
                        active: active,
                        unread: news,
                        color: AppColors.primary,
                      ),
                      title: const TrText(
                        'Pedidos activos',
                        style: TextStyle(fontWeight: FontWeight.w800),
                      ),
                      subtitle: TrText(
                        news > 0
                            ? 'Tem mensagens novas'
                            : 'Toque para ver e entregar',
                      ),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () => context.push('/seller/orders'),
                    ),
                  ),
                ];
              }(),
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [AppColors.primary, AppColors.primaryDark],
                  ),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const CircleAvatar(
                          radius: 24,
                          backgroundColor: Colors.white24,
                          child: Icon(Icons.store, color: Colors.white),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                storeName,
                                style: GoogleFonts.plusJakartaSans(
                                  fontSize: 19,
                                  fontWeight: FontWeight.w800,
                                  color: Colors.white,
                                  letterSpacing: -0.2,
                                ),
                              ),
                              const SellerVerifiedBadge(),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),
                    ordersAsync.when(
                      loading: () => const Center(
                        child: CircularProgressIndicator(color: Colors.white),
                      ),
                      error: (_, __) => const SizedBox.shrink(),
                      data: (orders) {
                        final sales = orders.where((o) => o.isSale).toList();
                        final totalRevenue = sales.fold<double>(
                          0,
                          (sum, o) => sum + o.totalAmount,
                        );
                        final pendingOrders = orders
                            .where(
                              (o) =>
                                  o.status == OrderStatus.pending ||
                                  o.status == OrderStatus.confirmed,
                            )
                            .length;
                        return Row(
                          children: [
                            Expanded(
                              child: _StatCard(
                                label: 'Total Vendas',
                                value: formatMt(totalRevenue),
                                subtitle: '${sales.length} pedidos',
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: _StatCard(
                                label: 'Novos Pedidos',
                                value: '$pendingOrders',
                                subtitle: 'Aguardam acção',
                              ),
                            ),
                          ],
                        );
                      },
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              productsAsync.when(
                loading: () => const SizedBox.shrink(),
                error: (_, __) => const SizedBox.shrink(),
                data: (products) {
                  final active = products.where((p) => p.isActive).length;
                  final inactive = products.length - active;
                  return Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppColors.primarySurface,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.inventory_2_outlined,
                          color: AppColors.primary,
                          size: 18,
                        ),
                        const SizedBox(width: 8),
                        TrText(
                          '$active produtos activos${inactive > 0 ? ' · $inactive inactivos' : ''}',
                          style: const TextStyle(
                            fontSize: 13,
                            color: AppColors.primary,
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
              productsAsync.when(
                loading: () => const SizedBox.shrink(),
                error: (_, __) => const SizedBox.shrink(),
                data: (products) {
                  final lowStock = products
                      .where((p) => p.isActive && p.stock <= 5)
                      .toList();
                  if (lowStock.isEmpty) return const SizedBox.shrink();
                  return Padding(
                    padding: const EdgeInsets.only(top: 12),
                    child: Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: AppColors.warning.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: AppColors.warning.withValues(alpha: 0.3),
                        ),
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.warning_amber_rounded,
                            color: AppColors.warning,
                            size: 20,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: TrText(
                              '${lowStock.length} produto${lowStock.length > 1 ? 's' : ''} com stock baixo',
                              style: const TextStyle(
                                fontSize: 13,
                                color: AppColors.warning,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                          GestureDetector(
                            onTap: () => context.push('/seller/products'),
                            child: const TrText(
                              'Ver',
                              style: TextStyle(
                                fontSize: 13,
                                color: AppColors.warning,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
              const SizedBox(height: 24),
              TrText(
                'Gerir',
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 12),
              GridView.count(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                crossAxisCount: 3,
                crossAxisSpacing: 12,
                mainAxisSpacing: 12,
                childAspectRatio: 1,
                children: [
                  _MenuTile(
                    icon: Icons.inventory_2_outlined,
                    label: 'Produtos',
                    onTap: () => context.push('/seller/products'),
                  ),
                  _MenuTile(
                    icon: Icons.receipt_long_outlined,
                    label: 'Pedidos',
                    onTap: () => context.push('/seller/orders'),
                  ),
                  _MenuTile(
                    icon: Icons.bar_chart_outlined,
                    label: 'Estatísticas',
                    onTap: () => context.push('/seller/stats'),
                  ),
                  _MenuTile(
                    icon: Icons.account_balance_wallet_outlined,
                    label: 'Finanças',
                    onTap: () => context.push('/seller/finance'),
                  ),
                  _MenuTile(
                    icon: Icons.local_offer_outlined,
                    label: 'Promoções',
                    onTap: () => context.push('/seller/promotions'),
                  ),
                  _MenuTile(
                    icon: Icons.campaign_outlined,
                    label: 'Promover a minha loja ou produto',
                    onTap: () => context.push('/seller/advertising'),
                  ),
                  _MenuTile(
                    icon: Icons.chat_bubble_outline,
                    label: 'Mensagens',
                    onTap: () => context.push('/chats'),
                  ),
                  _MenuTile(
                    icon: Icons.settings_outlined,
                    label: 'Editar Perfil',
                    onTap: () => context.push('/seller/settings'),
                  ),
                  _MenuTile(
                    icon: Icons.assignment_return_outlined,
                    label: 'Devoluções',
                    onTap: () => context.push('/seller/returns'),
                  ),
                ],
              ),
              const SizedBox(height: 24),
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: AppColors.secondary.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.trending_up,
                      color: AppColors.secondary,
                      size: 32,
                    ),
                    SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          TrText(
                            'Cresça connosco!',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                              color: AppColors.secondary,
                            ),
                          ),
                          SizedBox(height: 4),
                          TrText(
                            'Use promoções para atrair mais clientes',
                            style: TextStyle(
                              fontSize: 13,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Shown only once the seller's own store has been verified.
class SellerVerifiedBadge extends ConsumerWidget {
  const SellerVerifiedBadge({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final verified = ref.watch(mySellerVerifiedProvider).valueOrNull ?? false;
    if (!verified) return const SizedBox.shrink();
    return const Padding(
      padding: EdgeInsets.only(top: 2),
      child: Row(
        children: [
          Icon(Icons.verified, size: 14, color: Colors.white70),
          SizedBox(width: 4),
          TrText(
            'Vendedor Verificado',
            style: TextStyle(fontSize: 12, color: Colors.white70),
          ),
        ],
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  final String label;
  final String value;
  final String subtitle;

  const _StatCard({
    required this.label,
    required this.value,
    required this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TrText(
            label,
            style: const TextStyle(fontSize: 12, color: Colors.white70),
          ),
          const SizedBox(height: 6),
          TrText(
            value,
            style: const TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w700,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 4),
          TrText(
            subtitle,
            style: const TextStyle(fontSize: 12, color: Colors.white70),
          ),
        ],
      ),
    );
  }
}

class _MenuTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  const _MenuTile({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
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
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 28, color: AppColors.primary),
            const SizedBox(height: 8),
            TrText(
              label,
              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}
