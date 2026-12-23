import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'app_colors.dart';

/// O sistema de desenho da BANCA: os únicos números que um ecrã pode usar.
///
/// Antes disto havia 14 tamanhos de letra e 12 raios de canto diferentes
/// espalhados pelos ecrãs (13, 15, 17 e 19 a fazer de degraus soltos; raios de
/// 2, 3, 4, 6, 8, 10, 12, 14, 16, 18, 20 e 30). Cada um era razoável sozinho;
/// juntos fazem uma app que parece quase certa e nunca acabada.
///
/// A regra é simples: **não se escreve um valor solto**. Se o degrau que
/// precisas não existe, ou o desenho está errado, ou falta um degrau, e é isso
/// que se discute — aqui, uma vez, e não em 39 ecrãs.
///
/// As cores continuam em [AppColors].

/// Espaçamento, numa grelha de 4.
///
/// [hair] é o único meio degrau, para folgas entre um ícone e o seu texto.
abstract final class AppSpacing {
  static const double hair = 2;
  static const double xs = 4;
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 24;
  static const double xxl = 32;
  static const double huge = 48;

  /// A margem lateral de um ecrã.
  static const double gutter = lg;

  static const EdgeInsets screen = EdgeInsets.symmetric(horizontal: gutter);
  static const EdgeInsets card = EdgeInsets.all(lg);
}

/// Cantos arredondados. Cinco degraus e a pílula.
abstract final class AppRadius {
  /// Barras de progresso, etiquetas minúsculas.
  static const double xs = 4;

  /// Etiquetas, miniaturas.
  static const double sm = 8;

  /// Botões e campos de texto.
  static const double md = 12;

  /// Cartões.
  static const double lg = 16;

  /// Painéis grandes, folhas e diálogos.
  static const double xl = 24;

  static const double pill = 999;

  static const BorderRadius xsAll = BorderRadius.all(Radius.circular(xs));
  static const BorderRadius smAll = BorderRadius.all(Radius.circular(sm));
  static const BorderRadius mdAll = BorderRadius.all(Radius.circular(md));
  static const BorderRadius lgAll = BorderRadius.all(Radius.circular(lg));
  static const BorderRadius xlAll = BorderRadius.all(Radius.circular(xl));
  static const BorderRadius pillAll = BorderRadius.all(Radius.circular(pill));
}

/// Tamanhos de letra: oito degraus, e só estes.
abstract final class AppFontSize {
  static const double micro = 11;
  static const double small = 12;
  static const double body = 14;
  static const double large = 16;
  static const double title = 18;
  static const double headline = 20;
  static const double display = 24;
  static const double hero = 32;

  static const List<double> scale = [
    micro,
    small,
    body,
    large,
    title,
    headline,
    display,
    hero,
  ];
}

/// Estilos de texto prontos. Títulos em Plus Jakarta Sans, o resto em Inter.
///
/// A cor vem incluída porque é a que quase sempre se quer; para outra,
/// `AppText.body.copyWith(color: ...)`.
abstract final class AppText {
  static TextStyle get hero => GoogleFonts.plusJakartaSans(
    fontSize: AppFontSize.hero,
    fontWeight: FontWeight.w800,
    height: 1.15,
    letterSpacing: -0.6,
    color: AppColors.textPrimary,
  );

  static TextStyle get display => GoogleFonts.plusJakartaSans(
    fontSize: AppFontSize.display,
    fontWeight: FontWeight.w800,
    height: 1.2,
    letterSpacing: -0.4,
    color: AppColors.textPrimary,
  );

  static TextStyle get headline => GoogleFonts.plusJakartaSans(
    fontSize: AppFontSize.headline,
    fontWeight: FontWeight.w700,
    height: 1.25,
    letterSpacing: -0.2,
    color: AppColors.textPrimary,
  );

  static TextStyle get title => GoogleFonts.plusJakartaSans(
    fontSize: AppFontSize.title,
    fontWeight: FontWeight.w700,
    height: 1.3,
    color: AppColors.textPrimary,
  );

  static TextStyle get subtitle => GoogleFonts.plusJakartaSans(
    fontSize: AppFontSize.large,
    fontWeight: FontWeight.w600,
    height: 1.3,
    color: AppColors.textPrimary,
  );

  static TextStyle get bodyLarge => GoogleFonts.inter(
    fontSize: AppFontSize.large,
    fontWeight: FontWeight.w400,
    height: 1.5,
    color: AppColors.textPrimary,
  );

  static TextStyle get body => GoogleFonts.inter(
    fontSize: AppFontSize.body,
    fontWeight: FontWeight.w400,
    height: 1.45,
    color: AppColors.textPrimary,
  );

  static TextStyle get bodyMuted =>
      body.copyWith(color: AppColors.textSecondary);

  /// Rótulos de botões, separadores e linhas de lista.
  static TextStyle get label => GoogleFonts.inter(
    fontSize: AppFontSize.body,
    fontWeight: FontWeight.w600,
    height: 1.3,
    color: AppColors.textPrimary,
  );

  static TextStyle get small => GoogleFonts.inter(
    fontSize: AppFontSize.small,
    fontWeight: FontWeight.w400,
    height: 1.4,
    color: AppColors.textSecondary,
  );

  static TextStyle get smallStrong =>
      small.copyWith(fontWeight: FontWeight.w600, color: AppColors.textPrimary);

  /// Etiquetas, selos e legendas mínimas.
  static TextStyle get micro => GoogleFonts.inter(
    fontSize: AppFontSize.micro,
    fontWeight: FontWeight.w600,
    height: 1.3,
    letterSpacing: 0.1,
    color: AppColors.textSecondary,
  );

  /// Preços. Algarismos tabulares: com os de largura variável, "1 111 MT" e
  /// "7 777 MT" ocupam larguras diferentes e as colunas de preços saltam.
  static TextStyle get price => GoogleFonts.plusJakartaSans(
    fontSize: AppFontSize.large,
    fontWeight: FontWeight.w800,
    height: 1.2,
    letterSpacing: -0.2,
    color: AppColors.textPrimary,
    fontFeatures: const [FontFeature.tabularFigures()],
  );
}

/// Sombras, todas tingidas com a cor do texto e não com preto puro: um cinzento
/// azulado assenta no fundo da app, o preto suja-o.
abstract final class AppShadows {
  static const List<BoxShadow> card = [
    BoxShadow(color: Color(0x0F172B4D), blurRadius: 12, offset: Offset(0, 2)),
  ];

  static const List<BoxShadow> raised = [
    BoxShadow(color: Color(0x1A172B4D), blurRadius: 24, offset: Offset(0, 8)),
  ];

  /// Sombra para cima, para barras fixas em baixo.
  static const List<BoxShadow> bar = [
    BoxShadow(color: Color(0x14172B4D), blurRadius: 16, offset: Offset(0, -4)),
  ];
}

/// Tempos e curvas de movimento.
abstract final class AppMotion {
  static const Duration fast = Duration(milliseconds: 150);
  static const Duration base = Duration(milliseconds: 220);
  static const Duration slow = Duration(milliseconds: 360);

  static const Curve standard = Curves.easeOutCubic;
}

/// Tamanhos de controlos.
abstract final class AppSizes {
  /// O mínimo para um toque com o dedo.
  static const double touch = 48;

  static const double button = 48;
  static const double buttonCompact = 40;

  static const double iconSm = 16;
  static const double iconMd = 20;
  static const double iconLg = 24;
  static const double iconXl = 32;
}
