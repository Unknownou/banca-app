import 'package:supabase_flutter/supabase_flutter.dart' show CountOption;

import '../../../core/models/notification.dart';
import '../../../core/network/api_client.dart';
import '../../repositories/notification_repository.dart';

/// The inbox written by the database; every operation is scoped to the
/// authenticated user. RLS must enforce the same rule on the server.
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
  Future<int> getUnreadCount() async {
    final id = _userId;
    if (id == null) return 0;
    // Counted by the server, without downloading rows. `not is true` also
    // counts a null is_read, which the model treats as unread.
    return ApiClient.client
        .from('notifications')
        .count(CountOption.exact)
        .eq('user_id', id)
        .not('is_read', 'is', true);
  }

  @override
  Future<void> markRead(String notificationId) async {
    final userId = _userId;
    if (userId == null) return;
    // Never update by notification id alone: a guessed id must not let one
    // account mark another account's notification as read.
    await ApiClient.client
        .from('notifications')
        .update({'is_read': true})
        .eq('id', notificationId)
        .eq('user_id', userId);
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

  // Notifications are created by trusted server-side workflows only.
  @override
  void addNotification(AppNotification notification) {}
}
