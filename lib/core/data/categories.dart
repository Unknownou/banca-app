import 'package:flutter/material.dart';

import '../models/category.dart';
import '../theme/app_colors.dart';

/// The platform's categories. The ids are the values accepted by the
/// `product.category` check constraint; each has a 3D illustration.
final List<Category> appCategories = [
  const Category(
    id: 'moda',
    name: 'Moda',
    icon: Icons.checkroom,
    color: AppColors.catFashion,
    assetPath: 'assets/categories/moda.png',
  ),
  const Category(
    id: 'eletronicos',
    name: 'Eletrónicos',
    icon: Icons.devices,
    color: AppColors.catElectronics,
    assetPath: 'assets/categories/eletronicos.png',
  ),
  const Category(
    id: 'computadores',
    name: 'Computadores',
    icon: Icons.laptop,
    color: AppColors.catElectronics,
    assetPath: 'assets/categories/computadores.png',
  ),
  const Category(
    id: 'casa',
    name: 'Casa',
    icon: Icons.home_outlined,
    color: AppColors.catHome,
    assetPath: 'assets/categories/casa.png',
  ),
  const Category(
    id: 'beleza',
    name: 'Beleza',
    icon: Icons.spa,
    color: AppColors.catBeauty,
    assetPath: 'assets/categories/beleza.png',
  ),
  const Category(
    id: 'saude',
    name: 'Saúde',
    icon: Icons.medical_services,
    color: AppColors.catSports,
    assetPath: 'assets/categories/saude.png',
  ),
  const Category(
    id: 'alimentacao',
    name: 'Alimentação',
    icon: Icons.restaurant,
    color: AppColors.catFood,
    assetPath: 'assets/categories/alimentacao.png',
  ),
  const Category(
    id: 'desporto',
    name: 'Desporto',
    icon: Icons.sports_soccer,
    color: AppColors.catSports,
    assetPath: 'assets/categories/desporto.png',
  ),
  const Category(
    id: 'brinquedos',
    name: 'Crianças',
    icon: Icons.toys,
    color: AppColors.catFashion,
    assetPath: 'assets/categories/brinquedos.png',
  ),
  const Category(
    id: 'livros',
    name: 'Livros',
    icon: Icons.menu_book,
    color: AppColors.catBooks,
    assetPath: 'assets/categories/livros.png',
  ),
  const Category(
    id: 'automoveis',
    name: 'Automóveis',
    icon: Icons.directions_car,
    color: AppColors.catElectronics,
    assetPath: 'assets/categories/automoveis.png',
  ),
  const Category(
    id: 'construcao',
    name: 'Construção',
    icon: Icons.construction,
    color: AppColors.catBooks,
    assetPath: 'assets/categories/construcao.png',
  ),
  const Category(
    id: 'agricultura',
    name: 'Agricultura',
    icon: Icons.agriculture,
    color: AppColors.catFood,
    assetPath: 'assets/categories/agricultura.png',
  ),
  const Category(
    id: 'animais',
    name: 'Animais',
    icon: Icons.pets,
    color: AppColors.catHome,
    assetPath: 'assets/categories/animais.png',
  ),
  const Category(
    id: 'acessorios',
    name: 'Acessórios',
    icon: Icons.watch,
    color: AppColors.catBeauty,
    assetPath: 'assets/categories/acessorios.png',
  ),
  const Category(
    id: 'artesanato',
    name: 'Artesanato',
    icon: Icons.palette,
    color: AppColors.catBeauty,
    assetPath: 'assets/categories/artesanato.png',
  ),
  const Category(
    id: 'servicos',
    name: 'Serviços',
    icon: Icons.handyman,
    color: AppColors.catMore,
    assetPath: 'assets/categories/servicos.png',
  ),
  const Category(
    id: 'outros',
    name: 'Outros',
    icon: Icons.more_horiz,
    color: AppColors.catMore,
    assetPath: 'assets/categories/outros.png',
  ),
];

final Set<String> categoriasValidas = {for (final c in appCategories) c.id};
