import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../data/mock/mock_tracking.dart';
import '../models/delivery_tracking.dart';

final trackingProvider = Provider.family<DeliveryTracking?, String>((ref, orderId) {
  return mockTrackings[orderId];
});
