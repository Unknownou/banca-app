import 'package:banca_app/core/l10n/tr.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/errors/friendly_error.dart';
import '../../core/network/api_client.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/design_tokens.dart';
import '../../core/widgets/app_snackbar.dart';

/// Conversations between buyers and sellers, one per product and buyer.
class ChatListScreen extends StatefulWidget {
  const ChatListScreen({super.key});

  @override
  State<ChatListScreen> createState() => _ChatListScreenState();
}

class _ChatListScreenState extends State<ChatListScreen> {
  late Future<List<dynamic>> _threads = _load();

  Future<List<dynamic>> _load() async =>
      await ApiClient.client.rpc('chat_threads') as List<dynamic>;

  Future<void> _reload() async {
    final next = _load();
    // braces: setState must not be handed the future
    setState(() {
      _threads = next;
    });
    try {
      await next;
    } catch (_) {
      // the list shows the error
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const TrText('Mensagens')),
      body: RefreshIndicator(
        onRefresh: _reload,
        child: FutureBuilder<List<dynamic>>(
          future: _threads,
          builder: (context, snap) {
            if (snap.hasError) {
              return ListView(
                children: [
                  Padding(
                    padding: const EdgeInsets.all(AppSpacing.xl),
                    child: Text(friendlyError(snap.error!)),
                  ),
                ],
              );
            }
            if (!snap.hasData) {
              return const Center(child: CircularProgressIndicator());
            }
            final rows = snap.data!;
            if (rows.isEmpty) {
              return ListView(
                children: const [
                  Padding(
                    padding: EdgeInsets.all(AppSpacing.xxl),
                    child: TrText(
                      'Ainda não tem mensagens.',
                      textAlign: TextAlign.center,
                    ),
                  ),
                ],
              );
            }
            return ListView.separated(
              itemCount: rows.length,
              separatorBuilder: (_, __) => const Divider(height: 1),
              itemBuilder: (context, i) {
                final t = rows[i] as Map<String, dynamic>;
                final unread = t['unread'] as int? ?? 0;
                return ListTile(
                  leading: const CircleAvatar(
                    child: Icon(Icons.chat_bubble_outline),
                  ),
                  title: Text('${t['other_name']} · ${t['product_name']}'),
                  subtitle: Text(
                    '${t['last_body']}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  trailing: unread > 0 ? Badge(label: Text('$unread')) : null,
                  onTap: () async {
                    await context.push(
                      '/chat/${t['product_id']}/${t['buyer_id']}',
                    );
                    if (mounted) await _reload();
                  },
                );
              },
            );
          },
        ),
      ),
    );
  }
}

class ChatScreen extends StatefulWidget {
  final String productId;

  /// The buyer of this conversation; null means the person signed in.
  final String? buyerId;

  const ChatScreen({super.key, required this.productId, this.buyerId});

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final _text = TextEditingController();
  bool _sending = false;
  int _seen = -1;
  late final String _me = ApiClient.client.auth.currentUser?.id ?? '';
  late final String _buyer = widget.buyerId ?? _me;
  late final Stream<List<Map<String, dynamic>>> _messages = ApiClient.client
      .from('chat_message')
      .stream(primaryKey: ['id'])
      .eq('product_id', widget.productId)
      .order('created_at');

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final body = _text.text.trim();
    if (body.isEmpty || _sending) return;
    setState(() => _sending = true);
    try {
      await ApiClient.client.rpc(
        'send_chat',
        params: {
          'p_product': widget.productId,
          'p_body': body,
          'p_buyer': _buyer,
        },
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
      appBar: AppBar(title: const TrText('Conversa')),
      body: Column(
        children: [
          Expanded(
            child: StreamBuilder<List<Map<String, dynamic>>>(
              stream: _messages,
              builder: (context, snap) {
                if (snap.hasError) {
                  return Center(child: Text(friendlyError(snap.error!)));
                }
                if (!snap.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }
                final rows =
                    snap.data!.where((m) => m['buyer_id'] == _buyer).toList()
                      ..sort(
                        (a, b) => '${b['created_at']}'.compareTo(
                          '${a['created_at']}',
                        ),
                      );
                if (rows.length != _seen) {
                  _seen = rows.length;
                  ApiClient.client
                      .rpc(
                        'read_chat',
                        params: {
                          'p_product': widget.productId,
                          'p_buyer': _buyer,
                        },
                      )
                      .then((_) {}, onError: (_) {});
                }
                if (rows.isEmpty) {
                  return const Center(
                    child: Padding(
                      padding: EdgeInsets.all(AppSpacing.xxl),
                      child: TrText(
                        'Escreva a sua pergunta sobre este produto.',
                        textAlign: TextAlign.center,
                      ),
                    ),
                  );
                }
                return ListView.builder(
                  reverse: true,
                  padding: const EdgeInsets.all(AppSpacing.md),
                  itemCount: rows.length,
                  itemBuilder: (context, i) {
                    final mine = rows[i]['sender_id'] == _me;
                    return Align(
                      alignment: mine
                          ? Alignment.centerRight
                          : Alignment.centerLeft,
                      child: Container(
                        constraints: const BoxConstraints(maxWidth: 300),
                        margin: const EdgeInsets.symmetric(
                          vertical: AppSpacing.xs,
                        ),
                        padding: const EdgeInsets.all(AppSpacing.md),
                        decoration: BoxDecoration(
                          color: mine ? AppColors.primary : AppColors.surface,
                          borderRadius: BorderRadius.circular(AppRadius.md),
                          border: Border.all(color: AppColors.border),
                        ),
                        child: Text(
                          '${rows[i]['body']}',
                          style: TextStyle(
                            fontSize: AppFontSize.body,
                            color: mine ? Colors.white : AppColors.textPrimary,
                          ),
                        ),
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
