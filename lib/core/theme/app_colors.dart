import 'package:flutter/material.dart';

class AppColors {
  AppColors._();

  static const Color primary = Color(0xFF0756B8);
  static const Color primaryLight = Color(0xFF3A85D9);
  static const Color primaryDark = Color(0xFF001F3F);
  static const Color primarySurface = Color(0xFFEAF4FF);

  static const Color secondary = Color(0xFF16A34A);
  static const Color secondaryLight = Color(0xFF4ADE80);

  static const Color background = Color(0xFFF7F9FC);
  static const Color surface = Colors.white;
  static const Color surfaceVariant = Color(0xFFF0F2F5);

  static const Color textPrimary = Color(0xFF172B4D);
  static const Color textSecondary = Color(0xFF64748B);
  /// Marcadores de posição, ícones e estados desactivados. 3,9:1 sobre branco.
  /// Não serve para texto de leitura: para isso, [textSecondary] (4,8:1). O
  /// valor anterior, 0xFF9CA3AF, tinha 2,5:1 e falhava até o mínimo para ícones.
  static const Color textHint = Color(0xFF758195);

  static const Color error = Color(0xFFDC2626);
  static const Color success = Color(0xFF16A34A);
  static const Color warning = Color(0xFFF59E0B);
  static const Color info = Color(0xFF0756B8);

  static const Color border = Color(0xFFE5E7EB);
  static const Color divider = Color(0xFFF3F4F6);

  static const Color discount = Color(0xFFDC2626);
  static const Color rating = Color(0xFFF59E0B);

  static const Color verified = Color(0xFF0756B8);

  // Category palette — cohesive blue/teal family
  static const Color catFashion = Color(0xFF3B82F6);
  static const Color catElectronics = Color(0xFF0756B8);
  static const Color catHome = Color(0xFF0891B2);
  static const Color catBeauty = Color(0xFF6366F1);
  static const Color catSports = Color(0xFF0D9488);
  static const Color catFood = Color(0xFF16A34A);
  static const Color catBooks = Color(0xFF475569);
  static const Color catMore = Color(0xFF64748B);

  // Warm accent for search bar and banners
  static const Color warmAccent = Color(0xFFFF6B35);
  static const Color warmSurface = Color(0xFFFFF4ED);
}
