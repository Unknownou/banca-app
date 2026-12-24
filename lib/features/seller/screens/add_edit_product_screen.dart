import '../../../core/errors/friendly_error.dart';

import 'dart:typed_data';

import 'package:banca_app/core/l10n/tr.dart';
import 'package:flutter/material.dart';
import 'package:banca_app/core/widgets/error_state.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';

import '../../../core/models/product.dart';
import '../../../core/models/variant_options.dart';
import '../../../core/providers/product_provider.dart';
import '../../../data/di/repositories_module.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/validators.dart';
import '../../../core/widgets/app_snackbar.dart';

import 'package:banca_app/core/data/categories.dart';

String formatVariants(List<ProductVariant> variants) =>
    variants.map((v) => '${v.name}:${v.stock}').join(', ');

/// The fields of one size and colour with its quantity.
class _VariantRow {
  _VariantRow([ProductVariant? v])
    : size = TextEditingController(
        text: v == null ? '' : splitVariant(v.name).size,
      ),
      colour = TextEditingController(
        text: v == null ? '' : splitVariant(v.name).colour,
      ),
      quantity = TextEditingController(text: v == null ? '' : '${v.stock}');

  final TextEditingController size;
  final TextEditingController colour;
  final TextEditingController quantity;

  void dispose() {
    size.dispose();
    colour.dispose();
    quantity.dispose();
  }
}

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
  final List<_VariantRow> _rows = [];
  final _weightController = TextEditingController(text: '1');
  String _selectedCategoryId = 'moda';
  bool _isLoading = false;
  bool _initialized = false;
  // what the form was opened with, to tell an edit from a sale made meanwhile
  String _openedStock = '';
  String _openedVariants = '';

  // the three slots: an address already saved, or a photo just picked
  final List<String?> _savedPhotos = List.filled(3, null);
  final List<Uint8List?> _newPhotos = List.filled(3, null);

  bool get _hasPhoto =>
      _savedPhotos.any((p) => p != null) || _newPhotos.any((p) => p != null);

  Future<void> _pickPhoto(int slot) async {
    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.photo_library_outlined),
              title: const TrText('Escolher do telemóvel'),
              onTap: () => Navigator.pop(ctx, ImageSource.gallery),
            ),
            ListTile(
              leading: const Icon(Icons.photo_camera_outlined),
              title: const TrText('Tirar fotografia'),
              onTap: () => Navigator.pop(ctx, ImageSource.camera),
            ),
          ],
        ),
      ),
    );
    if (source == null) return;
    try {
      // resized so uploads stay small on mobile data
      final file = await ImagePicker().pickImage(
        source: source,
        maxWidth: 1200,
        imageQuality: 80,
      );
      if (file == null) return;
      final bytes = await file.readAsBytes();
      if (mounted) setState(() => _newPhotos[slot] = bytes);
    } catch (_) {
      if (mounted) {
        AppSnackbar.error(context, 'Não foi possível abrir a fotografia.');
      }
    }
  }

  bool get isEditing => widget.productId != null;

  @override
  void dispose() {
    _nameController.dispose();
    _descriptionController.dispose();
    _priceController.dispose();
    _originalPriceController.dispose();
    _stockController.dispose();
    for (final row in _rows) {
      row.dispose();
    }
    _weightController.dispose();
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
    _rows.addAll(product.variants.map(_VariantRow.new));
    _openedStock = _stockController.text;
    _openedVariants = formatVariants(product.variants);
    _weightController.text = product.weightKg.toString();
    _selectedCategoryId = product.categoryId;
    for (var i = 0; i < 3 && i < product.imageUrls.length; i++) {
      _savedPhotos[i] = product.imageUrls[i];
    }
  }

  List<ProductVariant>? _variants() => buildVariants([
    for (final r in _rows)
      (size: r.size.text, colour: r.colour.text, quantity: r.quantity.text),
  ]);

  // with sizes or colours the total is the sum of their quantities
  void _sumStock() {
    if (_rows.isEmpty) return;
    _stockController.text =
        '${_rows.fold(0, (sum, r) => sum + (int.tryParse(r.quantity.text) ?? 0))}';
  }

  Widget _suggest(
    TextEditingController controller,
    String label,
    List<String> options,
  ) => TextFormField(
    controller: controller,
    decoration: InputDecoration(
      label: TrText(label),
      suffixIcon: options.isEmpty
          ? null
          : PopupMenuButton<String>(
              icon: const Icon(Icons.arrow_drop_down),
              onSelected: (v) => controller.text = v,
              itemBuilder: (_) => [
                for (final o in options)
                  PopupMenuItem(value: o, child: Text(o)),
              ],
            ),
    ),
  );

  Widget _variantFields() => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      const TrText('Tamanhos e cores (opcional)'),
      for (final row in _rows)
        Padding(
          key: ObjectKey(row),
          padding: const EdgeInsets.only(top: 10),
          child: Column(
            children: [
              Row(
                children: [
                  Expanded(
                    child: _suggest(
                      row.size,
                      'Tamanho',
                      sizeOptions(_selectedCategoryId),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(child: _suggest(row.colour, 'Cor', colourOptions)),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: row.quantity,
                      decoration: const InputDecoration(
                        label: TrText('Quantidade'),
                      ),
                      keyboardType: TextInputType.number,
                      onChanged: (_) => _sumStock(),
                    ),
                  ),
                  IconButton(
                    tooltip: tr(context, 'Remover'),
                    icon: const Icon(Icons.close),
                    onPressed: () => setState(() {
                      _rows.remove(row);
                      // disposed once the fields are off the screen
                      WidgetsBinding.instance.addPostFrameCallback(
                        (_) => row.dispose(),
                      );
                      _sumStock();
                    }),
                  ),
                ],
              ),
            ],
          ),
        ),
      TextButton.icon(
        onPressed: _rows.length >= 30
            ? null
            : () => setState(() {
                _rows.add(_VariantRow());
                _sumStock();
              }),
        icon: const Icon(Icons.add),
        label: const TrText('Adicionar tamanho ou cor'),
      ),
    ],
  );

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    if (!_hasPhoto) {
      AppSnackbar.error(context, 'Adicione pelo menos uma foto do produto.');
      return;
    }

    setState(() => _isLoading = true);

    try {
      final actions = ref.read(productActionsProvider);
      final price = double.parse(_priceController.text);
      final originalPrice = _originalPriceController.text.isNotEmpty
          ? double.parse(_originalPriceController.text)
          : null;
      final variants = _variants();
      if (variants == null) {
        AppSnackbar.error(
          context,
          'Preencha os mesmos campos em todas as linhas, sem repetir.',
        );
        return;
      }
      final stock = variants.isEmpty
          ? int.tryParse(_stockController.text) ?? 0
          : variants.fold(0, (sum, v) => sum + v.stock);
      final weight = double.parse(_weightController.text.replaceAll(',', '.'));

      final repo = ref.read(productRepositoryProvider);
      for (var i = 0; i < 3; i++) {
        final bytes = _newPhotos[i];
        if (bytes == null) continue;
        _savedPhotos[i] = await repo.uploadPhoto(bytes);
        _newPhotos[i] = null; // not uploaded again if saving has to be retried
      }
      final photos = _savedPhotos.whereType<String>().toList();

      if (isEditing) {
        final existing = await ref
            .read(productRepositoryProvider)
            .getById(widget.productId!);
        if (existing == null) throw Exception('Produto não encontrado');
        // untouched quantities keep the current values, not the ones from
        // when the form was opened
        final untouched =
            _stockController.text == _openedStock &&
            formatVariants(variants) == _openedVariants;

        await actions.updateProduct(
          existing.copyWith(
            name: _nameController.text,
            description: _descriptionController.text,
            price: price,
            originalPrice: originalPrice,
            categoryId: _selectedCategoryId,
            stock: untouched ? existing.stock : stock,
            variants: untouched ? existing.variants : variants,
            weightKg: weight,
            imageUrls: [...photos, ...existing.imageUrls.skip(3)],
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
            imageUrls: photos,
            categoryId: _selectedCategoryId,
            sellerId: '',
            sellerName: '',
            stock: stock,
            variants: variants,
            weightKg: weight,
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
        AppSnackbar.error(context, friendlyError(e));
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
          body: ErrorState(
            error: e,
            onRetry: () =>
                ref.invalidate(productDetailProvider(widget.productId!)),
          ),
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
                    for (var i = 0; i < 3; i++) ...[
                      _PhotoBox(
                        url: _savedPhotos[i],
                        bytes: _newPhotos[i],
                        onTap: _isLoading ? null : () => _pickPhoto(i),
                        onRemove: _isLoading
                            ? null
                            : () => setState(() {
                                _savedPhotos[i] = null;
                                _newPhotos[i] = null;
                              }),
                      ),
                      const SizedBox(width: 10),
                    ],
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
              const SizedBox(height: 14),
              TextFormField(
                controller: _stockController,
                readOnly: _rows.isNotEmpty,
                decoration: InputDecoration(
                  label: const TrText('Stock disponível'),
                  helperText: _rows.isEmpty
                      ? null
                      : tr(context, 'Soma das quantidades em baixo'),
                ),
                keyboardType: TextInputType.number,
                validator: (v) => _rows.isEmpty ? Validators.stock(v) : null,
                autovalidateMode: AutovalidateMode.onUserInteraction,
              ),
              const SizedBox(height: 14),
              _variantFields(),
              const SizedBox(height: 14),
              TextFormField(
                controller: _weightController,
                decoration: const InputDecoration(
                  label: TrText('Peso com embalagem (kg)'),
                ),
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                validator: (v) {
                  final kg = double.tryParse((v ?? '').replaceAll(',', '.'));
                  return kg == null || kg <= 0 || kg > 1000
                      ? 'Indique o peso em kg'
                      : null;
                },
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
                        'A BANCA cobra 10% de comissão sobre cada venda',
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

class _PhotoBox extends StatelessWidget {
  final String? url;
  final Uint8List? bytes;
  final VoidCallback? onTap;
  final VoidCallback? onRemove;

  const _PhotoBox({this.url, this.bytes, this.onTap, this.onRemove});

  @override
  Widget build(BuildContext context) {
    final image = bytes != null
        ? Image.memory(bytes!, fit: BoxFit.cover)
        : url != null
        ? Image.network(
            url!,
            fit: BoxFit.cover,
            errorBuilder: (_, _, _) => const Icon(Icons.broken_image_outlined),
          )
        : null;
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 100,
        height: 100,
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          border: Border.all(color: AppColors.border),
          borderRadius: BorderRadius.circular(12),
          color: AppColors.surfaceVariant,
        ),
        child: image == null
            ? Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.add_a_photo_outlined, color: AppColors.textHint),
                  SizedBox(height: 4),
                  TrText(
                    'Adicionar',
                    style: TextStyle(fontSize: 10, color: AppColors.textHint),
                  ),
                ],
              )
            : Stack(
                fit: StackFit.expand,
                children: [
                  image,
                  Positioned(
                    top: 0,
                    right: 0,
                    child: IconButton.filled(
                      iconSize: 14,
                      style: IconButton.styleFrom(
                        backgroundColor: Colors.black54,
                      ),
                      onPressed: onRemove,
                      icon: const Icon(Icons.close, color: Colors.white),
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}
