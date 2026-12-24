import 'package:banca_app/core/l10n/tr.dart';
import 'package:flutter/material.dart';
import 'package:banca_app/core/widgets/error_state.dart';
import 'package:banca_app/core/theme/design_tokens.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../core/models/product.dart';
import '../../../core/providers/cart_provider.dart';
import '../../../core/utils/share.dart';
import '../../../core/widgets/app_snackbar.dart';
import '../../../core/network/api_client.dart';
import '../../../core/providers/product_provider.dart';
import '../../../core/providers/review_provider.dart';
import '../../../core/providers/wishlist_provider.dart';
import '../../../core/providers/auth_provider.dart';
import '../../../core/providers/recently_viewed_provider.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/login_required_dialog.dart';
import '../../../core/widgets/price_tag.dart';
import '../../../core/widgets/rating_stars.dart';
import '../../../core/widgets/shimmer_loading.dart';

class ProductDetailScreen extends ConsumerStatefulWidget {
  final String productId;

  const ProductDetailScreen({super.key, required this.productId});

  @override
  ConsumerState<ProductDetailScreen> createState() =>
      _ProductDetailScreenState();
}

class _ProductDetailScreenState extends ConsumerState<ProductDetailScreen> {
  int _quantity = 1;
  int _currentImage = 0;
  bool _viewed = false;
  String? _variant;

  /// Adds the chosen option to the cart; says what is missing otherwise.
  bool _addToCart(Product product) {
    if (product.variants.isNotEmpty && _variant == null) {
      AppSnackbar.error(context, 'Escolha um tamanho ou cor.');
      return false;
    }
    try {
      ref
          .read(cartProvider.notifier)
          .addItem(product, quantity: _quantity, variant: _variant);
      return true;
    } on StateError catch (e) {
      AppSnackbar.error(context, e.message);
      return false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final productAsync = ref.watch(productDetailProvider(widget.productId));
    final isWishlisted = ref.watch(isWishlistedProvider(widget.productId));

    return productAsync.when(
      loading: () => Scaffold(
        appBar: AppBar(),
        body: const SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ShimmerLoading(height: 320, borderRadius: 0),
              Padding(
                padding: EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    ShimmerLoading(height: 24, width: 250),
                    SizedBox(height: 12),
                    ShimmerLoading(height: 16, width: 150),
                    SizedBox(height: 12),
                    ShimmerLoading(height: 28, width: 120),
                    SizedBox(height: 20),
                    ShimmerLoading(height: 1),
                    SizedBox(height: 16),
                    ShimmerLoading(height: 14, width: 280),
                    SizedBox(height: 10),
                    ShimmerLoading(height: 14, width: 200),
                    SizedBox(height: 20),
                    ShimmerLoading(height: 80),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
      error: (e, _) => Scaffold(
        appBar: AppBar(),
        body: ErrorState(
          error: e,
          onRetry: () =>
              ref.invalidate(productDetailProvider(widget.productId)),
        ),
      ),
      data: (product) {
        if (product == null) {
          return Scaffold(
            appBar: AppBar(),
            body: const Center(child: TrText('Produto não encontrado')),
          );
        }

        WidgetsBinding.instance.addPostFrameCallback((_) {
          ref.read(recentlyViewedProvider.notifier).addProduct(product);
          if (!_viewed) {
            _viewed = true;
            ApiClient.client
                .rpc('bump_product_view', params: {'p_product': product.id})
                .then((_) {}, onError: (_) {});
          }
        });

        return Scaffold(
          backgroundColor: AppColors.background,
          appBar: AppBar(
            // opened from a shared link there is nothing to go back to
            leading: Navigator.canPop(context)
                ? null
                : IconButton(
                    onPressed: () => context.go('/'),
                    icon: const Icon(Icons.home_outlined),
                  ),
            actions: [
              IconButton(
                tooltip: tr(context, 'Partilhar no WhatsApp'),
                onPressed: () async {
                  var opened = false;
                  try {
                    opened = await shareOnWhatsApp(
                      '${product.name} - ${product.formattedPrice}\n${productLink(product.id)}',
                    );
                  } catch (_) {}
                  if (!opened && context.mounted) {
                    AppSnackbar.error(
                      context,
                      'Não foi possível abrir o WhatsApp.',
                    );
                  }
                },
                icon: const Icon(Icons.share_outlined),
              ),
              IconButton(
                onPressed: () => ref
                    .read(wishlistProvider.notifier)
                    .toggle(widget.productId),
                icon: Icon(
                  isWishlisted ? Icons.favorite : Icons.favorite_outline,
                  color: isWishlisted ? AppColors.error : null,
                ),
              ),
            ],
          ),
          body: Column(
            children: [
              Expanded(
                child: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Hero(
                        tag: 'product-image-${product.id}',
                        child: SizedBox(
                          height: 320,
                          child: PageView.builder(
                            itemCount: product.imageUrls.length,
                            onPageChanged: (i) =>
                                setState(() => _currentImage = i),
                            itemBuilder: (context, index) {
                              return Container(
                                color: AppColors.surfaceVariant,
                                child: CachedNetworkImage(
                                  imageUrl: product.imageUrls[index],
                                  fit: BoxFit.cover,
                                  placeholder: (_, __) => const Center(
                                    child: SizedBox(
                                      width: 32,
                                      height: 32,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                      ),
                                    ),
                                  ),
                                  errorWidget: (_, __, ___) => Center(
                                    child: Icon(
                                      Icons.image,
                                      size: 64,
                                      color: AppColors.textHint,
                                    ),
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
                      ),
                      if (product.imageUrls.length > 1)
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 10),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: List.generate(
                              product.imageUrls.length,
                              (i) => AnimatedContainer(
                                duration: const Duration(milliseconds: 250),
                                width: i == _currentImage ? 24 : 8,
                                height: 8,
                                margin: const EdgeInsets.symmetric(
                                  horizontal: 3,
                                ),
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(4),
                                  color: i == _currentImage
                                      ? AppColors.primary
                                      : AppColors.border,
                                ),
                              ),
                            ),
                          ),
                        ),
                      Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              product.name,
                              style: GoogleFonts.plusJakartaSans(
                                fontSize: AppFontSize.headline,
                                fontWeight: FontWeight.w800,
                                color: AppColors.textPrimary,
                                letterSpacing: -0.3,
                                height: 1.2,
                              ),
                            ),
                            const SizedBox(height: 8),
                            RatingStars(
                              rating: product.rating,
                              reviewCount: product.reviewCount,
                              size: 18,
                            ),
                            const SizedBox(height: 12),
                            Row(
                              children: [
                                PriceTag(
                                  price: product.price,
                                  originalPrice: product.originalPrice,
                                  fontSize: AppFontSize.display,
                                ),
                                if (product.discountPercent != null) ...[
                                  const SizedBox(width: 10),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 4,
                                    ),
                                    decoration: BoxDecoration(
                                      color: AppColors.primarySurface,
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: TrText(
                                      '-${product.discountPercent}%',
                                      style: GoogleFonts.plusJakartaSans(
                                        fontSize: 14,
                                        fontWeight: FontWeight.w700,
                                        color: AppColors.primary,
                                      ),
                                    ),
                                  ),
                                ],
                              ],
                            ),
                            const SizedBox(height: 20),
                            Container(
                              padding: const EdgeInsets.all(14),
                              decoration: BoxDecoration(
                                color: AppColors.surface,
                                borderRadius: AppRadius.lgAll,
                                border: Border.all(color: AppColors.border),
                              ),
                              child: Column(
                                children: [
                                  Row(
                                    children: [
                                      Container(
                                        padding: const EdgeInsets.all(8),
                                        decoration: BoxDecoration(
                                          color: AppColors.primarySurface,
                                          borderRadius: BorderRadius.circular(
                                            10,
                                          ),
                                        ),
                                        child: const Icon(
                                          Icons.local_shipping_outlined,
                                          size: 18,
                                          color: AppColors.primary,
                                        ),
                                      ),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            TrText(
                                              'Entrega estimada',
                                              style: GoogleFonts.inter(
                                                fontSize: 12,
                                                color: AppColors.textSecondary,
                                              ),
                                            ),
                                            const SizedBox(height: 2),
                                            TrText(
                                              '${product.deliveryDaysMin}–${product.deliveryDaysMax} dias úteis em ${product.deliveryCity}',
                                              style: GoogleFonts.inter(
                                                fontSize: 14,
                                                fontWeight: FontWeight.w600,
                                                color: AppColors.textPrimary,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                  const Padding(
                                    padding: EdgeInsets.symmetric(vertical: 10),
                                    child: Divider(height: 1),
                                  ),
                                  InkWell(
                                    onTap: () => context.push(
                                      '/store/${product.sellerId}',
                                    ),
                                    child: Row(
                                      children: [
                                        Container(
                                          padding: const EdgeInsets.all(8),
                                          decoration: BoxDecoration(
                                            color: AppColors.secondary
                                                .withValues(alpha: 0.1),
                                            borderRadius: BorderRadius.circular(
                                              10,
                                            ),
                                          ),
                                          child: const Icon(
                                            Icons.storefront_outlined,
                                            size: 18,
                                            color: AppColors.secondary,
                                          ),
                                        ),
                                        const SizedBox(width: 12),
                                        Expanded(
                                          child: Row(
                                            children: [
                                              TrText(
                                                product.sellerName,
                                                style: GoogleFonts.inter(
                                                  fontSize: 14,
                                                  fontWeight: FontWeight.w600,
                                                  color: AppColors.textPrimary,
                                                ),
                                              ),
                                              if (product.sellerVerified) ...[
                                                const SizedBox(width: 4),
                                                const Icon(
                                                  Icons.verified,
                                                  size: 16,
                                                  color: AppColors.verified,
                                                ),
                                              ],
                                            ],
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            if (product.variants.isNotEmpty) ...[
                              const SizedBox(height: 16),
                              const TrText('Tamanho ou cor'),
                              const SizedBox(height: 8),
                              Wrap(
                                spacing: 8,
                                runSpacing: 8,
                                children: [
                                  for (final v in product.variants)
                                    ChoiceChip(
                                      label: Text(v.name),
                                      selected: _variant == v.name,
                                      onSelected: v.stock > 0
                                          ? (_) => setState(
                                              () => _variant = v.name,
                                            )
                                          : null,
                                    ),
                                ],
                              ),
                            ],
                            const SizedBox(height: 12),
                            OutlinedButton.icon(
                              onPressed: () {
                                final auth = ref.read(authProvider);
                                if (!auth.isAuthenticated) {
                                  LoginRequiredDialog.show(
                                    context,
                                    message: 'Crie uma conta para falar com o vendedor.',
                                  );
                                  return;
                                }
                                if (auth.user?.id == product.sellerId) {
                                  context.push('/chats');
                                  return;
                                }
                                context.push(
                                  '/chat/${product.id}/${auth.user!.id}',
                                );
                              },
                              icon: const Icon(Icons.chat_bubble_outline),
                              label: const TrText('Perguntar ao vendedor'),
                            ),
                            const SizedBox(height: 20),
                            Text(
                              product.description,
                              style: TextStyle(
                                fontSize: 14,
                                color: AppColors.textSecondary,
                                height: 1.6,
                              ),
                            ),
                            const SizedBox(height: 20),
                            FutureBuilder<Map<String, dynamic>>(
                              future: ApiClient.client
                                  .from('seller_profile')
                                  .select(
                                    'store_name, returns_accepted, return_window_days, return_policy',
                                  )
                                  .eq('profile_id', product.sellerId)
                                  .single(),
                              builder: (context, snapshot) {
                                if (!snapshot.hasData)
                                  return const SizedBox.shrink();
                                final policy = snapshot.data!;
                                final accepted =
                                    policy['returns_accepted'] as bool? ?? true;
                                final days =
                                    policy['return_window_days'] as int? ?? 7;
                                return Container(
                                  width: double.infinity,
                                  padding: const EdgeInsets.all(14),
                                  decoration: BoxDecoration(
                                    color: AppColors.surface,
                                    borderRadius: AppRadius.lgAll,
                                    border: Border.all(color: AppColors.border),
                                  ),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        children: [
                                          const Icon(
                                            Icons.assignment_return_outlined,
                                            color: AppColors.primary,
                                          ),
                                          const SizedBox(width: 8),
                                          TrText(
                                            'Política de devolução',
                                            style: GoogleFonts.plusJakartaSans(
                                              fontWeight: FontWeight.w800,
                                            ),
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 6),
                                      TrText(
                                        accepted
                                            ? 'Pedidos de devolução até $days dias após a entrega.'
                                            : 'Esta loja não aceita pedidos de devolução.',
                                        style: const TextStyle(
                                          fontSize: AppFontSize.body,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                      const SizedBox(height: 5),
                                      Text(
                                        policy['return_policy']?.toString() ??
                                            '',
                                        style: TextStyle(
                                          fontSize: 12,
                                          height: 1.45,
                                          color: AppColors.textSecondary,
                                        ),
                                      ),
                                    ],
                                  ),
                                );
                              },
                            ),
                            const SizedBox(height: 20),
                            _ReviewsSection(productId: widget.productId),
                            const SizedBox(height: 24),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              Container(
                padding: EdgeInsets.fromLTRB(
                  16,
                  12,
                  16,
                  12 + MediaQuery.of(context).padding.bottom,
                ),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(AppRadius.xl),
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.08),
                      blurRadius: 16,
                      offset: const Offset(0, -4),
                    ),
                  ],
                ),
                child: Row(
                  children: [
                    Container(
                      decoration: BoxDecoration(
                        border: Border.all(color: AppColors.border),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          InkWell(
                            onTap: _quantity > 1
                                ? () => setState(() => _quantity--)
                                : null,
                            borderRadius: AppRadius.mdAll,
                            child: SizedBox(
                              width: 38,
                              height: 38,
                              child: Center(
                                child: Icon(
                                  Icons.remove,
                                  size: 18,
                                  color: _quantity > 1
                                      ? AppColors.textPrimary
                                      : AppColors.textHint,
                                ),
                              ),
                            ),
                          ),
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 10),
                            child: TrText(
                              '$_quantity',
                              style: GoogleFonts.plusJakartaSans(
                                fontSize: 16,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          InkWell(
                            onTap: () => setState(() => _quantity++),
                            borderRadius: AppRadius.mdAll,
                            child: const SizedBox(
                              width: 38,
                              height: 38,
                              child: Center(child: Icon(Icons.add, size: 18)),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () {
                          final authState = ref.read(authProvider);
                          if (authState.isGuest && !authState.isAuthenticated) {
                            LoginRequiredDialog.show(
                              context,
                              message: 'Crie uma conta para adicionar produtos ao carrinho.',
                            );
                            return;
                          }
                          if (!_addToCart(product)) return;
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: const TrText('Adicionado ao carrinho!'),
                              backgroundColor: AppColors.success,
                              behavior: SnackBarBehavior.floating,
                              shape: RoundedRectangleBorder(
                                borderRadius: AppRadius.mdAll,
                              ),
                              duration: const Duration(seconds: 1),
                            ),
                          );
                        },
                        icon: const Icon(
                          Icons.shopping_cart_outlined,
                          size: 18,
                        ),
                        label: const TrText('Carrinho'),
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(
                            borderRadius: AppRadius.mdAll,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: () {
                          final authState = ref.read(authProvider);
                          if (authState.isGuest && !authState.isAuthenticated) {
                            LoginRequiredDialog.show(
                              context,
                              message: 'Crie uma conta para comprar produtos.',
                            );
                            return;
                          }
                          if (!_addToCart(product)) return;
                          context.push('/checkout');
                        },
                        icon: const Icon(Icons.flash_on_rounded, size: 18),
                        label: const TrText('Comprar'),
                        style: ElevatedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(
                            borderRadius: AppRadius.mdAll,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _ReviewsSection extends ConsumerWidget {
  final String productId;

  const _ReviewsSection({required this.productId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final reviewsAsync = ref.watch(productReviewsProvider(productId));

    return reviewsAsync.when(
      loading: () => const SizedBox.shrink(),
      error: (_, __) => const SizedBox.shrink(),
      data: (reviews) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Divider(),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                TrText(
                  'Avaliações (${reviews.length})',
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: AppFontSize.title,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textPrimary,
                    letterSpacing: -0.2,
                  ),
                ),
                TextButton(
                  onPressed: () =>
                      context.push('/reviews/$productId?name=Produto'),
                  child: const TrText('Avaliar e comentar'),
                ),
              ],
            ),
            const SizedBox(height: 8),
            ...reviews
                .take(3)
                .map(
                  (review) => Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        borderRadius: AppRadius.mdAll,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              TrText(
                                review.userName,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w600,
                                  fontSize: AppFontSize.body,
                                ),
                              ),
                              const Spacer(),
                              ...List.generate(
                                5,
                                (i) => Icon(
                                  i < review.rating
                                      ? Icons.star
                                      : Icons.star_border,
                                  size: 14,
                                  color: AppColors.rating,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          TrText(
                            review.comment,
                            style: TextStyle(
                              fontSize: AppFontSize.body,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
          ],
        );
      },
    );
  }
}
