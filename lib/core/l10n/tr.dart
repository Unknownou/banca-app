import 'package:flutter/material.dart';

import 'strings_en.dart';

/// Portuguese is the source language; English comes from the dictionary.
String tr(BuildContext context, String text) =>
    Localizations.maybeLocaleOf(context)?.languageCode == 'en'
    ? toEnglish(text)
    : text;

/// Dictionary keys with `{}` stand for text with numbers or names inside.
/// The longest fixed text is tried first, so the most precise one wins.
final _patterns = (() {
  final list = [
    for (final e in englishStrings.entries)
      if (e.key.contains('{}'))
        (
          RegExp('^${e.key.split('{}').map(RegExp.escape).join('(.+?)')}\$'),
          e.value,
          e.key.replaceAll('{}', '').length,
        ),
  ];
  list.sort((a, b) => b.$3.compareTo(a.$3));
  return list;
})();

String toEnglish(String text) {
  final exact = englishStrings[text];
  if (exact != null) return exact;
  // parts joined with a middle dot are translated one by one
  if (text.contains(' · ') && !_patterns.any((p) => p.$1.hasMatch(text))) {
    return text.split(' · ').map(toEnglish).join(' · ');
  }
  // several sentences on separate lines are translated one by one
  if (text.contains('\n')) return text.split('\n').map(toEnglish).join('\n');
  for (final (pattern, english, fixed) in _patterns) {
    // a pattern with almost no fixed text would swallow names
    if (fixed < 3) continue;
    final match = pattern.firstMatch(text);
    if (match == null) continue;
    var i = 0;
    return english.replaceAllMapped('{}', (_) => toEnglish(match[++i] ?? ''));
  }
  return text;
}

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
