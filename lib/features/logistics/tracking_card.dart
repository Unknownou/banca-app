import '../../core/providers/address_provider.dart';

import 'dart:async';

import 'package:banca_app/core/l10n/tr.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/providers/order_provider.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/app_snackbar.dart';
import 'code_entry.dart';
import 'delivery_map.dart';
import 'logistics_api.dart';
import 'proof.dart';

/// Where the order is, who has it, and the code that proves each handover.
class TrackingCard extends ConsumerWidget {
  final String orderId;

  const TrackingCard({super.key, required this.orderId});

  Future<void> _run(
    BuildContext context,
    WidgetRef ref,
    String fn,
    Map<String, dynamic> params,
    String done,
  ) async {
    final error = await logisticsCall(fn, params);
    ref.invalidate(trackingProvider(orderId));
    ref.invalidate(orderDetailProvider(orderId));
    ref.invalidate(buyerOrdersProvider);
    ref.invalidate(sellerOrdersProvider);
    if (!context.mounted) return;
    if (error == null) {
      AppSnackbar.success(context, done);
    } else {
      AppSnackbar.error(context, error);
    }
  }

  Future<void> _changeAddress(BuildContext context, WidgetRef ref) async {
    final addresses = await ref.read(addressesProvider.future);
    if (!context.mounted) return;
    final chosen = await showDialog<String>(
      context: context,
      builder: (ctx) => SimpleDialog(
        title: const TrText('Mudar o endereço de entrega'),
        children: [
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 24),
            child: TrText(
              'Só é possível para um endereço à mesma distância ou mais perto.',
              style: TextStyle(fontSize: 12),
            ),
          ),
          for (final a in addresses)
            SimpleDialogOption(
              onPressed: () => Navigator.pop(ctx, a.id),
              child: Text('${a.label} · ${a.fullAddress}, ${a.city}'),
            ),
          if (addresses.isEmpty)
            const Padding(
              padding: EdgeInsets.all(24),
              child: TrText('Sem endereços'),
            ),
        ],
      ),
    );
    if (chosen == null || !context.mounted) return;
    await _run(context, ref, 'change_delivery_address', {
      'p_purchase': orderId,
      'p_address': chosen,
    }, 'Endereço actualizado!');
  }

  Future<void> _dispute(BuildContext context, WidgetRef ref) async {
    final reason = TextEditingController();
    final send = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const TrText('Reportar problema'),
        content: TextField(
          controller: reason,
          maxLines: 3,
          decoration: const InputDecoration(label: TrText('O que aconteceu?')),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const TrText('Voltar'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const TrText('Enviar'),
          ),
        ],
      ),
    );
    final text = reason.text;
    reason.dispose();
    if (send != true || !context.mounted) return;
    await _run(context, ref, 'dispute_order', {
      'p_purchase': orderId,
      'p_reason': text,
    }, 'Contestação registada. O dinheiro fica retido até a equipa decidir.');
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tracking = ref.watch(trackingProvider(orderId));
    final t = tracking.value;
    if (t == null) {
      return tracking.isLoading
          ? const LinearProgressIndicator()
          : const SizedBox.shrink();
    }
    final pickup = t['fulfilment'] == 'pickup';
    final buyer = t['is_buyer'] == true;
    final status = t['order_status'] as String;
    final job = t['job'] as Map<String, dynamic>?;
    final courier = t['courier'] as Map<String, dynamic>?;
    final store = t['store'] as Map<String, dynamic>?;
    final code = t['code'] as String?;
    final events = (t['events'] as List? ?? []).cast<Map<String, dynamic>>();
    final claim = t['claim'] as Map<String, dynamic>?;
    final claimed = claim?['claimed'] == true;
    final disputed = claim?['disputed'] == true;
    final active = status == 'paid' || status == 'shipped';

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Icon(
                  pickup ? Icons.storefront : Icons.local_shipping,
                  color: AppColors.primary,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: TrText(
                    pickup
                        ? 'Recolha no local'
                        : deliveryStatusLabels[job?['status']] ?? 'Entrega',
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
            if (pickup && store != null) ...[
              const SizedBox(height: 8),
              TrText(
                [
                  store['name'],
                  store['address'],
                  store['phone'],
                ].where((v) => v != null && '$v'.isNotEmpty).join(' · '),
              ),
            ],
            if (job?['eta'] != null && status != 'delivered') ...[
              const SizedBox(height: 8),
              TrText('Chegada prevista: ${formatWhen(job!['eta'] as String)}'),
            ],
            if (courier != null) ...[
              const SizedBox(height: 8),
              TrText(
                'Estafeta: ${courier['name']} · ${courier['vehicle']} · ${courier['phone']}',
              ),
              CourierLiveInfo(orderId: orderId),
            ],
            if (code != null) ...[
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.primarySurface,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Column(
                  children: [
                    TrText(
                      buyer
                          ? 'O seu código de recepção'
                          : pickup
                          ? 'Código para dar ao cliente'
                          : 'Código para entregar ao estafeta',
                    ),
                    SelectableText(
                      code,
                      style: const TextStyle(
                        fontSize: 30,
                        letterSpacing: 6,
                        fontWeight: FontWeight.w800,
                        color: AppColors.primary,
                      ),
                    ),
                    TrText(
                      buyer
                          ? 'Só o diga quando tiver a encomenda nas mãos. O vendedor só recebe depois disso.'
                          : pickup
                          ? 'Dê-o ao cliente só com a encomenda entregue. O pagamento é libertado quando ele o escrever.'
                          : 'Diga-o só quando entregar a encomenda ao estafeta.',
                      textAlign: TextAlign.center,
                      style: const TextStyle(fontSize: 12),
                    ),
                  ],
                ),
              ),
            ],
            if (pickup && buyer && status == 'paid') ...[
              const SizedBox(height: 12),
              if (t['arrived'] == null)
                ElevatedButton.icon(
                  onPressed: () => _run(context, ref, 'buyer_arrived', {
                    'p_purchase': orderId,
                  }, 'A loja foi avisada.'),
                  icon: const Icon(Icons.place),
                  label: const TrText('Cheguei'),
                )
              else
                CodeEntry(
                  label: 'Código que o vendedor lhe der',
                  button: 'Confirmo que recebi',
                  onSubmit: (value) => _run(
                    context,
                    ref,
                    'buyer_confirm_pickup',
                    {'p_purchase': orderId, 'p_code': value},
                    'Obrigado. Recepção confirmada.',
                  ),
                ),
            ],
            if (pickup && !buyer && status == 'paid' && t['arrived'] != null)
              const Padding(
                padding: EdgeInsets.only(top: 8),
                child: TrText(
                  'O cliente chegou. Entregue a encomenda e dê-lhe o código.',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
            if (buyer && status == 'paid' && job?['status'] == 'searching') ...[
              const SizedBox(height: 8),
              TextButton(
                onPressed: () => _run(context, ref, 'cancel_unassigned_order', {
                  'p_purchase': orderId,
                }, 'Encomenda cancelada. O valor voltou à sua carteira.'),
                child: const TrText('Cancelar encomenda'),
              ),
            ],
            if (buyer &&
                !pickup &&
                status == 'paid' &&
                const ['searching', 'accepted'].contains(job?['status']))
              TextButton(
                onPressed: () => _changeAddress(context, ref),
                child: const TrText('Mudar o endereço de entrega'),
              ),
            if (disputed && active) ...[
              const SizedBox(height: 8),
              const TrText(
                'Encomenda contestada. O dinheiro fica retido até a equipa BANCA decidir.',
                style: TextStyle(color: AppColors.error),
              ),
            ] else if (claimed && active) ...[
              const SizedBox(height: 8),
              TrText(
                claim!['release_at'] == null
                    ? 'Declarada como entregue sem código. A equipa BANCA vai verificar.'
                    : 'Declarada como entregue sem código. O pagamento é libertado em ${formatWhen(claim['release_at'] as String)} se não contestar.',
              ),
            ],
            if (buyer && claimed && active)
              ElevatedButton(
                onPressed: () => _run(context, ref, 'buyer_confirm_receipt', {
                  'p_purchase': orderId,
                }, 'Obrigado. Recepção confirmada.'),
                child: const TrText('Confirmo que recebi'),
              ),
            if (buyer && active && !disputed)
              TextButton(
                onPressed: () => _dispute(context, ref),
                child: const TrText('Reportar problema'),
              ),
            if (pickup && !buyer && status == 'paid' && !claimed)
              TextButton(
                onPressed: () => claimWithoutCode(
                  context,
                  orderId,
                  () => ref.invalidate(trackingProvider(orderId)),
                ),
                child: const TrText('O cliente não deu o código'),
              ),
            for (final e in events.reversed)
              ListTile(
                dense: true,
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.circle, size: 10),
                title: TrText(deliveryStatusLabels[e['status']] ?? ''),
                subtitle: TrText(
                  [
                    formatWhen(e['at'] as String),
                    if (e['note'] != null) e['note'],
                  ].join(' · '),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// The courier's photo, code, rating and latest position, and the rating form.
class CourierLiveInfo extends ConsumerStatefulWidget {
  const CourierLiveInfo({super.key, required this.orderId});
  final String orderId;

  @override
  ConsumerState<CourierLiveInfo> createState() => _CourierLiveInfoState();
}

class _CourierLiveInfoState extends ConsumerState<CourierLiveInfo> {
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    // the position is not streamed, so it is asked for while this is open
    _timer = Timer.periodic(
      const Duration(seconds: 30),
      (_) => ref.invalidate(courierLiveProvider(widget.orderId)),
    );
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _rate(int stars) async {
    final comment = await askText(context, 'Comentário sobre o estafeta');
    final error = await logisticsCall('rate_courier', {
      'p_purchase': widget.orderId,
      'p_rating': stars,
      'p_comment': comment,
    });
    ref.invalidate(courierLiveProvider(widget.orderId));
    if (!mounted) return;
    error == null
        ? AppSnackbar.success(context, 'Obrigado pela avaliação.')
        : AppSnackbar.error(context, error);
  }

  @override
  Widget build(BuildContext context) {
    final live = ref.watch(courierLiveProvider(widget.orderId)).value;
    if (live == null) return const SizedBox.shrink();
    final location = live['location'] as Map<String, dynamic>?;
    final photo = live['photo'] as String?;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 8),
        Row(
          children: [
            CircleAvatar(
              backgroundImage: photo == null ? null : NetworkImage(photo),
              child: photo == null ? const Icon(Icons.person) : null,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: TrText(
                '${live['code'] ?? ''} · ${live['rating'] ?? '—'} ★ (${live['ratings'] ?? 0})',
              ),
            ),
          ],
        ),
        if (location != null) ...[
          const SizedBox(height: 8),
          DeliveryMap(
            courierLat: (location['lat'] as num).toDouble(),
            courierLng: (location['lng'] as num).toDouble(),
            destLat: (live['destination'] as Map?)?['lat'] == null
                ? null
                : ((live['destination'] as Map)['lat'] as num).toDouble(),
            destLng: (live['destination'] as Map?)?['lng'] == null
                ? null
                : ((live['destination'] as Map)['lng'] as num).toDouble(),
          ),
          TextButton.icon(
            onPressed: () => launchUrl(
              Uri.https('www.google.com', '/maps/search/', {
                'api': '1',
                'query': '${location['lat']},${location['lng']}',
              }),
              mode: LaunchMode.externalApplication,
            ),
            icon: const Icon(Icons.location_on_outlined),
            label: TrText(
              'Abrir no Google Maps (${formatWhen(location['at'] as String)})',
            ),
          ),
        ],
        if (live['can_rate'] == true) ...[
          const TrText('Avalie o estafeta'),
          Row(
            children: [
              for (var i = 1; i <= 5; i++)
                IconButton(
                  tooltip: '$i',
                  onPressed: () => _rate(i),
                  icon: const Icon(Icons.star_outline),
                ),
            ],
          ),
        ],
      ],
    );
  }
}
