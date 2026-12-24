import 'package:flutter/material.dart';

import '../theme/design_tokens.dart';

/// A grelha dos cartões de produto, igual em todos os ecrãs.
///
/// O cartão é uma imagem quadrada com o texto por baixo. Com uma proporção
/// fixa (0,62), o texto tinha sempre a mesma altura mesmo com a letra
/// aumentada nas definições do telemóvel: a 150% o preço antigo ficava
/// cortado e a 200% sumiam o nome, o preço e a avaliação. Aqui a altura do
/// cartão cresce com a letra, e com a letra normal fica como sempre foi.
SliverGridDelegate productGridDelegate(
  BuildContext context, {
  double horizontalPadding = AppSpacing.gutter,
  double spacing = AppSpacing.md,
}) {
  final largura = MediaQuery.sizeOf(context).width;
  final colunas = largura > 600 ? 3 : 2;
  final cartao =
      (largura - 2 * horizontalPadding - spacing * (colunas - 1)) / colunas;
  return SliverGridDelegateWithFixedCrossAxisCount(
    crossAxisCount: colunas,
    mainAxisExtent: alturaDoCartao(
      larguraDoCartao: cartao,
      escalaDaLetra: escalaDaLetra(context),
    ),
    crossAxisSpacing: spacing,
    mainAxisSpacing: spacing,
  );
}

/// Quanto a letra está aumentada (1 = normal). Usa o que o sistema devolve
/// para um tamanho de referência, que também serve a escala não linear do
/// Android recente.
double escalaDaLetra(BuildContext context) {
  const referencia = AppFontSize.body;
  return MediaQuery.textScalerOf(context).scale(referencia) / referencia;
}

/// A altura que o cartão precisa.
///
/// Com a letra normal: a proporção de sempre (0,62). Por cada 100% a mais de
/// letra, acrescenta o que o bloco de texto (nome em duas linhas, preço com o
/// antigo por baixo, avaliação) ganha.
double alturaDoCartao({
  required double larguraDoCartao,
  required double escalaDaLetra,
}) {
  const textoQueCresceComALetra = 120.0;
  final extra = (escalaDaLetra - 1).clamp(0.0, 2.0) * textoQueCresceComALetra;
  return larguraDoCartao / 0.62 + extra;
}
