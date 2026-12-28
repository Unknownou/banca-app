import '../../features/home/widgets/banner_slot.dart';

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../features/coupons/data/coupons_api.dart';
import '../../features/logistics/logistics_api.dart';
import '../../features/seller/screens/seller_advertising_screen.dart';
import '../config/env_config.dart';
import '../network/api_client.dart';
import '../notifications/alert_sound.dart';
import '../providers/auth_provider.dart';
import '../providers/notification_provider.dart';
import '../providers/order_provider.dart';
import '../providers/product_provider.dart';
import '../providers/review_provider.dart';
import '../providers/store_provider.dart';
import '../providers/wallet_provider.dart';

/// Limits how often coming back to the app reloads everything.
class ResumeReload {
  static const interval = Duration(seconds: 30);

  /// Reloaded on every resume: the user may be back from the payment page a
  /// few seconds after the last full reload and must see the deposit.
  static const always = ['wallets', 'wallet_transactions'];

  DateTime? _last;

  /// The tables to reload, out of [all], for a resume happening at [now].
  List<String> tables(List<String> all, DateTime now) {
    final last = _last;
    // abs(): a clock set backwards must not block reloads until it catches up
    if (last != null && now.difference(last).abs() < interval) return always;
    _last = now;
    return all;
  }
}

/// The pop-up prints a row's text, so it must only ever show the reader's own.
bool isOwnNotification(Map<String, dynamic> row, String? userId) =>
    userId != null && row['user_id'] == userId;

/// Keeps every screen current without pull-to-refresh: listens for database
/// changes the signed-in user may see and reloads the affected data.
class LiveUpdates extends ConsumerStatefulWidget {
  final Widget child;
  final GlobalKey<ScaffoldMessengerState> messenger;

  const LiveUpdates({super.key, required this.child, required this.messenger});

  @override
  ConsumerState<LiveUpdates> createState() => _LiveUpdatesState();
}

class _LiveUpdatesState extends ConsumerState<LiveUpdates>
    with WidgetsBindingObserver {
  RealtimeChannel? _channel;
  final _pending = <String>{};
  Timer? _debounce;
  final _resume = ResumeReload();

  static const _tables = [
    'profile',
    'seller_kyc',
    'notifications',
    'banners',
    'campaigns',
    'purchase',
    'wallets',
    'wallet_transactions',
    'product',
    'seller_profile',
    'ad_requests',
    'coupons',
    'promotions',
    'reviews',
    'delivery_job',
    'courier',
  ];

  bool get _enabled => !EnvConfig.current.useMockData;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    if (_enabled) _subscribe();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _debounce?.cancel();
    final channel = _channel;
    if (channel != null) ApiClient.client.removeChannel(channel);
    super.dispose();
  }

  // changes may have been missed while the app was in the background
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (_enabled && state == AppLifecycleState.resumed) {
      _pending.addAll(_resume.tables(_tables, DateTime.now()));
      _schedule();
    }
  }

  void _subscribe() {
    try {
      _listen();
    } catch (e) {
      // no backend (tests, offline start): screens still work without it
      debugPrint('Tempo real indisponível: $e');
    }
  }

  void _listen() {
    final old = _channel;
    if (old != null) ApiClient.client.removeChannel(old);
    final channel = ApiClient.client.channel(
      'live-${DateTime.now().millisecondsSinceEpoch}',
    );
    final userId = ApiClient.auth.currentUser?.id;
    for (final table in _tables) {
      // Some accounts may read more rows than their own (staff, for one), so
      // the inbox is filtered here as well as by the database.
      final inbox = table == 'notifications';
      if (inbox && userId == null) continue;
      channel.onPostgresChanges(
        event: PostgresChangeEvent.all,
        schema: 'public',
        table: table,
        filter: inbox
            ? PostgresChangeFilter(
                type: PostgresChangeFilterType.eq,
                column: 'user_id',
                value: userId!,
              )
            : null,
        callback: (change) {
          if (table == 'notifications' &&
              change.eventType == PostgresChangeEvent.insert) {
            _announce(change.newRecord);
          }
          _pending.add(table);
          _schedule();
        },
      );
    }
    channel.subscribe();
    _channel = channel;
  }

  void _announce(Map<String, dynamic> row) {
    if (!isOwnNotification(row, ApiClient.auth.currentUser?.id)) return;
    // in the background the push notification already rings
    final state = WidgetsBinding.instance.lifecycleState;
    if (state == null || state == AppLifecycleState.resumed) playAlertSound();
    widget.messenger.currentState?.showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        content: Text('${row['title']}\n${row['body']}'),
      ),
    );
  }

  void _schedule() {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 400), _apply);
  }

  void _apply() {
    if (!mounted) return;
    final changed = Set.of(_pending);
    _pending.clear();
    bool has(List<String> tables) => tables.any(changed.contains);

    if (has(['delivery_job', 'purchase', 'notifications', 'courier'])) {
      ref.invalidate(trackingProvider);
      ref.invalidate(courierJobsProvider);
      ref.invalidate(myCourierProvider);
    }
    if (has(['profile', 'seller_kyc', 'seller_profile'])) {
      // the router moves the user when an application is decided
      ref.read(authProvider.notifier).restore();
      ref.invalidate(storesProvider);
      ref.invalidate(mySellerVerifiedProvider);
    }
    if (has(['notifications'])) {
      ref.invalidate(notificationsProvider);
      ref.invalidate(unreadCountProvider);
    }
    if (has(['purchase'])) {
      ref.invalidate(buyerOrdersProvider);
      ref.invalidate(sellerOrdersProvider);
      ref.invalidate(orderDetailProvider);
    }
    if (has(['wallets', 'wallet_transactions'])) {
      ref.invalidate(walletProvider);
      ref.invalidate(walletTransactionsProvider);
    }
    if (has(['product', 'reviews'])) {
      ref.invalidate(productsProvider);
      ref.invalidate(productDetailProvider);
      ref.invalidate(mySellerProductsProvider);
    }
    if (has(['reviews'])) {
      ref.invalidate(productReviewsProvider);
      ref.invalidate(reviewSummaryProvider);
    }
    if (has(['banners', 'campaigns'])) ref.invalidate(bannersProvider);
    if (has(['ad_requests'])) ref.invalidate(myAdRequestsProvider);
    if (has(['coupons', 'promotions'])) {
      ref.invalidate(openCouponsProvider);
      ref.invalidate(myStoreCouponsProvider);
      ref.invalidate(myPromotionsProvider);
    }
  }

  @override
  Widget build(BuildContext context) {
    // a different account needs a subscription with its own permissions
    ref.listen(authProvider.select((a) => a.user?.id), (_, _) {
      if (_enabled) _subscribe();
    });
    return Listener(
      onPointerDown: (_) => primeAlertSound(),
      child: widget.child,
    );
  }
}
