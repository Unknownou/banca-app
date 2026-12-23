import '../../../core/errors/friendly_error.dart';
import '../../../core/l10n/tr.dart';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_client.dart';
import '../../../core/providers/auth_provider.dart';
import '../../../core/theme/app_colors.dart';

class SellerReturnRequestsScreen extends ConsumerStatefulWidget {
  const SellerReturnRequestsScreen({super.key});

  @override
  ConsumerState<SellerReturnRequestsScreen> createState() =>
      _SellerReturnRequestsScreenState();
}

class _SellerReturnRequestsScreenState
    extends ConsumerState<SellerReturnRequestsScreen> {
  List<Map<String, dynamic>> _items = [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final user = ref.read(authProvider).user;
      if (user == null || !user.isSeller)
        throw StateError('Sessão de vendedor não encontrada.');
      final rows = await ApiClient.client
          .from('return_requests')
          .select(
            'id, purchase_id, reason, details, status, seller_response, created_at',
          )
          .eq('seller_id', user.id)
          .order('created_at', ascending: false);
      if (!mounted) return;
      setState(() => _items = List<Map<String, dynamic>>.from(rows));
    } catch (e) {
      if (mounted) setState(() => _error = friendlyError(e));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _respond(Map<String, dynamic> item, String status) async {
    final controller = TextEditingController(
      text: item['seller_response']?.toString() ?? '',
    );
    final response = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: TrText(
          status == 'approved' ? 'Aceitar devolução' : 'Rejeitar devolução',
        ),
        content: TextField(
          controller: controller,
          maxLength: 1000,
          maxLines: 4,
          decoration: InputDecoration(
            labelText: tr(context, 'Resposta ao comprador'),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const TrText('Cancelar'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, controller.text.trim()),
            child: const TrText('Enviar resposta'),
          ),
        ],
      ),
    );
    controller.dispose();
    if (response == null) return;
    try {
      await ApiClient.client
          .from('return_requests')
          .update({'status': status, 'seller_response': response})
          .eq('id', item['id']);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: TrText('Resposta enviada ao comprador.')),
      );
      await _load();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: TrText('Não foi possível responder. ${friendlyError(e)}'),
          backgroundColor: AppColors.error,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const TrText('Pedidos de devolução'),
        actions: [
          IconButton(onPressed: _load, icon: const Icon(Icons.refresh)),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: TrText(_error!),
              ),
            )
          : _items.isEmpty
          ? const Center(
              child: TrText('Ainda não existem pedidos de devolução.'),
            )
          : RefreshIndicator(
              onRefresh: _load,
              child: ListView.separated(
                padding: const EdgeInsets.all(16),
                itemCount: _items.length,
                separatorBuilder: (_, __) => const SizedBox(height: 10),
                itemBuilder: (context, index) {
                  final item = _items[index];
                  final status = item['status']?.toString() ?? 'requested';
                  final pending = status == 'requested';
                  return Container(
                    padding: const EdgeInsets.all(15),
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: TrText(
                                'Encomenda #${item['purchase_id'].toString().substring(0, 8)}',
                                style: const TextStyle(
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                            Chip(
                              label: TrText(status),
                              visualDensity: VisualDensity.compact,
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        TrText(
                          item['reason']?.toString() ?? '',
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                        if ((item['details']?.toString() ?? '').isNotEmpty) ...[
                          const SizedBox(height: 5),
                          TrText(item['details'].toString()),
                        ],
                        if ((item['seller_response']?.toString() ?? '')
                            .isNotEmpty) ...[
                          const Divider(height: 20),
                          TrText(
                            'A sua resposta: ${item['seller_response']}',
                            style: TextStyle(color: AppColors.textSecondary),
                          ),
                        ],
                        if (pending) ...[
                          const SizedBox(height: 12),
                          Wrap(
                            spacing: 8,
                            children: [
                              OutlinedButton(
                                onPressed: () => _respond(item, 'rejected'),
                                child: const TrText('Rejeitar'),
                              ),
                              ElevatedButton(
                                onPressed: () => _respond(item, 'approved'),
                                child: const TrText('Aceitar'),
                              ),
                            ],
                          ),
                        ],
                      ],
                    ),
                  );
                },
              ),
            ),
    );
  }
}
