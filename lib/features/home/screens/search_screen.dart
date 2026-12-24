import 'package:banca_app/core/l10n/tr.dart';
import 'package:flutter/material.dart';
import 'package:banca_app/core/widgets/error_state.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../core/providers/cart_provider.dart';
import '../../../core/providers/product_provider.dart';
import '../../../core/providers/search_history_provider.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/design_tokens.dart';
import '../../../core/widgets/app_snackbar.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/product_card.dart';
import '../../../core/widgets/shimmer_loading.dart';

import 'package:banca_app/core/data/categories.dart';

class SearchScreen extends ConsumerStatefulWidget {
  const SearchScreen({super.key});

  @override
  ConsumerState<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends ConsumerState<SearchScreen> {
  final _searchController = TextEditingController();
  String? _selectedCategoryId;
  double? _minPrice;
  double? _maxPrice;
  double? _minRating;
  bool _inStockOnly = false;
  bool _onSale = false;
  String _sortBy = 'relevance';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  ProductSearchParams get _params => ProductSearchParams(
    query: _searchController.text.isEmpty ? null : _searchController.text,
    categoryId: _selectedCategoryId,
    minPrice: _minPrice,
    maxPrice: _maxPrice,
    minRating: _minRating,
    sortBy: _sortBy == 'relevance' ? null : _sortBy,
    inStockOnly: _inStockOnly,
    onSale: _onSale,
  );

  /// Com filtros activos mostram-se resultados mesmo sem texto: escolher uma
  /// categoria e ver o histórico de pesquisas era um beco sem saída.
  bool get _showResults =>
      _searchController.text.isNotEmpty || _params.hasFilters;

  void _showFilters() {
    double? tempMin = _minPrice;
    double? tempMax = _maxPrice;
    double? tempRating = _minRating;
    String? tempCategory = _selectedCategoryId;
    bool tempStock = _inStockOnly;
    bool tempSale = _onSale;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.xl)),
      ),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setModalState) {
            return SingleChildScrollView(
              padding: EdgeInsets.fromLTRB(
                16,
                20,
                16,
                MediaQuery.of(ctx).viewInsets.bottom + 20,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      TrText(
                        'Filtros',
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      TextButton(
                        onPressed: () {
                          setModalState(() {
                            tempMin = null;
                            tempMax = null;
                            tempRating = null;
                            tempCategory = null;
                            tempStock = false;
                            tempSale = false;
                          });
                        },
                        child: const TrText('Limpar'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  TrText(
                    'Categoria',
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      FilterChip(
                        label: const TrText('Todas'),
                        selected: tempCategory == null,
                        onSelected: (_) =>
                            setModalState(() => tempCategory = null),
                      ),
                      ...appCategories.map(
                        (cat) => FilterChip(
                          label: TrText(cat.name),
                          selected: tempCategory == cat.id,
                          onSelected: (_) =>
                              setModalState(() => tempCategory = cat.id),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  TrText(
                    'Faixa de Preço (MT)',
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(
                            hint: TrText('Mín'),
                            border: OutlineInputBorder(),
                            contentPadding: EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 10,
                            ),
                          ),
                          controller: TextEditingController(
                            text: tempMin?.toStringAsFixed(0) ?? '',
                          ),
                          onChanged: (v) => tempMin = double.tryParse(v),
                        ),
                      ),
                      const Padding(
                        padding: EdgeInsets.symmetric(horizontal: 8),
                        child: TrText('—'),
                      ),
                      Expanded(
                        child: TextField(
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(
                            hint: TrText('Máx'),
                            border: OutlineInputBorder(),
                            contentPadding: EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 10,
                            ),
                          ),
                          controller: TextEditingController(
                            text: tempMax?.toStringAsFixed(0) ?? '',
                          ),
                          onChanged: (v) => tempMax = double.tryParse(v),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  TrText(
                    'Avaliação mínima',
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: List.generate(
                      5,
                      (i) => GestureDetector(
                        onTap: () => setModalState(() {
                          tempRating = tempRating == (i + 1).toDouble()
                              ? null
                              : (i + 1).toDouble();
                        }),
                        child: Padding(
                          padding: const EdgeInsets.only(right: 4),
                          child: Icon(
                            (i + 1) <= (tempRating ?? 0)
                                ? Icons.star
                                : Icons.star_border,
                            color: AppColors.rating,
                            size: 32,
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const TrText('Só com stock'),
                    value: tempStock,
                    onChanged: (v) => setModalState(() => tempStock = v),
                  ),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const TrText('Só com desconto'),
                    value: tempSale,
                    onChanged: (v) => setModalState(() => tempSale = v),
                  ),
                  const SizedBox(height: 24),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: () {
                        setState(() {
                          _minPrice = tempMin;
                          _maxPrice = tempMax;
                          _minRating = tempRating;
                          _selectedCategoryId = tempCategory;
                          _inStockOnly = tempStock;
                          _onSale = tempSale;
                        });
                        Navigator.pop(ctx);
                      },
                      child: const TrText('Aplicar Filtros'),
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final searchResults = ref.watch(productSearchProvider(_params));

    return Scaffold(
      appBar: AppBar(
        title: TextField(
          controller: _searchController,
          autofocus: true,
          onChanged: (_) => setState(() {}),
          onSubmitted: (query) {
            if (query.trim().isNotEmpty) {
              ref.read(searchHistoryProvider.notifier).addSearch(query.trim());
            }
          },
          textInputAction: TextInputAction.search,
          style: AppText.body,
          // O campo usa a caixa do tema (fundo, cantos, contorno). Antes
          // tinha todos os contornos desligados e flutuava na barra, sem
          // nada que dissesse onde escrever.
          decoration: InputDecoration(
            hintText: 'Pesquisar produtos...',
            isDense: true,
            prefixIcon: const Icon(Icons.search),
            suffixIcon: _searchController.text.isNotEmpty
                ? IconButton(
                    tooltip: 'Limpar',
                    onPressed: () {
                      _searchController.clear();
                      setState(() {});
                    },
                    icon: const Icon(Icons.clear),
                  )
                : null,
          ),
        ),
        actions: [
          IconButton(
            onPressed: _showFilters,
            tooltip: tr(context, 'Filtros'),
            icon: Badge(
              isLabelVisible: _params.hasFilters,
              child: const Icon(Icons.tune),
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          if (_showResults)
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.gutter,
                vertical: AppSpacing.sm,
              ),
              child: Row(
                children: [
                  TrText('Ordenar: ', style: AppText.small),
                  const SizedBox(width: AppSpacing.xs),
                  DropdownButton<String>(
                    value: _sortBy,
                    underline: const SizedBox(),
                    style: AppText.body,
                    items: const [
                      DropdownMenuItem(
                        value: 'relevance',
                        child: TrText('Relevância'),
                      ),
                      DropdownMenuItem(
                        value: 'price_asc',
                        child: TrText('Preço: menor'),
                      ),
                      DropdownMenuItem(
                        value: 'price_desc',
                        child: TrText('Preço: maior'),
                      ),
                      DropdownMenuItem(
                        value: 'rating',
                        child: TrText('Avaliação'),
                      ),
                      DropdownMenuItem(
                        value: 'newest',
                        child: TrText('Mais recente'),
                      ),
                    ],
                    onChanged: (v) => setState(() => _sortBy = v!),
                  ),
                ],
              ),
            ),
          if (!_showResults)
            Expanded(
              child: _SearchHistory(
                onSelect: (query) {
                  _searchController.text = query;
                  _searchController.selection = TextSelection.fromPosition(
                    TextPosition(offset: query.length),
                  );
                  setState(() {});
                },
              ),
            )
          else
            Expanded(
              child: searchResults.when(
                loading: () => Padding(
                  padding: const EdgeInsets.all(16),
                  child: ProductGridShimmer(
                    count: MediaQuery.of(context).size.width > 600 ? 6 : 4,
                  ),
                ),
                error: (e, _) => ErrorState(
                  error: e,
                  onRetry: () => ref.invalidate(productSearchProvider(_params)),
                ),
                data: (products) {
                  if (products.isEmpty) {
                    return EmptyState(
                      icon: Icons.search_off,
                      title: 'Nenhum resultado',
                      subtitle: 'Tente palavras-chave diferentes\nou ajuste os filtros',
                    );
                  }
                  return GridView.builder(
                    padding: const EdgeInsets.all(16),
                    gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: MediaQuery.of(context).size.width > 600
                          ? 3
                          : 2,
                      childAspectRatio: 0.62,
                      crossAxisSpacing: 12,
                      mainAxisSpacing: 12,
                    ),
                    itemCount: products.length,
                    itemBuilder: (context, index) {
                      final product = products[index];
                      return ProductCard(
                        product: product,
                        onTap: () => context.push('/product/${product.id}'),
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
                  );
                },
              ),
            ),
        ],
      ),
    );
  }
}

class _SearchHistory extends ConsumerWidget {
  final Function(String) onSelect;

  const _SearchHistory({required this.onSelect});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final history = ref.watch(searchHistoryProvider);

    if (history.isEmpty) {
      return ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const SizedBox(height: 20),
          Center(
            child: Column(
              children: [
                Icon(Icons.search, size: 48, color: AppColors.textHint),
                SizedBox(height: 12),
                TrText(
                  'Pesquise por produtos',
                  style: TextStyle(
                    fontSize: 16,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 32),
          TrText(
            'Sugestões Populares',
            style: GoogleFonts.plusJakartaSans(
              fontSize: 16,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _SuggestionChip(label: 'Ténis', onTap: () => onSelect('Ténis')),
              _SuggestionChip(
                label: 'Capulana',
                onTap: () => onSelect('Capulana'),
              ),
              _SuggestionChip(
                label: 'Samsung',
                onTap: () => onSelect('Samsung'),
              ),
              _SuggestionChip(
                label: 'Mochila',
                onTap: () => onSelect('Mochila'),
              ),
              _SuggestionChip(
                label: 'Camiseta',
                onTap: () => onSelect('Camiseta'),
              ),
              _SuggestionChip(
                label: 'Relógio',
                onTap: () => onSelect('Relógio'),
              ),
            ],
          ),
        ],
      );
    }

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            TrText(
              'Pesquisas Recentes',
              style: GoogleFonts.plusJakartaSans(
                fontSize: 16,
                fontWeight: FontWeight.w700,
              ),
            ),
            TextButton(
              onPressed: () =>
                  ref.read(searchHistoryProvider.notifier).clearHistory(),
              child: const TrText('Limpar'),
            ),
          ],
        ),
        ...history.map(
          (query) => ListTile(
            leading: Icon(Icons.history, color: AppColors.textHint, size: 20),
            title: TrText(query, style: const TextStyle(fontSize: 14)),
            trailing: IconButton(
              icon: Icon(Icons.close, size: 16, color: AppColors.textHint),
              onPressed: () =>
                  ref.read(searchHistoryProvider.notifier).removeSearch(query),
            ),
            contentPadding: EdgeInsets.zero,
            onTap: () => onSelect(query),
          ),
        ),
      ],
    );
  }
}

class _SuggestionChip extends StatelessWidget {
  final String label;
  final VoidCallback onTap;

  const _SuggestionChip({required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return ActionChip(
      label: TrText(label),
      onPressed: onTap,
      backgroundColor: AppColors.primarySurface,
      labelStyle: AppText.label.copyWith(color: AppColors.primary),
      shape: const RoundedRectangleBorder(borderRadius: AppRadius.pillAll),
      side: BorderSide.none,
    );
  }
}
