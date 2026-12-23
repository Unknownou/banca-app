import 'package:banca_app/core/l10n/tr.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../core/providers/product_provider.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/app_snackbar.dart';
import '../../../core/widgets/empty_state.dart';

class SellerProductsScreen extends ConsumerWidget {
  const SellerProductsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final productsAsync = ref.watch(mySellerProductsProvider);

    return Scaffold(
      appBar: AppBar(title: const TrText('Os Meus Produtos')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => context.push('/seller/products/add'),
        icon: const Icon(Icons.add),
        label: const TrText('Novo Produto'),
      ),
      body: productsAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: TrText('Erro: $e')),
        data: (products) {
          if (products.isEmpty) {
            return EmptyState(
              icon: Icons.inventory_2_outlined,
              title: 'Nenhum produto ainda',
              subtitle: 'Comece a vender adicionando\no seu primeiro produto',
              actionLabel: 'Adicionar Produto',
              onAction: () => context.push('/seller/products/add'),
            );
          }
          return ListView.separated(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 80),
            itemCount: products.length,
            separatorBuilder: (_, __) => const SizedBox(height: 10),
            itemBuilder: (context, index) {
              final product = products[index];
              return GestureDetector(
                onTap: () =>
                    context.push('/seller/products/edit/${product.id}'),
                child: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(14),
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
                          // Guarda contra produto sem fotos: na base de dados
                          // `photos` pode vir vazio, e `.first` rebentava a
                          // lista inteira com RangeError.
                          child: product.imageUrls.isEmpty
                              ? const Icon(
                                  Icons.image,
                                  color: AppColors.textHint,
                                )
                              : CachedNetworkImage(
                                  imageUrl: product.imageUrls.first,
                                  fit: BoxFit.cover,
                                  errorWidget: (_, __, ___) => const Icon(
                                    Icons.image,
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
                            TrText(
                              product.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: GoogleFonts.plusJakartaSans(
                                fontWeight: FontWeight.w700,
                                fontSize: 14,
                              ),
                            ),
                            const SizedBox(height: 4),
                            TrText(
                              product.formattedPrice,
                              style: GoogleFonts.plusJakartaSans(
                                color: AppColors.primary,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Row(
                              children: [
                                if (product.stock <= 5)
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 6,
                                      vertical: 2,
                                    ),
                                    margin: const EdgeInsets.only(right: 6),
                                    decoration: BoxDecoration(
                                      color: product.stock == 0
                                          ? AppColors.error.withValues(
                                              alpha: 0.1,
                                            )
                                          : AppColors.warning.withValues(
                                              alpha: 0.1,
                                            ),
                                      borderRadius: BorderRadius.circular(4),
                                    ),
                                    child: TrText(
                                      product.stock == 0
                                          ? 'Esgotado'
                                          : 'Stock baixo',
                                      style: TextStyle(
                                        fontSize: 10,
                                        fontWeight: FontWeight.w600,
                                        color: product.stock == 0
                                            ? AppColors.error
                                            : AppColors.warning,
                                      ),
                                    ),
                                  ),
                                TrText(
                                  'Stock: ${product.stock}',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: product.stock <= 5
                                        ? (product.stock == 0
                                              ? AppColors.error
                                              : AppColors.warning)
                                        : AppColors.textHint,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      Column(
                        children: [
                          GestureDetector(
                            onTap: () async {
                              try {
                                final actions = ref.read(productActionsProvider);
                                await actions.toggleActive(product.id);
                                if (context.mounted) {
                                  product.isActive
                                      ? AppSnackbar.warning(
                                          context,
                                          'Produto desactivado',
                                        )
                                      : AppSnackbar.success(
                                          context,
                                          'Produto activado',
                                        );
                                }
                              } catch (error) {
                                if (context.mounted) {
                                  AppSnackbar.info(
                                    context,
                                    error.toString().replaceFirst('Exception: ', ''),
                                  );
                                }
                              }
                            },
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: product.isActive
                                    ? AppColors.success.withValues(alpha: 0.1)
                                    : AppColors.textHint.withValues(alpha: 0.1),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: TrText(
                                product.isActive ? 'Activo' : 'Inactivo',
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                  color: product.isActive
                                      ? AppColors.success
                                      : AppColors.textHint,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 8),
                          GestureDetector(
                            onTap: () => _confirmDelete(
                              context,
                              ref,
                              product.id,
                              product.name,
                            ),
                            child: const Icon(
                              Icons.delete_outline,
                              size: 20,
                              color: AppColors.error,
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
        },
      ),
    );
  }

  void _confirmDelete(
    BuildContext context,
    WidgetRef ref,
    String productId,
    String name,
  ) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const TrText('Eliminar Produto'),
        content: TrText('Tem certeza que deseja eliminar "$name"?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const TrText('Cancelar'),
          ),
          TextButton(
            onPressed: () async {
              Navigator.pop(ctx);
              try {
                final actions = ref.read(productActionsProvider);
                await actions.deleteProduct(productId);
                if (context.mounted) {
                  AppSnackbar.success(context, 'Produto eliminado');
                }
              } catch (error) {
                if (context.mounted) {
                  AppSnackbar.info(
                    context,
                    error.toString().replaceFirst('Exception: ', ''),
                  );
                }
              }
            },
            style: TextButton.styleFrom(foregroundColor: AppColors.error),
            child: const TrText('Eliminar'),
          ),
        ],
      ),
    );
  }
}
