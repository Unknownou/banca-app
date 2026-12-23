import '../../core/models/order.dart';

final List<Order> mockOrders = [
  Order(
    id: 'o1',
    orderNumber: 'BANCA12345',
    buyerName: 'Comprador Demo',
    items: const [
      OrderItem(
        productId: '2',
        productName: 'Mala Feminina Elegante',
        productImageUrl:
            'https://placehold.co/400x400/FCE7F3/9D174D/png?text=Mala+1',
        price: 1999,
        quantity: 1,
        sellerName: 'Moda Maputo',
        sellerId: 's2',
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
    buyerName: 'Comprador Demo',
    items: const [
      OrderItem(
        productId: '1',
        productName: 'Ténis Esportivos Unissexo',
        productImageUrl:
            'https://placehold.co/400x400/DBEAFE/1E3A8A/png?text=T%C3%A9nis+1',
        price: 1499,
        quantity: 2,
        sellerName: 'Loja do João',
        sellerId: 's1',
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
  Order(
    id: 'o3',
    orderNumber: 'BANCA12350',
    buyerName: 'Comprador Demo',
    items: const [
      OrderItem(
        productId: '4',
        productName: 'Fones Bluetooth Sem Fio',
        productImageUrl:
            'https://placehold.co/400x400/DCFCE7/166534/png?text=Fones',
        price: 2499,
        quantity: 1,
        sellerName: 'Loja do João',
        sellerId: 's1',
      ),
      OrderItem(
        productId: '6',
        productName: 'Creme Hidratante Corporal',
        productImageUrl:
            'https://placehold.co/400x400/FFE4E6/9F1239/png?text=Creme',
        price: 599,
        quantity: 3,
        sellerName: 'Loja do João',
        sellerId: 's1',
      ),
    ],
    totalAmount: 4296,
    status: OrderStatus.pending,
    deliveryAddress: 'Av. 25 de Setembro, 789, Maputo',
    paymentMethod: 'M-Pesa',
    createdAt: DateTime(2026, 12, 5),
    statusHistory: [
      OrderStatusUpdate(
        status: OrderStatus.pending,
        timestamp: DateTime(2026, 12, 5, 9, 15),
        description: 'Pedido recebido',
      ),
    ],
  ),
  Order(
    id: 'o4',
    orderNumber: 'BANCA12351',
    buyerName: 'Comprador Demo',
    items: const [
      OrderItem(
        productId: '1',
        productName: 'Ténis Esportivos Unissexo',
        productImageUrl:
            'https://placehold.co/400x400/DBEAFE/1E3A8A/png?text=T%C3%A9nis+1',
        price: 1499,
        quantity: 1,
        sellerName: 'Loja do João',
        sellerId: 's1',
      ),
    ],
    totalAmount: 1499,
    status: OrderStatus.preparing,
    deliveryAddress: 'Rua do Bagamoyo, 321, Maputo',
    paymentMethod: 'e-Mola',
    createdAt: DateTime(2026, 12, 4),
    statusHistory: [
      OrderStatusUpdate(
        status: OrderStatus.pending,
        timestamp: DateTime(2026, 12, 4, 14, 0),
      ),
      OrderStatusUpdate(
        status: OrderStatus.confirmed,
        timestamp: DateTime(2026, 12, 4, 14, 30),
      ),
      OrderStatusUpdate(
        status: OrderStatus.preparing,
        timestamp: DateTime(2026, 12, 4, 16, 0),
        description: 'Produto em preparação',
      ),
    ],
  ),
];
