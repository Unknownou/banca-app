import 'package:banca_app/core/l10n/tr.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_client.dart';
import '../../../core/providers/auth_provider.dart';
import '../../../core/widgets/app_snackbar.dart';
import '../../../data/di/repositories_module.dart';
import '../../checkout/widgets/checkout_review.dart' show serverMessage;
import '../../coupons/data/coupons_api.dart';

/// The seller's own discounts: price promotions and store coupons.
class SellerPromotionsScreen extends ConsumerWidget {
  const SellerPromotionsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const TrText('Descontos da minha loja'),
          bottom: const TabBar(
            tabs: [
              Tab(child: TrText('Promoções')),
              Tab(child: TrText('Cupões')),
            ],
          ),
        ),
        body: const TabBarView(children: [_Promotions(), _Coupons()]),
      ),
    );
  }
}

Future<bool> _run(
  BuildContext context,
  Future<void> Function() action,
  String done,
) async {
  try {
    await action();
    if (context.mounted) AppSnackbar.success(context, done);
    return true;
  } catch (e) {
    if (context.mounted) AppSnackbar.info(context, serverMessage(e));
    return false;
  }
}

class _Promotions extends ConsumerWidget {
  const _Promotions();

  Future<void> _create(BuildContext context, WidgetRef ref) async {
    final uid = ref.read(authProvider).user?.id;
    if (uid == null) return;
    final products = await ref.read(productRepositoryProvider).getBySeller(uid);
    if (!context.mounted) return;
    String? productId;
    final price = TextEditingController();
    final days = TextEditingController(text: '7');
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const TrText('Nova promoção'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            DropdownButtonFormField<String>(
              isExpanded: true,
              decoration: const InputDecoration(label: TrText('Produto')),
              items: [
                for (final p in products)
                  DropdownMenuItem(
                    value: p.id,
                    child: TrText(
                      '${p.name} (${p.price.toStringAsFixed(0)} MT)',
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
              ],
              onChanged: (v) => productId = v,
            ),
            TextField(
              controller: price,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                label: TrText('Preço promocional (MT)'),
              ),
            ),
            TextField(
              controller: days,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                label: TrText('Duração (dias)'),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const TrText('Cancelar'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const TrText('Publicar'),
          ),
        ],
      ),
    );
    final value = double.tryParse(price.text.replaceAll(',', '.'));
    final n = int.tryParse(days.text);
    if (ok != true || !context.mounted) return;
    if (productId == null || value == null || n == null || n < 1) {
      AppSnackbar.info(context, 'Escolha o produto, o preço e a duração.');
      return;
    }
    await _run(context, () async {
      await ApiClient.client.rpc(
        'set_promotion',
        params: {
          'p_product': productId,
          'p_price': value,
          'p_ends': DateTime.now()
              .toUtc()
              .add(Duration(days: n))
              .toIso8601String(),
        },
      );
    }, 'Promoção publicada');
    ref.invalidate(myPromotionsProvider);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    const labels = {
      'scheduled': 'Agendada',
      'active': 'Activa',
      'ended': 'Terminada',
      'cancelled': 'Cancelada',
      'suspended': 'Suspensa pela BANCA',
    };
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        ElevatedButton.icon(
          onPressed: () => _create(context, ref),
          icon: const Icon(Icons.add),
          label: const TrText('Nova promoção'),
        ),
        for (final p
            in ref.watch(myPromotionsProvider).valueOrNull ?? <DbRow>[])
          Card(
            child: ListTile(
              title: TrText((p['product'] as Map?)?['name'] as String? ?? ''),
              subtitle: TrText(
                '${p['original_price']} MT → ${p['promo_price']} MT · ${labels[p['status']]}',
              ),
              trailing: ['scheduled', 'active'].contains(p['status'])
                  ? TextButton(
                      onPressed: () async {
                        await _run(context, () async {
                          await ApiClient.client.rpc(
                            'stop_promotion',
                            params: {'p_id': p['id']},
                          );
                        }, 'Promoção cancelada');
                        ref.invalidate(myPromotionsProvider);
                      },
                      child: const TrText('Cancelar'),
                    )
                  : null,
            ),
          ),
      ],
    );
  }
}

class _Coupons extends ConsumerWidget {
  const _Coupons();

  Future<void> _create(BuildContext context, WidgetRef ref) async {
    var type = 'percentage';
    final code = TextEditingController();
    final value = TextEditingController();
    final min = TextEditingController(text: '0');
    final uses = TextEditingController(text: '100');
    final days = TextEditingController(text: '7');
    Widget field(TextEditingController c, String label, {bool number = true}) =>
        TextField(
          controller: c,
          keyboardType: number ? TextInputType.number : TextInputType.text,
          decoration: InputDecoration(labelText: label),
        );
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const TrText('Novo cupão da loja'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              field(code, 'Código (ex.: LOJA10)', number: false),
              DropdownButtonFormField<String>(
                initialValue: type,
                decoration: const InputDecoration(label: TrText('Tipo')),
                items: const [
                  DropdownMenuItem(
                    value: 'percentage',
                    child: TrText('Percentagem'),
                  ),
                  DropdownMenuItem(value: 'fixed', child: TrText('Valor fixo')),
                  DropdownMenuItem(
                    value: 'free_delivery',
                    child: TrText('Entrega grátis'),
                  ),
                ],
                onChanged: (v) => type = v ?? type,
              ),
              field(value, 'Desconto (% ou MT)'),
              field(min, 'Compra mínima (MT)'),
              field(uses, 'Quantidade disponível'),
              field(days, 'Validade (dias)'),
              const SizedBox(height: 8),
              const TrText(
                'O desconto sai da sua parte. A BANCA aprova antes de publicar.',
                style: TextStyle(fontSize: 12),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const TrText('Cancelar'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const TrText('Enviar'),
          ),
        ],
      ),
    );
    if (ok != true || !context.mounted) return;
    final amount = type == 'free_delivery'
        ? 0.0
        : double.tryParse(value.text.replaceAll(',', '.'));
    final n = int.tryParse(days.text);
    if (code.text.trim().length < 3 || amount == null || n == null || n < 1) {
      AppSnackbar.info(context, 'Preencha o código, o desconto e a validade.');
      return;
    }
    await _run(context, () async {
      await ApiClient.client.from('coupons').insert({
        'code': code.text,
        'seller_id': ApiClient.auth.currentUser!.id,
        'discount_type': type,
        'discount_value': amount,
        'min_purchase': double.tryParse(min.text) ?? 0,
        'max_uses': int.tryParse(uses.text),
        'valid_until': DateTime.now()
            .toUtc()
            .add(Duration(days: n))
            .toIso8601String(),
      });
    }, 'Cupão enviado para aprovação');
    ref.invalidate(myStoreCouponsProvider);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    const labels = {
      'pending': 'Aguarda aprovação',
      'approved': 'Aprovado',
      'rejected': 'Recusado',
      'suspended': 'Suspenso pela BANCA',
    };
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        ElevatedButton.icon(
          onPressed: () => _create(context, ref),
          icon: const Icon(Icons.add),
          label: const TrText('Novo cupão'),
        ),
        for (final c
            in ref.watch(myStoreCouponsProvider).valueOrNull ?? <DbRow>[])
          Card(
            child: SwitchListTile(
              title: TrText('${c['code']} · ${couponHeadline(c)}'),
              subtitle: TrText(
                '${labels[c['approval_status']]} · usado ${c['used_count']} vez(es)',
              ),
              value: c['active'] as bool? ?? false,
              onChanged: (on) async {
                await _run(context, () async {
                  await ApiClient.client
                      .from('coupons')
                      .update({'active': on})
                      .eq('id', c['id'] as Object);
                }, on ? 'Cupão activado' : 'Cupão suspenso');
                ref.invalidate(myStoreCouponsProvider);
              },
            ),
          ),
      ],
    );
  }
}
