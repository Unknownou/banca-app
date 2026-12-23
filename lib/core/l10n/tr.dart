import 'package:flutter/material.dart';

import 'strings_en.dart';

/// Portuguese is the source language; English comes from the dictionary.
String tr(BuildContext context, String text) =>
    Localizations.maybeLocaleOf(context)?.languageCode == 'en'
    ? englishStrings[text] ?? text
    : text;

/// A [Text] that follows the app language. Unknown strings (names, prices)
/// are shown unchanged.
class TrText extends StatelessWidget {
  final String data;
  final TextStyle? style;
  final TextAlign? textAlign;
  final int? maxLines;
  final TextOverflow? overflow;
  final bool? softWrap;

  const TrText(
    this.data, {
    super.key,
    this.style,
    this.textAlign,
    this.maxLines,
    this.overflow,
    this.softWrap,
  });

  @override
  Widget build(BuildContext context) => Text(
    tr(context, data),
    style: style,
    textAlign: textAlign,
    maxLines: maxLines,
    overflow: overflow,
    softWrap: softWrap,
  );
}
