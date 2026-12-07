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

  factory TrackingEvent.fromJson(Map<String, dynamic> json) {
    return TrackingEvent(
      status: TrackingStatus.values.firstWhere((s) => s.name == json['status']),
      timestamp: DateTime.parse(json['timestamp'] as String),
      description: json['description'] as String,
      location: json['location'] as String?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'status': status.name,
      'timestamp': timestamp.toIso8601String(),
      'description': description,
      'location': location,
    };
  }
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

  factory DeliveryTracking.fromJson(Map<String, dynamic> json) {
    return DeliveryTracking(
      orderId: json['order_id'] as String,
      trackingCode: json['tracking_code'] as String,
      courierName: json['courier_name'] as String,
      courierPhone: json['courier_phone'] as String?,
      currentStatus: TrackingStatus.values.firstWhere(
        (s) => s.name == json['current_status'],
      ),
      events: (json['events'] as List)
          .map((e) => TrackingEvent.fromJson(e as Map<String, dynamic>))
          .toList(),
      estimatedDelivery: DateTime.parse(json['estimated_delivery'] as String),
      latitude: json['latitude'] != null
          ? (json['latitude'] as num).toDouble()
          : null,
      longitude: json['longitude'] != null
          ? (json['longitude'] as num).toDouble()
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'order_id': orderId,
      'tracking_code': trackingCode,
      'courier_name': courierName,
      'courier_phone': courierPhone,
      'current_status': currentStatus.name,
      'events': events.map((e) => e.toJson()).toList(),
      'estimated_delivery': estimatedDelivery.toIso8601String(),
      'latitude': latitude,
      'longitude': longitude,
    };
  }

  double get progressPercent {
    final statusIndex = TrackingStatus.values.indexOf(currentStatus);
    return (statusIndex + 1) / TrackingStatus.values.length;
  }
}
