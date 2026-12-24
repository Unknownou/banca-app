import 'package:banca_app/core/l10n/tr.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/errors/friendly_error.dart';
import '../../core/network/api_client.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/design_tokens.dart';
import '../../core/widgets/app_snackbar.dart';
import 'unread_messages.dart';

const orderRoleLabels = {
  'buyer': 'Cliente',
  'seller': 'Loja',
  'courier': 'Estafeta',
  'admin': 'Equipa BANCA',
};

/// [ref] is an order id, or the delivery id a courier has.
Future<Map<String, dynamic>> orderContacts(String ref) async =>
    await ApiClient.client.rpc('order_contacts', params: {'p_ref': ref})
        as Map<String, dynamic>;

/// The order behind a delivery, which is all a courier's job list names.
final jobOrderProvider = FutureProvider.family<String?, String>(
  (ref, jobId) async => (await orderContacts(jobId))['purchase_id'] as String?,
);

/// Chat with everyone on the order, plus one call button per person.
class OrderContacts extends StatefulWidget {
  const OrderContacts({super.key, required this.orderRef});
  final String orderRef;

  @override
  State<OrderContacts> createState() => _OrderContactsState();
}

class _OrderContactsState extends State<OrderContacts> {
  // a courier can be assigned after the screen opens, so it is asked again
  // every time the widget is rebuilt with new order data
  late Future<Map<String, dynamic>> _info = orderContacts(widget.orderRef);

  @override
  void didUpdateWidget(OrderContacts old) {
    super.didUpdateWidget(old);
    _info = orderContacts(widget.orderRef);
  }

  Future<void> _call(String phone) async {
    final local = phone.replaceAll(RegExp(r'\D'), '').replaceFirst('258', '');
    final ok = await launchUrl(Uri(scheme: 'tel', path: '+258$local'));
    if (!ok && mounted) AppSnackbar.info(context, phone);
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<Map<String, dynamic>>(
      future: _info,
      builder: (context, snap) {
        final people = (snap.data?['people'] as List? ?? [])
            .cast<Map<String, dynamic>>();
        return Wrap(
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.xs,
          children: [
            ElevatedButton.icon(
              onPressed: () => context.push('/order-chat/${widget.orderRef}'),
              icon: Consumer(
                builder: (context, ref, _) {
                  final count =
                      ref.watch(
                        unreadMessagesProvider,
                      )[snap.data?['purchase_id']] ??
                      0;
                  return Badge(
                    isLabelVisible: count > 0,
                    label: Text('$count'),
                    child: const Icon(Icons.forum_outlined),
                  );
                },
              ),
              label: const TrText('Conversa da encomenda'),
            ),
            for (final p in people)
              if ('${p['phone'] ?? ''}'.isNotEmpty)
                OutlinedButton.icon(
                  onPressed: () => _call('${p['phone']}'),
                  icon: const Icon(Icons.call_outlined),
                  label: TrText(
                    'Ligar: ${orderRoleLabels[p['role']] ?? p['role']}',
                  ),
                ),
          ],
        );
      },
    );
  }
}

class OrderChatScreen extends ConsumerStatefulWidget {
  const OrderChatScreen({super.key, required this.orderRef});
  final String orderRef;

  @override
  ConsumerState<OrderChatScreen> createState() => _OrderChatScreenState();
}

class _OrderChatScreenState extends ConsumerState<OrderChatScreen> {
  final _text = TextEditingController();
  bool _sending = false;
  late final String _me = ApiClient.client.auth.currentUser?.id ?? '';
  late final Future<Stream<List<Map<String, dynamic>>>> _messages =
      orderContacts(widget.orderRef).then(
        (info) => ApiClient.client
            .from('order_message')
            .stream(primaryKey: ['id'])
            .eq('purchase_id', info['purchase_id'] as String)
            .order('created_at'),
      );

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  // what is on screen counts as read
  void _markRead(Map<String, dynamic> newest) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final state = WidgetsBinding.instance.lifecycleState;
      if (state != null && state != AppLifecycleState.resumed) return;
      ref
          .read(chatReadProvider.notifier)
          .markRead('${newest['purchase_id']}', '${newest['created_at']}');
    });
  }

  Future<void> _send() async {
    final body = _text.text.trim();
    if (body.isEmpty || _sending) return;
    setState(() => _sending = true);
    try {
      await ApiClient.client.rpc(
        'send_order_message',
        params: {'p_ref': widget.orderRef, 'p_body': body},
      );
      _text.clear();
    } catch (e) {
      if (mounted) AppSnackbar.error(context, friendlyError(e));
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const TrText('Conversa da encomenda')),
      body: Column(
        children: [
          Expanded(
            child: FutureBuilder<Stream<List<Map<String, dynamic>>>>(
              future: _messages,
              builder: (context, open) {
                if (open.hasError) {
                  return Center(child: Text(friendlyError(open.error!)));
                }
                return StreamBuilder<List<Map<String, dynamic>>>(
                  stream: open.data,
                  builder: (context, snap) {
                    if (snap.hasError) {
                      return Center(child: Text(friendlyError(snap.error!)));
                    }
                    if (!snap.hasData) {
                      return const Center(child: CircularProgressIndicator());
                    }
                    final rows = [...snap.data!]
                      ..sort(
                        (a, b) => '${b['created_at']}'.compareTo(
                          '${a['created_at']}',
                        ),
                      );
                    if (rows.isEmpty) {
                      return const Center(
                        child: Padding(
                          padding: EdgeInsets.all(AppSpacing.xxl),
                          child: TrText(
                            'Cliente, loja, estafeta e a equipa BANCA lêem esta conversa.',
                            textAlign: TextAlign.center,
                          ),
                        ),
                      );
                    }
                    _markRead(rows.first);
                    return ListView.builder(
                      reverse: true,
                      padding: const EdgeInsets.all(AppSpacing.md),
                      itemCount: rows.length,
                      itemBuilder: (context, i) => _Bubble(
                        row: rows[i],
                        mine: rows[i]['sender_id'] == _me,
                      ),
                    );
                  },
                );
              },
            ),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.sm),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _text,
                      maxLength: 1000,
                      minLines: 1,
                      maxLines: 4,
                      decoration: InputDecoration(
                        hintText: tr(context, 'Mensagem'),
                        counterText: '',
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: tr(context, 'Enviar'),
                    onPressed: _sending ? null : _send,
                    icon: const Icon(Icons.send),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Bubble extends StatelessWidget {
  const _Bubble({required this.row, required this.mine});
  final Map<String, dynamic> row;
  final bool mine;

  @override
  Widget build(BuildContext context) {
    final color = mine ? Colors.white : AppColors.textPrimary;
    return Align(
      alignment: mine ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        constraints: const BoxConstraints(maxWidth: 300),
        margin: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
        padding: const EdgeInsets.all(AppSpacing.md),
        decoration: BoxDecoration(
          color: mine ? AppColors.primary : AppColors.surface,
          borderRadius: BorderRadius.circular(AppRadius.md),
          border: Border.all(color: AppColors.border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (!mine)
              TrText(
                orderRoleLabels[row['sender_role']] ?? '',
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                  color: AppColors.primary,
                ),
              ),
            Text(
              '${row['body']}',
              style: TextStyle(fontSize: AppFontSize.body, color: color),
            ),
          ],
        ),
      ),
    );
  }
}
