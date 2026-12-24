import 'package:banca_app/core/l10n/tr.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_client.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/app_snackbar.dart';
import '../../../core/widgets/empty_state.dart';
import '../data/coupons_api.dart';
import '../../../core/widgets/shimmer_loading.dart';

/// Centro de Cupões: discover, save and copy codes.
class CouponsScreen extends ConsumerWidget {
  const CouponsScreen({super.key});

  Future<void> _toggle(
    BuildContext context,
    WidgetRef ref,
    String id,
    bool saved,
  ) async {
    try {
      final table = ApiClient.client.from('saved_coupons');
      if (saved) {
        await table.delete().eq('coupon_id', id);
      } else {
        await table.upsert({
          'coupon_id': id,
          'user_id': ApiClient.auth.currentUser!.id,
        });
      }
      ref.invalidate(savedCouponsProvider);
    } catch (_) {
      if (context.mounted) {
        AppSnackbar.info(context, 'Inicie sessão para guardar cupões.');
      }
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final coupons = ref.watch(openCouponsProvider);
    final saved = ref.watch(savedCouponsProvider).valueOrNull ?? const {};

    return Scaffold(
      appBar: AppBar(title: const TrText('Centro de Cupões')),
      body: Column(
        children: [
          Container(
            width: double.infinity,
            margin: const EdgeInsets.fromLTRB(16, 12, 16, 0),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppColors.primarySurface,
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Row(
              children: [
                Icon(Icons.redeem, color: AppColors.primary),
                SizedBox(width: 10),
                Expanded(
                  child: TrText(
                    'Primeira compra? Use o código BEMVINDO e ganhe 10% (até 100 MT).',
                    style: TextStyle(fontWeight: FontWeight.w600),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: coupons.when(
              loading: () => const ListShimmer(),
              error: (e, _) =>
                  const Center(child: TrText('Não foi possível carregar.')),
              data: (list) => list.isEmpty
                  ? const EmptyState(
                      icon: Icons.local_offer_outlined,
                      title: 'Sem cupões neste momento',
                      subtitle: 'As promoções aparecem aqui quando começarem.',
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.all(16),
                      itemCount: list.length,
                      itemBuilder: (context, i) {
                        final c = list[i];
                        final isSaved = saved.contains(c['id']);
                        final store =
                            (c['seller_profile'] as Map?)?['full_name']
                                as String?;
                        return Card(
                          child: Padding(
                            padding: const EdgeInsets.all(16),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Expanded(
                                      child: TrText(
                                        couponHeadline(c),
                                        style: const TextStyle(
                                          fontSize: 20,
                                          fontWeight: FontWeight.w800,
                                          color: AppColors.primary,
                                        ),
                                      ),
                                    ),
                                    IconButton(
                                      tooltip: tr(context, 'Guardar'),
                                      icon: Icon(
                                        isSaved
                                            ? Icons.bookmark
                                            : Icons.bookmark_border,
                                      ),
                                      onPressed: () => _toggle(
                                        context,
                                        ref,
                                        c['id'] as String,
                                        isSaved,
                                      ),
                                    ),
                                  ],
                                ),
                                TrText(
                                  c['seller_id'] == null
                                      ? 'Cupão BANCA'
                                      : 'Só na loja ${store ?? ''}'.trim(),
                                ),
                                const SizedBox(height: 4),
                                TrText(
                                  couponTerms(c),
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: AppColors.textSecondary,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                OutlinedButton.icon(
                                  icon: const Icon(Icons.copy, size: 16),
                                  label: TrText(c['code'] as String),
                                  onPressed: () {
                                    Clipboard.setData(
                                      ClipboardData(text: c['code'] as String),
                                    );
                                    AppSnackbar.success(
                                      context,
                                      'Código copiado',
                                    );
                                  },
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
            ),
          ),
        ],
      ),
    );
  }
}
