import '../../../core/models/delivery_tracking.dart';
import '../../repositories/tracking_repository.dart';
import '../mock_tracking.dart';

class MockTrackingRepository implements TrackingRepository {
  @override
  Future<DeliveryTracking?> getByOrderId(String orderId) async {
    await Future.delayed(const Duration(milliseconds: 200));
    return mockTrackings[orderId];
  }
}
