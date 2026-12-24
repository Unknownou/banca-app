import 'package:banca_app/core/l10n/tr.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/widgets/price_tag.dart';
import '../../../core/providers/address_provider.dart';
import '../../../core/providers/cart_provider.dart';
import '../../../core/providers/wallet_provider.dart';
import '../../../core/providers/auth_provider.dart';
import '../../../core/theme/app_colors.dart';
import '../../../data/di/repositories_module.dart';
import '../../../data/repositories/server_checkout.dart';
import '../../logistics/logistics_api.dart';

/// The code the buyer typed; null lets the server pick the best coupon.
final couponCodeProvider = StateProvider.autoDispose<String?>((ref) => null);

/// The delivery address chosen at checkout; it sets the distance.
final checkoutAddressProvider = StateProvider<String?>((ref) {
  // Volta a null quando a conta muda. Sem isto, a conta seguinte arrancava o
  // checkout com o id do endereço da anterior, não o encontrava na sua lista e
  // o checkout rebentava.
  ref.watch(currentUserIdProvider);
  return null;
});

final quoteProvider = FutureProvider.autoDispose<Quote>((ref) {
  final repo = ref.watch(orderRepositoryProvider) as ServerCheckout;
  final lines = [
    for (final i in ref.watch(cartProvider))
      (
        productId: i.product.id,
        quantity: i.quantity,
        variant: i.selectedVariant,
      ),
  ];
  ref.watch(addressesProvider);
  return repo.quote(
    lines,
    ref.watch(couponCodeProvider),
    ref.watch(fulfilmentProvider),
    addressId: ref.watch(checkoutAddressProvider),
  );
});

/// Payment is always from the wallet, topped up through Paysuite.
class WalletPaymentCard extends ConsumerWidget {
  const WalletPaymentCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final wallet = ref.watch(walletProvider);
    return Card(
      child: ListTile(
        leading: const Icon(
          Icons.account_balance_wallet_outlined,
          color: AppColors.primary,
        ),
        title: const TrText('Carteira BANCA'),
        subtitle: TrText(
          wallet.when(
            data: (w) => 'Saldo: ${w.formattedBalance}',
            loading: () => 'A carregar saldo...',
            error: (_, _) => 'Não foi possível ler o saldo',
          ),
        ),
        trailing: TextButton(
          onPressed: () async {
            await context.push('/wallet');
            ref.invalidate(walletProvider);
          },
          child: const TrText('Depositar'),
        ),
      ),
    );
  }
}

class CheckoutReview extends ConsumerStatefulWidget {
  const CheckoutReview({super.key});

  @override
  ConsumerState<CheckoutReview> createState() => _CheckoutReviewState();
}

class _CheckoutReviewState extends ConsumerState<CheckoutReview> {
  final _code = TextEditingController();

  @override
  void dispose() {
    _code.dispose();
    super.dispose();
  }

  Widget _row(String label, String value, {bool bold = false, Color? color}) {
    final style = TextStyle(
      fontSize: bold ? 16 : 14,
      fontWeight: bold ? FontWeight.w700 : FontWeight.w400,
      color: color,
    );
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        children: [
          Expanded(child: TrText(label, style: style)),
          TrText(value, style: style),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final quote = ref.watch(quoteProvider);
    final items = ref.watch(cartProvider);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final i in items)
          _row('${i.quantity}x ${i.product.name}', formatMt(i.totalPrice)),
        const Divider(),
        Row(
          children: [
            Expanded(
              child: TextField(
                controller: _code,
                textCapitalization: TextCapitalization.characters,
                decoration: const InputDecoration(
                  label: TrText('Tens um cupão?'),
                  isDense: true,
                ),
              ),
            ),
            const SizedBox(width: 8),
            TextButton(
              onPressed: () {
                final code = _code.text.trim();
                ref.read(couponCodeProvider.notifier).state = code.isEmpty
                    ? null
                    : code;
              },
              child: const TrText('Aplicar'),
            ),
          ],
        ),
        const SizedBox(height: 8),
        quote.when(
          loading: () => const LinearProgressIndicator(),
          error: (e, _) => TrText(
            serverMessage(e),
            style: const TextStyle(color: AppColors.error),
          ),
          data: (q) => Column(
            children: [
              _row('Subtotal', formatMt(q.subtotal)),
              _row('Entrega', formatMt(q.deliveryFee)),
              if (q.deliveryKm != null || q.surcharges.isNotEmpty)
                TrText(
                  [
                    if (q.deliveryKm != null) '≈ ${q.deliveryKm} km',
                    for (final w in q.surcharges) tr(context, w),
                  ].join(' · '),
                  style: TextStyle(fontSize: 11, color: AppColors.textHint),
                ),
              if (q.discount > 0)
                _row(
                  'Cupão ${q.code ?? ''}',
                  '-${formatMt(q.discount)}',
                  color: AppColors.success,
                ),
              const Divider(),
              _row('Total', formatMt(q.total), bold: true),
            ],
          ),
        ),
      ],
    );
  }
}

/// The message raised by the database, without the exception wrapper.
String serverMessage(Object e) {
  final text = e.toString();
  final match = RegExp(r'message: (.*?), code:').firstMatch(text);
  return match?.group(1) ?? text.replaceFirst('Exception: ', '');
}
