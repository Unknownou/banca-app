enum TrackingStatus {
  orderPlaced('Pedido Realizado'),
  confirmed('Confirmado pelo Vendedor'),
  preparing('Em Preparação'),
  pickedUp('Recolhido pelo Estafeta'),
  inTransit('Em Trânsito'),
  nearYou('Perto de Si'),
  delivered('Entregue');

  final String label;
  const TrackingStatus(this.label);
}

class TrackingEvent {
  final TrackingStatus status;
  final DateTime timestamp;
  final String description;
  final String? location;

  const TrackingEvent({
    required this.status,
    required this.timestamp,
    required this.description,
    this.location,
  });
}

class DeliveryTracking {
  final String orderId;
  final String trackingCode;
  final String courierName;
  final String? courierPhone;
  final TrackingStatus currentStatus;
  final List<TrackingEvent> events;
  final DateTime estimatedDelivery;
  final double? latitude;
  final double? longitude;

  const DeliveryTracking({
    required this.orderId,
    required this.trackingCode,
    required this.courierName,
    this.courierPhone,
    required this.currentStatus,
    required this.events,
    required this.estimatedDelivery,
    this.latitude,
    this.longitude,
  });

  double get progressPercent {
    final statusIndex = TrackingStatus.values.indexOf(currentStatus);
    return (statusIndex + 1) / TrackingStatus.values.length;
  }
}
