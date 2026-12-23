import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../l10n/tr.dart';
import '../providers/notification_provider.dart';

/// The bell with the number of unread notifications, support replies included.
class NotificationBell extends ConsumerWidget {
  const NotificationBell({super.key, this.color});
  final Color? color;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final unread = ref.watch(unreadCountProvider).valueOrNull ?? 0;
    return IconButton(
      tooltip: tr(context, 'Notificações'),
      onPressed: () => context.push('/notifications'),
      icon: Badge(
        label: Text('$unread'),
        isLabelVisible: unread > 0,
        child: Icon(Icons.notifications_outlined, color: color),
      ),
    );
  }
}
