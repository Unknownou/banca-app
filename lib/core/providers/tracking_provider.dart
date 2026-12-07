import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/di/repositories_module.dart';
import '../models/delivery_tracking.dart';

final trackingProvider = FutureProvider.family<DeliveryTracking?, String>((
  ref,
  orderId,
) {
  final repo = ref.watch(trackingRepositoryProvider);
  return repo.getByOrderId(orderId);
});
