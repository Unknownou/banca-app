import 'package:banca_app/core/l10n/tr.dart';
import 'package:flutter/material.dart';

import '../../../core/models/product.dart';
import '../../../core/models/variant_options.dart';

/// Size and colour chosen apart; reports the variant once both are known.
class VariantPicker extends StatefulWidget {
  const VariantPicker({
    super.key,
    required this.variants,
    required this.onChanged,
  });
  final List<ProductVariant> variants;
  final ValueChanged<String?> onChanged;

  @override
  State<VariantPicker> createState() => _VariantPickerState();
}

class _VariantPickerState extends State<VariantPicker> {
  String? _size;
  String? _colour;

  bool _inStock(String? size, String? colour) => widget.variants.any((v) {
    final p = splitVariant(v.name);
    return v.stock > 0 &&
        (size == null || p.size == size) &&
        (colour == null || p.colour == colour);
  });

  void _report() {
    for (final v in widget.variants) {
      final p = splitVariant(v.name);
      if (v.stock > 0 &&
          p.size == (_size ?? '') &&
          p.colour == (_colour ?? '')) {
        return widget.onChanged(v.name);
      }
    }
    widget.onChanged(null);
  }

  Widget _group(
    String label,
    Set<String> options,
    String? selected,
    bool Function(String) enabled,
    void Function(String) choose,
  ) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      TrText(label),
      const SizedBox(height: 8),
      Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          for (final o in options)
            ChoiceChip(
              label: Text(o),
              selected: selected == o,
              onSelected: enabled(o)
                  ? (_) {
                      setState(() => choose(o));
                      _report();
                    }
                  : null,
            ),
        ],
      ),
      const SizedBox(height: 12),
    ],
  );

  @override
  Widget build(BuildContext context) {
    final parts = [for (final v in widget.variants) splitVariant(v.name)];
    final sizes = {for (final p in parts) p.size}..remove('');
    final colours = {for (final p in parts) p.colour}..remove('');
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (sizes.isNotEmpty)
          _group('Tamanho', sizes, _size, (s) => _inStock(s, null), (s) {
            _size = s;
            if (_colour != null && !_inStock(s, _colour)) _colour = null;
          }),
        if (colours.isNotEmpty)
          _group('Cor', colours, _colour, (c) => _inStock(_size, c), (c) {
            _colour = c;
          }),
      ],
    );
  }
}
