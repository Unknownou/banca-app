import 'package:banca_app/core/l10n/tr.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:cached_network_image/cached_network_image.dart';

import '../models/product.dart';
import '../theme/app_colors.dart';
import '../theme/design_tokens.dart';
import 'price_tag.dart';
import 'rating_stars.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../providers/auth_provider.dart';
import '../providers/wishlist_provider.dart';
import 'login_required_dialog.dart';

class ProductCard extends StatelessWidget {
  final Product product;
  final VoidCallback? onTap;
  final VoidCallback? onAddToCart;
  final String? heroTag;

  const ProductCard({
    super.key,
    required this.product,
    this.onTap,
    this.onAddToCart,
    this.heroTag,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surface,
      borderRadius: AppRadius.lgAll,
      elevation: 0,
      child: Container(
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: AppRadius.lgAll,
          boxShadow: AppShadows.card,
        ),
        child: InkWell(
          onTap: onTap,
          borderRadius: AppRadius.lgAll,
          splashColor: AppColors.primary.withValues(alpha: 0.08),
          highlightColor: AppColors.primary.withValues(alpha: 0.04),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Stack(
                children: [
                  Hero(
                    tag: heroTag ?? 'product-image-${product.id}',
                    child: ClipRRect(
                      borderRadius: const BorderRadius.vertical(
                        top: Radius.circular(AppRadius.lg),
                      ),
                      child: AspectRatio(
                        aspectRatio: 1,
                        child: Container(
                          color: AppColors.surfaceVariant,
                          child: product.imageUrls.isNotEmpty
                              ? CachedNetworkImage(
                                  memCacheWidth: 500,
                                  imageUrl: product.imageUrls.first,
                                  fit: BoxFit.cover,
                                  placeholder: (_, __) => const Center(
                                    child: SizedBox(
                                      width: 24,
                                      height: 24,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                      ),
                                    ),
                                  ),
                                  errorWidget: (_, __, ___) => Icon(
                                    Icons.image,
                                    size: 48,
                                    color: AppColors.textHint,
                                  ),
                                )
                              : Icon(
                                  Icons.image,
                                  size: 48,
                                  color: AppColors.textHint,
                                ),
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    top: _FavoriteButton.recuo,
                    right: _FavoriteButton.recuo,
                    child: _FavoriteButton(productId: product.id),
                  ),
                  if (product.discountPercent != null)
                    Positioned(
                      top: AppSpacing.sm,
                      left: AppSpacing.sm,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.sm,
                          vertical: AppSpacing.xs,
                        ),
                        decoration: const BoxDecoration(
                          color: AppColors.discount,
                          borderRadius: AppRadius.smAll,
                        ),
                        child: TrText(
                          '-${product.discountPercent}%',
                          style: AppText.smallStrong.copyWith(
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ),
                  if (onAddToCart != null)
                    Positioned(
                      bottom: AppSpacing.sm,
                      right: AppSpacing.sm,
                      child: Semantics(
                        button: true,
                        label: 'Adicionar ${product.name} ao carrinho',
                        child: Material(
                          color: AppColors.primary,
                          borderRadius: AppRadius.mdAll,
                          elevation: 2,
                          child: InkWell(
                            onTap: () {
                              HapticFeedback.lightImpact();
                              // a size or colour is chosen on the product page
                              if (product.variants.isNotEmpty) {
                                onTap?.call();
                              } else {
                                // the cart needs an account, as on the product page
                                final auth = ProviderScope.containerOf(
                                  context,
                                  listen: false,
                                ).read(authProvider);
                                if (auth.isGuest && !auth.isAuthenticated) {
                                  LoginRequiredDialog.show(
                                    context,
                                    message: 'Crie uma conta para adicionar produtos ao carrinho.',
                                  );
                                  return;
                                }
                                onAddToCart?.call();
                              }
                            },
                            borderRadius: AppRadius.mdAll,
                            child: const Padding(
                              padding: EdgeInsets.all(AppSpacing.md),
                              child: Icon(
                                Icons.add_shopping_cart,
                                color: Colors.white,
                                size: AppSizes.iconMd,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  if (product.stock == 0)
                    Positioned.fill(
                      child: ClipRRect(
                        borderRadius: const BorderRadius.vertical(
                          top: Radius.circular(AppRadius.lg),
                        ),
                        child: Container(
                          color: AppColors.textPrimary.withValues(alpha: 0.55),
                          child: const Center(
                            child: TrText(
                              'ESGOTADO',
                              style: TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w700,
                                fontSize: 14,
                                letterSpacing: 1,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.all(AppSpacing.md),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      TrText(
                        product.name,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: AppText.label.copyWith(height: 1.3),
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      PriceTag(
                        price: product.price,
                        originalPrice: product.originalPrice,
                      ),
                      const Spacer(),
                      RatingStars(
                        rating: product.rating,
                        reviewCount: product.reviewCount,
                        size: AppFontSize.small,
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _FavoriteButton extends ConsumerWidget {
  final String productId;

  const _FavoriteButton({required this.productId});

  /// O círculo que se vê.
  static const double circulo = 34;

  /// Quanto o botão ocupa em toque: o mínimo para um dedo.
  static const double alvo = AppSizes.touch;

  /// Quanto o botão tem de recuar para o círculo ficar a [AppSpacing.sm] do
  /// canto da imagem, apesar de a área de toque ser maior do que ele.
  static const double recuo = AppSpacing.sm - (alvo - circulo) / 2;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final liked = ref.watch(isWishlistedProvider(productId));
    // Antes era um IconButton com `VisualDensity.compact`, que lhe encolhia a
    // área de toque para ~34 px: o círculo branco era o próprio botão. Aqui o
    // círculo é só o desenho e o toque ocupa 48.
    return Semantics(
      button: true,
      toggled: liked,
      label: tr(context, 'Favoritos'),
      child: SizedBox(
        key: const Key('favorite-button'),
        width: alvo,
        height: alvo,
        child: InkResponse(
          onTap: () => ref.read(wishlistProvider.notifier).toggle(productId),
          radius: alvo / 2,
          child: Center(
            child: Container(
              width: circulo,
              height: circulo,
              decoration: const BoxDecoration(
                color: Colors.white,
                shape: BoxShape.circle,
              ),
              child: Icon(
                liked ? Icons.favorite : Icons.favorite_outline,
                size: AppSizes.iconMd,
                color: liked ? AppColors.error : AppColors.textSecondary,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
