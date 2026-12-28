import '../chat/order_chat.dart';
import '../chat/unread_messages.dart';
import 'courier_extras.dart';
import 'location_sharing.dart';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/l10n/tr.dart';
import '../../core/network/api_client.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/app_snackbar.dart';
import 'logistics_api.dart';
import '../../core/providers/auth_provider.dart';

/// Bottom navigation of the courier area; only approved couriers have it.
class CourierShell extends ConsumerStatefulWidget {
  const CourierShell({super.key, required this.child});
  final Widget child;

  @override
  ConsumerState<CourierShell> createState() => _CourierShellState();
}

class _CourierShellState extends ConsumerState<CourierShell> {
  final _sharing = LocationSharing();

  @override
  void dispose() {
    _sharing.stop();
    super.dispose();
  }

  static const _tabs = [
    ('/courier', Icons.delivery_dining_outlined, 'Início'),
    ('/courier/deliveries', Icons.history, 'Entregas'),
    ('/courier/earnings', Icons.account_balance_wallet_outlined, 'Ganhos'),
    ('/courier/reviews', Icons.star_outline, 'Avaliações'),
    ('/courier/profile', Icons.person_outline, 'Perfil'),
  ];

  @override
  Widget build(BuildContext context) {
    final mine = (ref.watch(courierJobsProvider).value?['mine'] as List? ?? [])
        .cast<Map<String, dynamic>>()
        .where((j) => !const ['delivered', 'cancelled'].contains(j['status']))
        .toList();
    final unread = ref.watch(unreadMessagesProvider);
    var news = 0;
    if (unread.isNotEmpty) {
      for (final j in mine) {
        final order = ref.watch(jobOrderProvider('${j['id']}')).valueOrNull;
        news += unread[order] ?? 0;
      }
    }
    // the position is shared from any tab while a delivery is in hand
    final carrying =
        (ref.watch(courierJobsProvider).value?['mine'] as List? ?? []).any(
          (j) => const [
            'accepted',
            'picked_up',
            'in_transit',
          ].contains(j['status']),
        );
    carrying ? _sharing.start() : _sharing.stop();
    final approved =
        ref.watch(myCourierProvider).value?['status'] == 'approved';
    final location = GoRouterState.of(context).matchedLocation;
    final index = _tabs.indexWhere((t) => t.$1 == location);
    return Scaffold(
      body: widget.child,
      bottomNavigationBar: !approved
          ? null
          : NavigationBar(
              selectedIndex: index < 0 ? 0 : index,
              onDestinationSelected: (i) => context.go(_tabs[i].$1),
              destinations: [
                for (final t in _tabs)
                  NavigationDestination(
                    icon: t.$1 == '/courier'
                        ? OrderCounterIcon(
                            t.$2,
                            active: mine.length,
                            unread: news,
                          )
                        : Icon(t.$2),
                    label: tr(context, t.$3),
                  ),
              ],
            ),
    );
  }
}

String _mt(Object? v) => '${(v as num? ?? 0).toStringAsFixed(2)} MT';

Widget _line(String label, String value) => ListTile(
  dense: true,
  title: TrText(label),
  trailing: Text(value, style: const TextStyle(fontWeight: FontWeight.w700)),
);

/// Performance numbers and every delivery taken.
class CourierHistoryScreen extends ConsumerWidget {
  const CourierHistoryScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final d = ref.watch(courierDashboardProvider).value ?? const {};
    final mine = (ref.watch(courierJobsProvider).value?['mine'] as List? ?? [])
        .cast<Map<String, dynamic>>();
    String percent(Object? v) => v == null ? '—' : '$v%';
    return Scaffold(
      appBar: AppBar(title: const TrText('Minhas entregas')),
      body: ListView(
        padding: const EdgeInsets.all(12),
        children: [
          CourierCard([
            _line('Entregas concluídas', '${d['completed'] ?? 0}'),
            _line('Em curso', '${d['running'] ?? 0}'),
            _line('Canceladas', '${d['cancelled'] ?? 0}'),
            _line('Entregas falhadas', '${d['failed'] ?? 0}'),
            _line('Desistências', '${d['gave_up'] ?? 0}'),
            _line('Taxa de aceitação', percent(d['acceptance'])),
            _line('Taxa de conclusão', percent(d['completion'])),
            _line(
              'Tempo médio de entrega',
              d['average_minutes'] == null
                  ? '—'
                  : '${d['average_minutes']} min',
            ),
          ]),
          const CourierHeading('Histórico'),
          if (mine.isEmpty) const TrText('Ainda não aceitou nenhuma entrega.'),
          for (final j in mine)
            CourierCard([
              Align(
                alignment: Alignment.centerRight,
                child: TextButton(
                  onPressed: () => showJobDetail(context, j['id'] as String),
                  child: const TrText('Ver detalhes'),
                ),
              ),
              TrText(
                deliveryStatusLabels[j['status']] ?? '${j['status']}',
                style: const TextStyle(color: AppColors.primary),
              ),
              Text('${j['store_name'] ?? ''}'),
              TrText(
                '${formatWhen(j['created_at'] as String?)} · ${_mt(j['pay'])}',
              ),
            ]),
        ],
      ),
    );
  }
}

/// What was earned, what is still pending and what can be withdrawn.
class CourierEarningsScreen extends ConsumerWidget {
  const CourierEarningsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final d = ref.watch(courierDashboardProvider).value ?? const {};
    return Scaffold(
      appBar: AppBar(title: const TrText('Carteira e ganhos')),
      body: ListView(
        padding: const EdgeInsets.all(12),
        children: [
          CourierCard([
            const TrText('Saldo disponível para levantar'),
            Text(
              _mt(d['available']),
              style: const TextStyle(fontSize: 30, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 8),
            ElevatedButton(
              onPressed: () async {
                await context.push('/wallet');
                ref.invalidate(courierDashboardProvider);
              },
              child: const TrText('Levantar e ver movimentos'),
            ),
          ]),
          CourierCard([
            _line('Ganhos de hoje', _mt(d['today'])),
            _line('Ganhos dos últimos 7 dias', _mt(d['week'])),
            _line('Ganhos dos últimos 30 dias', _mt(d['month'])),
            _line('Pendente (entregas em curso)', _mt(d['pending'])),
            _line('Comissões descontadas', _mt(d['commission'])),
          ]),
          const TrText(
            'O pendente só entra no saldo depois de a entrega ser confirmada.',
            style: TextStyle(fontSize: 12),
          ),
        ],
      ),
    );
  }
}

final _reviewsProvider = FutureProvider.autoDispose<List<Map<String, dynamic>>>(
  (ref) async {
    ref.watch(currentUserIdProvider);
    final uid = ApiClient.auth.currentUser?.id;
    if (uid == null) return const [];
    return ApiClient.client
        .from('courier_review')
        .select()
        .eq('courier_id', uid)
        .order('created_at', ascending: false);
  },
);

/// Customer ratings, with a way to report an abusive one.
class CourierReviewsScreen extends ConsumerWidget {
  const CourierReviewsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final d = ref.watch(courierDashboardProvider).value ?? const {};
    final reviews = ref.watch(_reviewsProvider).value ?? const [];
    return Scaffold(
      appBar: AppBar(title: const TrText('Avaliações')),
      body: ListView(
        padding: const EdgeInsets.all(12),
        children: [
          CourierCard([
            Text(
              '${d['rating'] ?? '—'} ★',
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 32, fontWeight: FontWeight.w800),
            ),
            TrText(
              '${d['ratings'] ?? 0} avaliações',
              textAlign: TextAlign.center,
            ),
          ]),
          if (reviews.isEmpty) const TrText('Ainda não tem avaliações.'),
          for (final r in reviews)
            CourierCard([
              Text('${'★' * (r['rating'] as int)}  '),
              if (r['comment'] != null) Text('${r['comment']}'),
              TrText(formatWhen(r['created_at'] as String?)),
              if (r['reported'] != null)
                const TrText('Reportada à administração')
              else
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton(
                    onPressed: () async {
                      final why = await askText(context, 'Porque é abusiva?');
                      if (why == null) return;
                      final error = await logisticsCall(
                        'report_courier_review',
                        {'p_job': r['job_id'], 'p_reason': why},
                      );
                      ref.invalidate(_reviewsProvider);
                      if (error != null && context.mounted) {
                        AppSnackbar.error(context, error);
                      }
                    },
                    child: const TrText('Reportar'),
                  ),
                ),
            ]),
        ],
      ),
    );
  }
}
