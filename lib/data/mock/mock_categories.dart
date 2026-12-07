import 'package:flutter/material.dart';

import '../../core/models/category.dart';
import '../../core/theme/app_colors.dart';

final List<Category> mockCategories = [
  const Category(
    id: '1',
    name: 'Moda',
    icon: Icons.checkroom,
    color: AppColors.catFashion,
  ),
  const Category(
    id: '2',
    name: 'Eletrónicos',
    icon: Icons.devices,
    color: AppColors.catElectronics,
  ),
  const Category(
    id: '3',
    name: 'Casa',
    icon: Icons.home_outlined,
    color: AppColors.catHome,
  ),
  const Category(
    id: '4',
    name: 'Beleza',
    icon: Icons.spa,
    color: AppColors.catBeauty,
  ),
  const Category(
    id: '5',
    name: 'Desporto',
    icon: Icons.sports_soccer,
    color: AppColors.catSports,
  ),
  const Category(
    id: '6',
    name: 'Alimentação',
    icon: Icons.restaurant,
    color: AppColors.catFood,
  ),
  const Category(
    id: '7',
    name: 'Livros',
    icon: Icons.menu_book,
    color: AppColors.catBooks,
  ),
  const Category(
    id: '8',
    name: 'Mais',
    icon: Icons.more_horiz,
    color: AppColors.catMore,
  ),
];
