import 'product.dart';

/// A variant is stored as one name ("40 · Preto"), so size and colour can be
/// shown and chosen apart without the database knowing about either.
const variantSeparator = ' · ';

const colourOptions = [
  'Preto',
  'Branco',
  'Cinzento',
  'Azul',
  'Azul escuro',
  'Vermelho',
  'Verde',
  'Amarelo',
  'Laranja',
  'Rosa',
  'Roxo',
  'Castanho',
  'Bege',
  'Dourado',
  'Prateado',
  'Multicor',
];

const _clothes = ['PP', 'P', 'M', 'G', 'GG', 'XGG'];
final _shoes = [for (var n = 35; n <= 46; n++) '$n'];
const _volumes = ['30 ml', '50 ml', '100 ml', '250 ml', '500 ml', '1 L'];
const _storage = ['32 GB', '64 GB', '128 GB', '256 GB', '512 GB', '1 TB'];

/// Sizes suggested for a category; the seller may still write another.
List<String> sizeOptions(String category) => switch (category) {
  'moda' || 'desporto' => [..._clothes, ..._shoes],
  'brinquedos' => [
    '0-3 meses',
    '3-6 meses',
    '6-12 meses',
    '1-2 anos',
    '3-4 anos',
    '5-6 anos',
    '7-8 anos',
    '9-10 anos',
    '11-12 anos',
    for (var n = 18; n <= 34; n++) '$n',
  ],
  'acessorios' || 'artesanato' => ['Único', 'P', 'M', 'G'],
  'eletronicos' || 'computadores' => _storage,
  'alimentacao' => [
    '250 g',
    '500 g',
    '1 kg',
    '5 kg',
    '10 kg',
    '25 kg',
    '330 ml',
    '500 ml',
    '1 L',
    '5 L',
  ],
  'beleza' || 'saude' => _volumes,
  'livros' || 'servicos' => const [],
  _ => ['P', 'M', 'G'],
};

/// The size and the colour inside a variant name; empty when it has none.
({String size, String colour}) splitVariant(String name) {
  final cut = name.indexOf(variantSeparator);
  if (cut >= 0) {
    return (
      size: name.substring(0, cut),
      colour: name.substring(cut + variantSeparator.length),
    );
  }
  final isColour = colourOptions.any(
    (c) => c.toLowerCase() == name.toLowerCase(),
  );
  return isColour ? (size: '', colour: name) : (size: name, colour: '');
}

String joinVariant(String size, String colour) => [
  size.trim(),
  colour.trim(),
].where((p) => p.isNotEmpty).join(variantSeparator);

/// The seller's rows as variants; null when a row is incomplete or repeated,
/// or when only some rows have a size (or a colour).
List<ProductVariant>? buildVariants(
  List<({String size, String colour, String quantity})> rows,
) {
  final out = <ProductVariant>[];
  final seen = <String>{};
  if ({for (final r in rows) r.size.trim().isEmpty}.length > 1 ||
      {for (final r in rows) r.colour.trim().isEmpty}.length > 1) {
    return null;
  }
  for (final r in rows) {
    final name = joinVariant(r.size, r.colour);
    final stock = int.tryParse(r.quantity.trim());
    if (name.isEmpty || name.length > 40 || stock == null) return null;
    if (stock < 0 || stock > 99999 || !seen.add(name.toLowerCase())) {
      return null;
    }
    out.add(ProductVariant(name: name, stock: stock));
  }
  return out.length > 30 ? null : out;
}
