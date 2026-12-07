import '../../../core/models/notification.dart';
import '../../repositories/notification_repository.dart';

class MockNotificationRepository implements NotificationRepository {
  final List<AppNotification> _notifications = [
    AppNotification(
      id: 'n1',
      title: 'Pedido Confirmado',
      body: 'O seu pedido #BNC-2026-0042 foi confirmado pelo vendedor.',
      type: NotificationType.order,
      createdAt: DateTime.now().subtract(const Duration(hours: 1)),
      routeTo: '/order/ord1',
    ),
    AppNotification(
      id: 'n2',
      title: 'Promoção Especial',
      body:
          'Use o código BANCA10 e ganhe 10% de desconto na sua próxima compra!',
      type: NotificationType.promo,
      createdAt: DateTime.now().subtract(const Duration(hours: 5)),
      routeTo: '/coupons',
    ),
    AppNotification(
      id: 'n3',
      title: 'Entrega a Caminho',
      body: 'O estafeta está a caminho com o seu pedido. Código: MZ-2026-7891',
      type: NotificationType.delivery,
      createdAt: DateTime.now().subtract(const Duration(hours: 12)),
      routeTo: '/tracking/ord1',
    ),
    AppNotification(
      id: 'n4',
      title: 'Nova Mensagem',
      body: 'TechMoz respondeu à sua pergunta sobre o Smartphone Galaxy.',
      type: NotificationType.chat,
      createdAt: DateTime.now().subtract(const Duration(days: 1)),
      isRead: true,
      routeTo: '/chat/chat1',
    ),
    AppNotification(
      id: 'n5',
      title: 'Pontos Ganhos!',
      body: 'Ganhou 350 pontos com a sua última compra. Total: 1.250 pontos.',
      type: NotificationType.loyalty,
      createdAt: DateTime.now().subtract(const Duration(days: 2)),
      isRead: true,
      routeTo: '/loyalty',
    ),
    AppNotification(
      id: 'n6',
      title: 'Avaliação Respondida',
      body: 'O vendedor respondeu à sua avaliação do produto.',
      type: NotificationType.review,
      createdAt: DateTime.now().subtract(const Duration(days: 3)),
      isRead: true,
    ),
    AppNotification(
      id: 'n7',
      title: 'Até 40% de desconto!',
      body: 'Electrónica em promoção este fim de semana. Não perca!',
      type: NotificationType.promo,
      createdAt: DateTime.now().subtract(const Duration(days: 4)),
      isRead: true,
    ),
    AppNotification(
      id: 'n8',
      title: 'Bem-vindo ao BANCA!',
      body: 'Explore milhares de produtos de vendedores moçambicanos.',
      type: NotificationType.system,
      createdAt: DateTime.now().subtract(const Duration(days: 7)),
      isRead: true,
    ),
  ];

  @override
  Future<List<AppNotification>> getAll() async {
    await Future.delayed(const Duration(milliseconds: 200));
    final list = List<AppNotification>.from(_notifications);
    list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return list;
  }

  @override
  Future<int> getUnreadCount() async {
    return _notifications.where((n) => !n.isRead).length;
  }

  @override
  Future<void> markRead(String id) async {
    await Future.delayed(const Duration(milliseconds: 100));
    final index = _notifications.indexWhere((n) => n.id == id);
    if (index >= 0) {
      _notifications[index] = _notifications[index].copyWith(isRead: true);
    }
  }

  @override
  Future<void> markAllRead() async {
    await Future.delayed(const Duration(milliseconds: 200));
    for (var i = 0; i < _notifications.length; i++) {
      _notifications[i] = _notifications[i].copyWith(isRead: true);
    }
  }

  @override
  void addNotification(AppNotification notification) {
    _notifications.insert(0, notification);
  }
}
