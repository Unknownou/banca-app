import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/di/repositories_module.dart';
import '../models/notification.dart';
import 'auth_provider.dart';

final notificationsProvider = FutureProvider<List<AppNotification>>((ref) {
  // Depende de quem está autenticado: sem isto, quem entrava a seguir via as
  // notificações da conta anterior até chegar um evento novo.
  ref.watch(currentUserIdProvider);
  final repo = ref.watch(notificationRepositoryProvider);
  return repo.getAll();
});

final unreadCountProvider = FutureProvider<int>((ref) {
  ref.watch(currentUserIdProvider);
  final repo = ref.watch(notificationRepositoryProvider);
  return repo.getUnreadCount();
});

class NotificationActions {
  final Ref ref;

  NotificationActions(this.ref);

  Future<void> markRead(String id) async {
    final repo = ref.read(notificationRepositoryProvider);
    await repo.markRead(id);
    ref.invalidate(notificationsProvider);
    ref.invalidate(unreadCountProvider);
  }

  Future<void> markAllRead() async {
    final repo = ref.read(notificationRepositoryProvider);
    await repo.markAllRead();
    ref.invalidate(notificationsProvider);
    ref.invalidate(unreadCountProvider);
  }
}

final notificationActionsProvider = Provider((ref) => NotificationActions(ref));
