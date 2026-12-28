import 'package:banca_app/core/l10n/tr.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/chat/unread_messages.dart';
import '../providers/order_provider.dart';

class SellerShell extends ConsumerWidget {
  final Widget child;

  const SellerShell({super.key, required this.child});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final orders = ref.watch(sellerOrdersProvider).valueOrNull;
    final active = activeOrders(orders);
    final news = unreadFor(ref.watch(unreadMessagesProvider), orders);
    Widget badge(IconData icon) =>
        OrderCounterIcon(icon, active: active, unread: news);
    return Scaffold(
      body: child,
      bottomNavigationBar: NavigationBar(
        selectedIndex: _calculateSelectedIndex(context),
        onDestinationSelected: (index) => _onItemTapped(index, context),
        destinations: [
          NavigationDestination(
            icon: Icon(Icons.dashboard_outlined),
            selectedIcon: Icon(Icons.dashboard),
            label: tr(context, 'Início'),
          ),
          NavigationDestination(
            icon: Icon(Icons.inventory_2_outlined),
            selectedIcon: Icon(Icons.inventory_2),
            label: tr(context, 'Produtos'),
          ),
          NavigationDestination(
            icon: badge(Icons.receipt_long_outlined),
            selectedIcon: badge(Icons.receipt_long),
            label: tr(context, 'Pedidos'),
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline),
            selectedIcon: Icon(Icons.person),
            label: tr(context, 'Perfil'),
          ),
        ],
      ),
    );
  }

  int _calculateSelectedIndex(BuildContext context) {
    final location = GoRouterState.of(context).matchedLocation;
    if (location == '/seller') return 0;
    if (location == '/seller/products') return 1;
    if (location == '/seller/orders') return 2;
    if (location == '/seller/profile') return 3;
    return 0;
  }

  void _onItemTapped(int index, BuildContext context) {
    switch (index) {
      case 0:
        context.go('/seller');
        break;
      case 1:
        context.go('/seller/products');
        break;
      case 2:
        context.go('/seller/orders');
        break;
      case 3:
        context.go('/seller/profile');
        break;
      default:
        return;
    }
  }
}
