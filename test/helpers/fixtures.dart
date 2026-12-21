import 'package:banca_app/core/models/order.dart';
import 'package:banca_app/core/models/product.dart';
import 'package:banca_app/core/models/user.dart';
import 'package:banca_app/data/repositories/order_repository.dart';

Product makeProduct({
  String id = 'p1',
  double price = 100,
  int stock = 10,
  bool isActive = true,
  String sellerId = 's1',
  String sellerName = 'Loja 1',
}) {
  return Product(
    id: id,
    name: 'Produto $id',
    description: 'Descrição',
    price: price,
    imageUrls: const ['https://example.com/img.png'],
    categoryId: 'c1',
    sellerId: sellerId,
    sellerName: sellerName,
    stock: stock,
    createdAt: DateTime(2026, 1, 1),
    isActive: isActive,
  );
}

User makeUser({
  String id = 'u1',
  bool isSeller = false,
  bool isAdmin = false,
}) {
  return User(
    id: id,
    name: 'Utilizador $id',
    email: '$id@banca.mz',
    phone: '840000000',
    province: 'Maputo',
    isSeller: isSeller,
    isAdmin: isAdmin,
    createdAt: DateTime(2026, 1, 1),
  );
}

class FakeOrderRepository implements OrderRepository {
  final List<Order> orders = [];
  int _counter = 0;

  @override
  Future<List<Order>> getAll() async => List.of(orders);

  @override
  Future<List<Order>> getByBuyer(String buyerId) async =>
      orders.where((o) => o.buyerId == buyerId).toList();

  @override
  Future<List<Order>> getBySeller(String sellerId) async => orders
      .where((o) => o.items.any((i) => i.sellerId == sellerId))
      .toList();

  @override
  Future<Order?> getById(String id) async {
    for (final o in orders) {
      if (o.id == id) return o;
    }
    return null;
  }

  @override
  Future<Order> create({
    required String buyerId,
    String buyerName = '',
    required List<OrderItem> items,
    required double totalAmount,
    double deliveryFee = 250,
    double discountAmount = 0,
    required String deliveryAddress,
    required String paymentMethod,
  }) async {
    _counter++;
    final order = Order(
      id: 'o$_counter',
      orderNumber: 'BANCA$_counter',
      buyerId: buyerId,
      buyerName: buyerName,
      items: items,
      totalAmount: totalAmount,
      deliveryFee: deliveryFee,
      discountAmount: discountAmount,
      status: OrderStatus.pending,
      deliveryAddress: deliveryAddress,
      paymentMethod: paymentMethod,
      createdAt: DateTime(2026, 1, 1),
    );
    orders.add(order);
    return order;
  }

  @override
  Future<Order> updateStatus(
    String orderId,
    OrderStatus newStatus, {
    String? description,
  }) async {
    final index = orders.indexWhere((o) => o.id == orderId);
    final updated = orders[index].copyWith(status: newStatus);
    orders[index] = updated;
    return updated;
  }
}
