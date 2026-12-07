import '../../core/models/delivery_tracking.dart';

abstract class TrackingRepository {
  Future<DeliveryTracking?> getByOrderId(String orderId);
}
