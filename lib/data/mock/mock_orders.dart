import '../../core/models/order.dart';

final List<Order> mockOrders = [
  Order(
    id: 'o1',
    orderNumber: 'BANCA12345',
    items: const [
      OrderItem(
        productId: '2',
        productName: 'Mala Feminina Elegante',
        productImageUrl: 'https://picsum.photos/seed/bag1/400/400',
        price: 1999,
        quantity: 1,
        sellerName: 'Moda Maputo',
      ),
    ],
    totalAmount: 1999,
    status: OrderStatus.inTransit,
    deliveryAddress: 'Av. Eduardo Mondlane, 1234, Maputo',
    paymentMethod: 'M-Pesa',
    createdAt: DateTime(2026, 10, 18),
    statusHistory: [
      OrderStatusUpdate(
        status: OrderStatus.confirmed,
        timestamp: DateTime(2026, 10, 18, 10, 24),
      ),
      OrderStatusUpdate(
        status: OrderStatus.preparing,
        timestamp: DateTime(2026, 10, 18, 12, 30),
      ),
      OrderStatusUpdate(
        status: OrderStatus.inTransit,
        timestamp: DateTime(2026, 10, 18, 16, 20),
        description: 'A caminho da sua cidade',
      ),
    ],
    estimatedDeliveryDaysMin: 2,
    estimatedDeliveryDaysMax: 5,
  ),
  Order(
    id: 'o2',
    orderNumber: 'BANCA12300',
    items: const [
      OrderItem(
        productId: '1',
        productName: 'Ténis Esportivos Unissexo',
        productImageUrl: 'https://picsum.photos/seed/shoe1/400/400',
        price: 1499,
        quantity: 2,
        sellerName: 'Loja Oficial Banca',
      ),
    ],
    totalAmount: 2998,
    status: OrderStatus.delivered,
    deliveryAddress: 'Rua da Resistência, 456, Beira',
    paymentMethod: 'e-Mola',
    createdAt: DateTime(2026, 10, 10),
    statusHistory: [
      OrderStatusUpdate(
        status: OrderStatus.confirmed,
        timestamp: DateTime(2026, 10, 10, 9, 0),
      ),
      OrderStatusUpdate(
        status: OrderStatus.preparing,
        timestamp: DateTime(2026, 10, 10, 11, 0),
      ),
      OrderStatusUpdate(
        status: OrderStatus.inTransit,
        timestamp: DateTime(2026, 10, 11, 8, 0),
      ),
      OrderStatusUpdate(
        status: OrderStatus.delivered,
        timestamp: DateTime(2026, 10, 13, 14, 30),
      ),
    ],
  ),
];
