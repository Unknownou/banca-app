import '../widgets/banner_slot.dart';

import 'package:banca_app/core/l10n/tr.dart';
import 'package:flutter/material.dart';
import 'package:banca_app/core/widgets/error_state.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/providers/cart_provider.dart';
import '../../../core/providers/product_provider.dart';
import '../../../core/theme/design_tokens.dart';
import '../../../core/widgets/app_snackbar.dart';
import '../../../core/widgets/category_strip.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/product_card.dart';
import '../../../core/widgets/shimmer_loading.dart';

import 'package:banca_app/core/data/categories.dart';

import '../widgets/sponsored_banner.dart';

class CategoryScreen extends ConsumerStatefulWidget {
  /// A categoria com que o ecrã abre, vinda de `/categories?categoria=<id>`.
  ///
  /// Tocar numa categoria no ecrã inicial levava a `/categories` sem dizer
  /// qual: aterrava-se sempre em "Todos os produtos". Tocava-se numa gaveta e
  /// abria-se outra.
  final String? categoriaInicial;

  const CategoryScreen({super.key, this.categoriaInicial});

  @override
  ConsumerState<CategoryScreen> createState() => _CategoryScreenState();
}

class _CategoryScreenState extends ConsumerState<CategoryScreen> {
  String? _selectedCategoryId;

  @override
  void initState() {
    super.initState();
    // Só aceita um id que exista mesmo. Um `?categoria=` escrito à mão não
    // pode deixar o ecrã a filtrar por uma categoria que não há, com o título
    // a dizer "Todos os produtos" e a lista vazia.
    final pedida = widget.categoriaInicial;
    if (pedida != null && appCategories.any((c) => c.id == pedida)) {
      _selectedCategoryId = pedida;
    }
  }

  String get _headerTitle {
    if (_selectedCategoryId == null) return 'Todos os produtos';
    final cat = appCategories.where((c) => c.id == _selectedCategoryId);
    return cat.isNotEmpty ? cat.first.name : 'Todos os produtos';
  }

  @override
  Widget build(BuildContext context) {
    // Lê do repositório, não dos produtos inventados: com o Supabase ligado,
    // este ecrã mostrava um catálogo que não existe.
    final produtosAsync = ref.watch(productsProvider);

    return Scaffold(
      appBar: AppBar(title: const TrText('Categorias')),
      body: Column(
        children: [
          const SizedBox(height: AppSpacing.md),
          CategoryStrip(
            categories: appCategories,
            selectedId: _selectedCategoryId,
            onSelected: (cat) {
              setState(() {
                _selectedCategoryId = _selectedCategoryId == cat.id
                    ? null
                    : cat.id;
              });
            },
          ),
          const SizedBox(height: AppSpacing.md),
          const Divider(height: 1),
          const SponsoredBanner(placement: 'category'),
          BannerSlot(
            key: ValueKey(_selectedCategoryId),
            position: 'category',
            category: _selectedCategoryId,
            ratio: 16 / 6,
          ),
          Expanded(
            child: produtosAsync.when(
              loading: () => const Padding(
                padding: AppSpacing.card,
                child: ProductGridShimmer(count: 2),
              ),
              error: (e, _) => ErrorState(
                error: e,
                onRetry: () => ref.invalidate(productsProvider),
              ),
              data: (todos) {
                final filteredProducts = _selectedCategoryId == null
                    ? todos
                    : todos
                          .where((p) => p.categoryId == _selectedCategoryId)
                          .toList();

                return Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(
                        AppSpacing.gutter,
                        AppSpacing.lg,
                        AppSpacing.gutter,
                        AppSpacing.sm,
                      ),
                      child: Row(
                        children: [
                          TrText(_headerTitle, style: AppText.title),
                          const SizedBox(width: AppSpacing.sm),
                          TrText(
                            '(${filteredProducts.length})',
                            style: AppText.bodyMuted,
                          ),
                        ],
                      ),
                    ),
                    Expanded(
                      child: filteredProducts.isEmpty
                          ? EmptyState(
                              icon: Icons.category_outlined,
                              title: 'Nenhum produto',
                              subtitle:
                                  'Nenhum produto encontrado\nnesta categoria',
                            )
                          : GridView.builder(
                              padding: AppSpacing.card,
                              gridDelegate:
                                  SliverGridDelegateWithFixedCrossAxisCount(
                                    crossAxisCount:
                                        MediaQuery.of(context).size.width > 600
                                        ? 3
                                        : 2,
                                    childAspectRatio: 0.62,
                                    crossAxisSpacing: AppSpacing.md,
                                    mainAxisSpacing: AppSpacing.md,
                                  ),
                              itemCount: filteredProducts.length,
                              itemBuilder: (context, index) {
                                final product = filteredProducts[index];
                                return ProductCard(
                                  product: product,
                                  onTap: () =>
                                      context.push('/product/${product.id}'),
                                  onAddToCart: product.stock > 0
                                      ? () {
                                          ref
                                              .read(cartProvider.notifier)
                                              .addItem(product);
                                          AppSnackbar.success(
                                            context,
                                            '${product.name} adicionado',
                                          );
                                        }
                                      : null,
                                );
                              },
                            ),
                    ),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
