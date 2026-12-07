import '../../core/models/notification.dart';

abstract class NotificationRepository {
  Future<List<AppNotification>> getAll();
  Future<int> getUnreadCount();
  Future<void> markRead(String id);
  Future<void> markAllRead();
  void addNotification(AppNotification notification);
}
