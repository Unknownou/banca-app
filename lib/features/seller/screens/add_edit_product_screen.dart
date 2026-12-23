import 'package:banca_app/core/l10n/tr.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../core/models/product.dart';
import '../../../core/providers/product_provider.dart';
import '../../../data/di/repositories_module.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/validators.dart';
import '../../../core/widgets/app_snackbar.dart';

import 'package:banca_app/core/data/categories.dart';

class AddEditProductScreen extends ConsumerStatefulWidget {
  final String? productId;

  const AddEditProductScreen({super.key, this.productId});

  @override
  ConsumerState<AddEditProductScreen> createState() =>
      _AddEditProductScreenState();
}

class _AddEditProductScreenState extends ConsumerState<AddEditProductScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _priceController = TextEditingController();
  final _originalPriceController = TextEditingController();
  final _stockController = TextEditingController();
  String _selectedCategoryId = 'moda';
  bool _isLoading = false;
  bool _initialized = false;

  bool get isEditing => widget.productId != null;

  @override
  void dispose() {
    _nameController.dispose();
    _descriptionController.dispose();
    _priceController.dispose();
    _originalPriceController.dispose();
    _stockController.dispose();
    super.dispose();
  }

  void _initFromProduct(Product product) {
    if (_initialized) return;
    _initialized = true;
    _nameController.text = product.name;
    _descriptionController.text = product.description;
    _priceController.text = product.price.toStringAsFixed(0);
    if (product.originalPrice != null) {
      _originalPriceController.text = product.originalPrice!.toStringAsFixed(0);
    }
    _stockController.text = product.stock.toString();
    _selectedCategoryId = product.categoryId;
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);

    try {
      final actions = ref.read(productActionsProvider);
      final price = double.parse(_priceController.text);
      final originalPrice = _originalPriceController.text.isNotEmpty
          ? double.parse(_originalPriceController.text)
          : null;
      final stock = int.tryParse(_stockController.text) ?? 0;

      if (isEditing) {
        final existing = await ref
            .read(productRepositoryProvider)
            .getById(widget.productId!);
        if (existing == null) throw Exception('Produto não encontrado');

        await actions.updateProduct(
          existing.copyWith(
            name: _nameController.text,
            description: _descriptionController.text,
            price: price,
            originalPrice: originalPrice,
            categoryId: _selectedCategoryId,
            stock: stock,
          ),
        );
      } else {
        await actions.addProduct(
          Product(
            id: '',
            name: _nameController.text,
            description: _descriptionController.text,
            price: price,
            originalPrice: originalPrice,
            imageUrls: [
              'https://picsum.photos/seed/${DateTime.now().millisecondsSinceEpoch}/400/400',
            ],
            categoryId: _selectedCategoryId,
            sellerId: '',
            sellerName: '',
            stock: stock,
            createdAt: DateTime.now(),
          ),
        );
      }

      if (mounted) {
        AppSnackbar.success(
          context,
          isEditing ? 'Produto actualizado!' : 'Produto adicionado!',
        );
        Navigator.pop(context);
      }
    } catch (e) {
      if (mounted) {
        AppSnackbar.error(context, 'Erro: $e');
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (isEditing) {
      final productAsync = ref.watch(productDetailProvider(widget.productId!));
      return productAsync.when(
        loading: () => Scaffold(
          appBar: AppBar(title: const TrText('Editar Produto')),
          body: const Center(child: CircularProgressIndicator()),
        ),
        error: (e, _) => Scaffold(
          appBar: AppBar(title: const TrText('Editar Produto')),
          body: Center(child: TrText('Erro: $e')),
        ),
        data: (product) {
          if (product == null) {
            return Scaffold(
              appBar: AppBar(title: const TrText('Editar Produto')),
              body: const Center(child: TrText('Produto não encontrado')),
            );
          }
          _initFromProduct(product);
          return _buildForm();
        },
      );
    }
    return _buildForm();
  }

  Widget _buildForm() {
    return Scaffold(
      appBar: AppBar(
        title: TrText(isEditing ? 'Editar Produto' : 'Novo Produto'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TrText(
                'Fotos do Produto',
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 10),
              SizedBox(
                height: 100,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  children: [
                    _AddPhotoBox(),
                    const SizedBox(width: 10),
                    _AddPhotoBox(),
                    const SizedBox(width: 10),
                    _AddPhotoBox(),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              TextFormField(
                controller: _nameController,
                decoration: const InputDecoration(
                  label: TrText('Nome do Produto'),
                  hint: TrText('Ex: Ténis Esportivos Nike'),
                ),
                validator: (v) => Validators.minLength(v, 3, 'Nome'),
                autovalidateMode: AutovalidateMode.onUserInteraction,
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _descriptionController,
                decoration: const InputDecoration(
                  label: TrText('Descrição'),
                  hint: TrText('Descreva o seu produto...'),
                ),
                maxLines: 4,
                validator: (v) => Validators.minLength(v, 10, 'Descrição'),
                autovalidateMode: AutovalidateMode.onUserInteraction,
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _priceController,
                      decoration: const InputDecoration(
                        label: TrText('Preço (MT)'),
                        prefixText: 'MT ',
                      ),
                      keyboardType: TextInputType.number,
                      validator: Validators.price,
                      autovalidateMode: AutovalidateMode.onUserInteraction,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: TextFormField(
                      controller: _originalPriceController,
                      decoration: const InputDecoration(
                        label: TrText('Preço Original (MT)'),
                        prefixText: 'MT ',
                      ),
                      keyboardType: TextInputType.number,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _stockController,
                decoration: const InputDecoration(
                  label: TrText('Stock disponível'),
                ),
                keyboardType: TextInputType.number,
                validator: Validators.stock,
                autovalidateMode: AutovalidateMode.onUserInteraction,
              ),
              const SizedBox(height: 14),
              DropdownButtonFormField<String>(
                value: _selectedCategoryId,
                decoration: const InputDecoration(label: TrText('Categoria')),
                items: appCategories
                    .map(
                      (c) =>
                          DropdownMenuItem(value: c.id, child: TrText(c.name)),
                    )
                    .toList(),
                onChanged: (v) => setState(() => _selectedCategoryId = v!),
              ),
              const SizedBox(height: 20),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppColors.primarySurface,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Row(
                  children: [
                    Icon(
                      Icons.info_outline,
                      color: AppColors.primary,
                      size: 18,
                    ),
                    SizedBox(width: 8),
                    Expanded(
                      child: TrText(
                        'A BANCA cobra 15% de comissão sobre cada venda',
                        style: TextStyle(
                          fontSize: 12,
                          color: AppColors.primary,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _isLoading ? null : _save,
                  child: _isLoading
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : TrText(
                          isEditing ? 'Guardar Alterações' : 'Publicar Produto',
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

class _AddPhotoBox extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () {},
      child: Container(
        width: 100,
        height: 100,
        decoration: BoxDecoration(
          border: Border.all(color: AppColors.border, style: BorderStyle.solid),
          borderRadius: BorderRadius.circular(12),
          color: AppColors.surfaceVariant,
        ),
        child: const Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.add_a_photo_outlined, color: AppColors.textHint),
            SizedBox(height: 4),
            TrText(
              'Adicionar',
              style: TextStyle(fontSize: 10, color: AppColors.textHint),
            ),
          ],
        ),
      ),
    );
  }
}
