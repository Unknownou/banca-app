import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/di/repositories_module.dart';
import '../../data/mock/mock_admin.dart';
import '../models/order.dart';
import '../models/product.dart';

final allOrdersProvider = FutureProvider<List<Order>>((ref) {
  final repo = ref.watch(orderRepositoryProvider);
  return repo.getAll();
});

final allProductsProvider = FutureProvider<List<Product>>((ref) {
  final repo = ref.watch(productRepositoryProvider);
  return repo.getAll();
});

class AdminStatsData {
  final int totalUsers;
  final int totalSellers;
  final int totalProducts;
  final int activeProducts;
  final int totalOrders;
  final double totalRevenue;
  final double totalCommissions;
  final int pendingOrders;
  final int deliveredOrders;
  final double conversionRate;

  const AdminStatsData({
    required this.totalUsers,
    required this.totalSellers,
    required this.totalProducts,
    required this.activeProducts,
    required this.totalOrders,
    required this.totalRevenue,
    required this.totalCommissions,
    required this.pendingOrders,
    required this.deliveredOrders,
    required this.conversionRate,
  });
}

final adminStatsProvider = FutureProvider<AdminStatsData>((ref) async {
  final orders = await ref.watch(allOrdersProvider.future);
  final products = await ref.watch(allProductsProvider.future);

  final totalRevenue = orders.fold<double>(0, (s, o) => s + o.totalAmount);
  final commissions = totalRevenue * 0.15;
  final pendingOrders = orders
      .where((o) => o.status == OrderStatus.pending)
      .length;
  final deliveredOrders = orders
      .where((o) => o.status == OrderStatus.delivered)
      .length;
  final conversionRate = orders.isNotEmpty
      ? (deliveredOrders / orders.length) * 100
      : 0;
  final activeProducts = products.where((p) => p.isActive).length;
  final sellerIds = products.map((p) => p.sellerId).toSet();

  return AdminStatsData(
    totalUsers: mockAdminUsers.length + 8,
    totalSellers: sellerIds.length + mockAdminSellers.length,
    totalProducts: products.length,
    activeProducts: activeProducts,
    totalOrders: orders.length,
    totalRevenue: totalRevenue,
    totalCommissions: commissions,
    pendingOrders: pendingOrders,
    deliveredOrders: deliveredOrders,
    conversionRate: conversionRate.toDouble(),
  );
});

final adminUsersProvider =
    StateNotifierProvider<AdminUsersNotifier, List<Map<String, String>>>((ref) {
      return AdminUsersNotifier();
    });

class AdminUsersNotifier extends StateNotifier<List<Map<String, String>>> {
  AdminUsersNotifier()
    : super(List.from(mockAdminUsers.map((u) => Map<String, String>.from(u))));

  void toggleUserStatus(int index) {
    final updated = List<Map<String, String>>.from(state);
    final user = Map<String, String>.from(updated[index]);
    user['status'] = user['status'] == 'active' ? 'suspended' : 'active';
    updated[index] = user;
    state = updated;
  }
}

final adminSellersProvider =
    StateNotifierProvider<AdminSellersNotifier, List<Map<String, String>>>((
      ref,
    ) {
      return AdminSellersNotifier();
    });

class AdminSellersNotifier extends StateNotifier<List<Map<String, String>>> {
  AdminSellersNotifier()
    : super(
        List.from(mockAdminSellers.map((s) => Map<String, String>.from(s))),
      );

  void approveSeller(int index) {
    final updated = List<Map<String, String>>.from(state);
    final seller = Map<String, String>.from(updated[index]);
    seller['status'] = 'verified';
    updated[index] = seller;
    state = updated;
  }

  void rejectSeller(int index) {
    final updated = List<Map<String, String>>.from(state);
    updated.removeAt(index);
    state = updated;
  }
}
