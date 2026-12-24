import 'package:flutter/material.dart';

class AppColors {
  AppColors._();

  /// Set by the app from the chosen theme; neutral colours follow it.
  static bool isDark = false;

  static Color _pick(int light, int dark) => Color(isDark ? dark : light);

  static const Color primary = Color(0xFF0756B8);
  static const Color primaryLight = Color(0xFF3A85D9);
  static const Color primaryDark = Color(0xFF001F3F);
  static Color get primarySurface => _pick(0xFFEAF4FF, 0xFF15293F);

  static const Color secondary = Color(0xFF16A34A);
  static const Color secondaryLight = Color(0xFF4ADE80);

  static Color get background => _pick(0xFFF7F9FC, 0xFF121212);
  static Color get surface => _pick(0xFFFFFFFF, 0xFF1E1E1E);
  static Color get surfaceVariant => _pick(0xFFF0F2F5, 0xFF2A2A2A);

  static Color get textPrimary => _pick(0xFF172B4D, 0xFFF3F4F6);
  static Color get textSecondary => _pick(0xFF64748B, 0xFFB6C2D2);

  /// Marcadores de posição, ícones e estados desactivados. No tema claro tem
  /// 3,9:1 sobre branco (o valor anterior, 0xFF9CA3AF, tinha 2,5:1 e falhava até
  /// o mínimo para ícones). Não serve para texto de leitura: para isso,
  /// [textSecondary].
  static Color get textHint => _pick(0xFF758195, 0xFF8B93A1);

  static const Color error = Color(0xFFDC2626);
  static const Color success = Color(0xFF16A34A);
  static const Color warning = Color(0xFFF59E0B);
  static const Color info = Color(0xFF0756B8);

  static Color get border => _pick(0xFFE5E7EB, 0xFF3A3A3A);
  static Color get divider => _pick(0xFFF3F4F6, 0xFF2C2C2C);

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
  static Color get warmSurface => _pick(0xFFFFF4ED, 0xFF33241A);
}
