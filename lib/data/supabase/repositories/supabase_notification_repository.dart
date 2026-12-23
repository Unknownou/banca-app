import '../../../core/models/notification.dart';
import '../../../core/network/api_client.dart';
import '../../repositories/notification_repository.dart';

/// The inbox written by the database; row-level security limits it to the user.
class SupabaseNotificationRepository implements NotificationRepository {
  String? get _userId => ApiClient.auth.currentUser?.id;

  @override
  Future<List<AppNotification>> getAll() async {
    final id = _userId;
    if (id == null) return [];
    final data = await ApiClient.client
        .from('notifications')
        .select()
        .eq('user_id', id)
        .order('created_at', ascending: false)
        .limit(100);
    return data.map(AppNotification.fromJson).toList();
  }

  @override
  Future<int> getUnreadCount() async =>
      (await getAll()).where((n) => !n.isRead).length;

  @override
  Future<void> markRead(String id) async {
    await ApiClient.client
        .from('notifications')
        .update({'is_read': true})
        .eq('id', id);
  }

  @override
  Future<void> markAllRead() async {
    final id = _userId;
    if (id == null) return;
    await ApiClient.client
        .from('notifications')
        .update({'is_read': true})
        .eq('user_id', id);
  }

  // notifications are created by the server only
  @override
  void addNotification(AppNotification notification) {}
}
