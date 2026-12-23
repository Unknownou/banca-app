import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../core/providers/order_provider.dart';
import '../../../core/providers/auth_provider.dart';
import '../../../core/network/api_client.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/order_timeline.dart';

class OrderDetailScreen extends ConsumerWidget {
  final String orderId;

  const OrderDetailScreen({super.key, required this.orderId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final orderAsync = ref.watch(orderDetailProvider(orderId));

    return orderAsync.when(
      loading: () =>
          const Scaffold(body: Center(child: CircularProgressIndicator())),
      error: (e, _) => Scaffold(
        appBar: AppBar(),
        body: Center(child: Text('Erro: $e')),
      ),
      data: (order) {
        if (order == null) {
          return Scaffold(
            appBar: AppBar(),
            body: const Center(child: Text('Pedido não encontrado')),
          );
        }

        return Scaffold(
          appBar: AppBar(title: const Text('Acompanhar Pedido')),
          body: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.04),
                        blurRadius: 8,
                      ),
                    ],
                  ),
                  child: Row(
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(10),
                        child: Container(
                          width: 60,
                          height: 60,
                          color: AppColors.surfaceVariant,
                          child: Image.network(
                            order.items.first.productImageUrl,
                            fit: BoxFit.cover,
                            errorBuilder: (_, __, ___) => const Icon(
                              Icons.image,
                              color: AppColors.textHint,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Pedido #${order.orderNumber}',
                              style: GoogleFonts.plusJakartaSans(
                                fontSize: 16,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              order.formattedGrandTotal,
                              style: GoogleFonts.plusJakartaSans(
                                fontSize: 15,
                                fontWeight: FontWeight.w600,
                                color: AppColors.primary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),
                Text(
                  'Estado do Pedido',
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 16),
                OrderTimeline(
                  statusHistory: order.statusHistory,
                  currentStatus: order.status,
                ),
                const SizedBox(height: 16),
                _ReturnRequestCard(
                  purchaseId: order.id,
                  buyerId: order.buyerId,
                  sellerId: order.items.first.sellerId,
                  isDelivered: order.status.name == 'delivered',
                  currentUserId: ref.watch(authProvider).user?.id,
                ),
                const SizedBox(height: 20),
                Container(
                  width: double.infinity,
                  height: 180,
                  decoration: BoxDecoration(
                    color: AppColors.surfaceVariant,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: const Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.map_outlined,
                          size: 48,
                          color: AppColors.textHint,
                        ),
                        SizedBox(height: 8),
                        Text(
                          'Mapa de rastreamento',
                          style: TextStyle(color: AppColors.textSecondary),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: AppColors.primarySurface,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.local_shipping,
                        color: AppColors.primary,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          'Entrega estimada: ${order.estimatedDeliveryDaysMin} a ${order.estimatedDeliveryDaysMax} dias úteis',
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w500,
                            color: AppColors.primary,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  'Itens do Pedido',
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 12),
                ...order.items.map(
                  (item) => Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Row(
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: Container(
                            width: 48,
                            height: 48,
                            color: AppColors.surfaceVariant,
                            child: Image.network(
                              item.productImageUrl,
                              fit: BoxFit.cover,
                              errorBuilder: (_, __, ___) => const Icon(
                                Icons.image,
                                size: 20,
                                color: AppColors.textHint,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                item.productName,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                              Text(
                                '${item.quantity}x ${item.formattedPrice}',
                                style: const TextStyle(
                                  fontSize: 13,
                                  color: AppColors.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Text(
                          item.formattedTotal,
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                      ],
                    ),
                  ),
                ),
                const Divider(height: 24),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Subtotal',
                      style: TextStyle(color: AppColors.textSecondary),
                    ),
                    Text(order.formattedTotal),
                  ],
                ),
                const SizedBox(height: 4),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Entrega',
                      style: TextStyle(color: AppColors.textSecondary),
                    ),
                    Text(order.formattedDeliveryFee),
                  ],
                ),
                if (order.discountAmount > 0) ...[
                  const SizedBox(height: 4),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Desconto',
                        style: TextStyle(color: AppColors.textSecondary),
                      ),
                      Text(
                        '-${order.formattedDiscount}',
                        style: const TextStyle(color: AppColors.success),
                      ),
                    ],
                  ),
                ],
                const Divider(height: 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Total',
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      order.formattedGrandTotal,
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: AppColors.primary,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}


class _ReturnRequestCard extends StatefulWidget {
  final String purchaseId;
  final String buyerId;
  final String sellerId;
  final String? currentUserId;
  final bool isDelivered;

  const _ReturnRequestCard({
    required this.purchaseId,
    required this.buyerId,
    required this.sellerId,
    required this.currentUserId,
    required this.isDelivered,
  });

  @override
  State<_ReturnRequestCard> createState() => _ReturnRequestCardState();
}

class _ReturnRequestCardState extends State<_ReturnRequestCard> {
  Map<String, dynamic>? _snapshot;
  Map<String, dynamic>? _request;
  bool _loading = true;
  bool _sending = false;
  final _reason = TextEditingController();
  final _details = TextEditingController();

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _reason.dispose();
    _details.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final purchase = await ApiClient.client
          .from('purchase')
          .select('return_policy_snapshot')
          .eq('id', widget.purchaseId)
          .maybeSingle();
      final request = await ApiClient.client
          .from('return_requests')
          .select('status, reason, seller_response, created_at')
          .eq('purchase_id', widget.purchaseId)
          .maybeSingle();
      if (!mounted) return;
      setState(() {
        _snapshot = purchase?['return_policy_snapshot'] is Map
            ? Map<String, dynamic>.from(purchase!['return_policy_snapshot'] as Map)
            : null;
        _request = request;
      });
    } catch (_) {
      // The order details remain usable if return-request data is unavailable.
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _submit() async {
    if (_reason.text.trim().length < 5) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Explique o motivo da devolução (mínimo 5 caracteres).')),
      );
      return;
    }
    setState(() => _sending = true);
    try {
      await ApiClient.client.from('return_requests').insert({
        'purchase_id': widget.purchaseId,
        'buyer_id': widget.buyerId,
        'seller_id': widget.sellerId,
        'reason': _reason.text.trim(),
        'details': _details.text.trim(),
      });
      if (!mounted) return;
      Navigator.of(context).pop();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Pedido de devolução enviado à loja.')),
      );
      await _load();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Não foi possível enviar: $e'),
          backgroundColor: AppColors.error,
        ),
      );
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  Future<void> _openForm() async {
    _reason.clear();
    _details.clear();
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => Padding(
        padding: EdgeInsets.fromLTRB(16, 20, 16, MediaQuery.of(ctx).viewInsets.bottom + 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Solicitar devolução', style: GoogleFonts.plusJakartaSans(fontSize: 18, fontWeight: FontWeight.w800)),
            const SizedBox(height: 12),
            TextField(
              controller: _reason,
              maxLength: 500,
              decoration: const InputDecoration(labelText: 'Motivo da devolução'),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _details,
              maxLength: 2000,
              maxLines: 3,
              decoration: const InputDecoration(labelText: 'Detalhes adicionais (opcional)'),
            ),
            const SizedBox(height: 14),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _sending ? null : _submit,
                child: _sending
                    ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                    : const Text('Enviar pedido'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (widget.currentUserId != widget.buyerId) return const SizedBox.shrink();
    if (_loading) return const LinearProgressIndicator();
    final snapshot = _snapshot ?? const <String, dynamic>{};
    final accepted = snapshot['returns_accepted'] == true;
    final days = (snapshot['return_window_days'] as num?)?.toInt() ?? 0;
    final policy = snapshot['return_policy']?.toString() ?? 'Não foi registada uma política para esta encomenda.';
    final status = _request?['status']?.toString();

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          const Icon(Icons.assignment_return_outlined, color: AppColors.primary),
          const SizedBox(width: 8),
          Text('Devolução', style: GoogleFonts.plusJakartaSans(fontSize: 15, fontWeight: FontWeight.w800)),
        ]),
        const SizedBox(height: 6),
        Text(accepted ? 'Prazo definido pela loja: $days dias após a entrega.' : 'A loja não aceita pedidos de devolução nesta encomenda.',
          style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
        const SizedBox(height: 6),
        Text(policy, style: const TextStyle(fontSize: 12, color: AppColors.textSecondary, height: 1.45)),
        if (status != null) ...[
          const Divider(height: 20),
          Text('Pedido submetido · Estado: $status', style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
          if ((_request?['seller_response']?.toString() ?? '').isNotEmpty)
            Text(_request!['seller_response'].toString(), style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
        ] else if (widget.isDelivered && accepted && days > 0) ...[
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: _openForm,
            icon: const Icon(Icons.assignment_return),
            label: const Text('Solicitar devolução'),
          ),
        ] else if (!widget.isDelivered) ...[
          const SizedBox(height: 6),
          const Text('A opção de devolução fica disponível após a encomenda ser entregue.', style: TextStyle(fontSize: 11, color: AppColors.textHint)),
        ],
      ]),
    );
  }
}
