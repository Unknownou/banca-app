import '../../core/models/delivery_tracking.dart';

final mockTrackings = <String, DeliveryTracking>{
  'ord1': DeliveryTracking(
    orderId: 'ord1',
    trackingCode: 'MZ-2026-7891',
    courierName: 'João Estafeta',
    courierPhone: '+258 84 123 4567',
    currentStatus: TrackingStatus.inTransit,
    estimatedDelivery: DateTime.now().add(const Duration(days: 1)),
    latitude: -25.9692,
    longitude: 32.5732,
    events: [
      TrackingEvent(
        status: TrackingStatus.orderPlaced,
        timestamp: DateTime.now().subtract(const Duration(days: 3)),
        description: 'Pedido realizado com sucesso',
        location: 'Maputo',
      ),
      TrackingEvent(
        status: TrackingStatus.confirmed,
        timestamp: DateTime.now().subtract(const Duration(days: 3, hours: 2)),
        description: 'Vendedor confirmou o pedido',
        location: 'Maputo',
      ),
      TrackingEvent(
        status: TrackingStatus.preparing,
        timestamp: DateTime.now().subtract(const Duration(days: 2)),
        description: 'Encomenda em preparação no armazém',
        location: 'Armazém Central, Maputo',
      ),
      TrackingEvent(
        status: TrackingStatus.pickedUp,
        timestamp: DateTime.now().subtract(const Duration(days: 1)),
        description: 'Encomenda recolhida pelo estafeta',
        location: 'Armazém Central, Maputo',
      ),
      TrackingEvent(
        status: TrackingStatus.inTransit,
        timestamp: DateTime.now().subtract(const Duration(hours: 6)),
        description: 'Encomenda a caminho do destino',
        location: 'Av. Eduardo Mondlane, Maputo',
      ),
    ],
  ),
  'ord2': DeliveryTracking(
    orderId: 'ord2',
    trackingCode: 'MZ-2026-4521',
    courierName: 'Miguel Transporte',
    currentStatus: TrackingStatus.delivered,
    estimatedDelivery: DateTime.now().subtract(const Duration(days: 1)),
    events: [
      TrackingEvent(
        status: TrackingStatus.orderPlaced,
        timestamp: DateTime.now().subtract(const Duration(days: 5)),
        description: 'Pedido realizado',
        location: 'Maputo',
      ),
      TrackingEvent(
        status: TrackingStatus.confirmed,
        timestamp: DateTime.now().subtract(const Duration(days: 5)),
        description: 'Confirmado pelo vendedor',
      ),
      TrackingEvent(
        status: TrackingStatus.preparing,
        timestamp: DateTime.now().subtract(const Duration(days: 4)),
        description: 'Em preparação',
      ),
      TrackingEvent(
        status: TrackingStatus.pickedUp,
        timestamp: DateTime.now().subtract(const Duration(days: 3)),
        description: 'Recolhido',
      ),
      TrackingEvent(
        status: TrackingStatus.inTransit,
        timestamp: DateTime.now().subtract(const Duration(days: 2)),
        description: 'Em trânsito',
      ),
      TrackingEvent(
        status: TrackingStatus.nearYou,
        timestamp: DateTime.now().subtract(const Duration(days: 1, hours: 3)),
        description: 'Estafeta na sua zona',
        location: 'Polana, Maputo',
      ),
      TrackingEvent(
        status: TrackingStatus.delivered,
        timestamp: DateTime.now().subtract(const Duration(days: 1)),
        description: 'Entregue com sucesso',
        location: 'Rua da Resistência, 45, Maputo',
      ),
    ],
  ),
};
