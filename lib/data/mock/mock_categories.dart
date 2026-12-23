import 'package:flutter/material.dart';

import '../../core/models/category.dart';
import '../../core/theme/app_colors.dart';

/// As categorias da plataforma.
///
/// Os `id` são os valores que a coluna `product.category` aceita. A tabela tem
/// uma restrição CHECK fechada — 'moda', 'eletronicos', 'casa', 'beleza',
/// 'outros' — por isso qualquer outro id faz a publicação de um produto falhar
/// na base de dados.
///
/// Havia aqui oito categorias com ids '1' a '8', incluindo Desporto,
/// Alimentação e Livros. Mostrá-las era prometer ao vendedor uma gaveta onde
/// ele não consegue pôr nada. Quando a plataforma quiser mais, acrescentam-se
/// aqui e na restrição, pela mesma ordem.
final List<Category> mockCategories = [
  const Category(
    id: 'moda',
    assetPath: 'assets/categories/moda.png',
    name: 'Moda',
    icon: Icons.checkroom,
    color: AppColors.catFashion,
  ),
  const Category(
    id: 'eletronicos',
    assetPath: 'assets/categories/eletronicos.png',
    name: 'Eletrónicos',
    icon: Icons.devices,
    color: AppColors.catElectronics,
  ),
  const Category(
    id: 'casa',
    assetPath: 'assets/categories/casa.png',
    name: 'Casa',
    icon: Icons.home_outlined,
    color: AppColors.catHome,
  ),
  const Category(
    id: 'beleza',
    assetPath: 'assets/categories/beleza.png',
    name: 'Beleza',
    icon: Icons.spa,
    color: AppColors.catBeauty,
  ),
  const Category(
    id: 'outros',
    assetPath: 'assets/categories/outros.png',
    name: 'Outros',
    icon: Icons.more_horiz,
    color: AppColors.catMore,
  ),
];

/// Os valores que a base de dados aceita, para validar antes de escrever.
const Set<String> categoriasValidas = {
  'moda',
  'eletronicos',
  'casa',
  'beleza',
  'outros',
};
