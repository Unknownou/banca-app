import 'dart:async';
import 'dart:convert';

import 'package:banca_app/core/l10n/tr.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/config/env_config.dart';
import '../../core/models/order.dart';
import '../../core/network/api_client.dart';
import '../../core/providers/auth_provider.dart';
import '../../core/theme/app_colors.dart';

/// The latest order messages the signed-in user may read, kept live.
final orderMessagesProvider = StreamProvider<List<Map<String, dynamic>>>((ref) {
  final me = ref.watch(authProvider.select((a) => a.user?.id));
  if (me == null || EnvConfig.current.useMockData) {
    return Stream.value(const []);
  }
  return ApiClient.client
      .from('order_message')
      .stream(primaryKey: ['id'])
      .order('created_at')
      .limit(300);
});

/// When each order's conversation was last read on this device; null while
/// loading, so no counter flashes before the answer is known.
class ChatReadNotifier extends StateNotifier<Map<String, String>?> {
  ChatReadNotifier(this.userId) : super(null) {
    unawaited(_load());
  }

  final String userId;
  String get _key => 'chat_read_$userId';

  Future<void> _load() async {
    var saved = <String, String>{};
    try {
      final prefs = await SharedPreferences.getInstance();
      saved = Map<String, String>.from(
        jsonDecode(prefs.getString(_key) ?? '{}') as Map,
      );
    } catch (_) {
      // unreadable storage: everything counts as new
    }
    if (mounted) state = {...saved, ...?state};
  }

  /// [at] is the time of the newest message seen, taken from the server.
  Future<void> markRead(String purchaseId, String at) async {
    final before = state?[purchaseId];
    if (before != null && !_after(at, before)) return;
    state = {...?state, purchaseId: at};
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_key, jsonEncode(state));
    } catch (_) {
      // the counter stays cleared until the app restarts
    }
  }
}

bool _after(String a, String b) => DateTime.parse(a).isAfter(DateTime.parse(b));

final chatReadProvider =
    StateNotifierProvider<ChatReadNotifier, Map<String, String>?>(
      (ref) => ChatReadNotifier(
        ref.watch(authProvider.select((a) => a.user?.id)) ?? '',
      ),
    );

/// Unread messages per order id.
Map<String, int> countUnread(
  List<Map<String, dynamic>> messages,
  Map<String, String> read,
  String me,
) {
  final counts = <String, int>{};
  for (final m in messages) {
    if (m['sender_id'] == me) continue;
    final order = '${m['purchase_id']}';
    final seen = read[order];
    if (seen != null && !_after('${m['created_at']}', seen)) continue;
    counts[order] = (counts[order] ?? 0) + 1;
  }
  return counts;
}

final unreadMessagesProvider = Provider<Map<String, int>>((ref) {
  final read = ref.watch(chatReadProvider);
  if (read == null) return const {};
  return countUnread(
    ref.watch(orderMessagesProvider).valueOrNull ?? const [],
    read,
    ref.watch(authProvider.select((a) => a.user?.id)) ?? '',
  );
});

/// Unread messages across [orders]. Staff can read every conversation, so
/// totals only count the user's own orders.
int unreadFor(Map<String, int> unread, List<Order>? orders) =>
    (orders ?? const []).fold(0, (sum, o) => sum + (unread[o.id] ?? 0));

/// Orders that are paid and not yet finished.
int activeOrders(List<Order>? orders) => (orders ?? const [])
    .where(
      (o) =>
          o.status == OrderStatus.confirmed ||
          o.status == OrderStatus.preparing ||
          o.status == OrderStatus.inTransit,
    )
    .length;

/// An icon with the number of active orders, plus a red dot on the other side
/// while one of them has a message not yet read.
class OrderCounterIcon extends StatelessWidget {
  const OrderCounterIcon(
    this.icon, {
    super.key,
    required this.active,
    required this.unread,
    this.color,
  });
  final IconData icon;
  final int active;
  final int unread;
  final Color? color;

  @override
  Widget build(BuildContext context) => Badge(
    isLabelVisible: unread > 0,
    alignment: AlignmentDirectional.topStart,
    child: Badge(
      isLabelVisible: active > 0,
      backgroundColor: AppColors.primary,
      label: Text('$active'),
      child: Icon(icon, color: color),
    ),
  );
}

/// The counter shown on an order; tapping it opens the conversation.
class UnreadChip extends ConsumerWidget {
  const UnreadChip(this.orderId, {super.key});
  final String orderId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final count = ref.watch(unreadMessagesProvider)[orderId] ?? 0;
    if (count == 0) return const SizedBox.shrink();
    return IconButton(
      tooltip: tr(context, 'Conversa da encomenda'),
      onPressed: () => context.push('/order-chat/$orderId'),
      icon: Badge(
        label: Text('$count'),
        child: const Icon(Icons.forum_outlined),
      ),
    );
  }
}
