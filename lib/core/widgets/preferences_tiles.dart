import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../l10n/tr.dart';
import '../providers/locale_provider.dart';
import '../providers/theme_provider.dart';

/// Theme and language, the same for buyers, sellers and couriers.
class PreferencesTiles extends ConsumerWidget {
  const PreferencesTiles({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final dark = ref.watch(themeProvider) == ThemeMode.dark;
    final language = ref.watch(localeProvider).languageCode;
    return Column(
      children: [
        SwitchListTile(
          secondary: Icon(dark ? Icons.dark_mode : Icons.light_mode),
          title: const TrText('Modo Escuro'),
          value: dark,
          onChanged: (_) => ref.read(themeProvider.notifier).toggleTheme(),
        ),
        ListTile(
          leading: const Icon(Icons.language),
          title: const TrText('Idioma'),
          trailing: DropdownButton<String>(
            value: language,
            underline: const SizedBox.shrink(),
            items: [
              for (final l in supportedLocales)
                DropdownMenuItem(
                  value: l.code,
                  child: TrText('${l.flag} ${l.name}'),
                ),
            ],
            onChanged: (code) =>
                ref.read(localeProvider.notifier).setLocale(code!),
          ),
        ),
      ],
    );
  }
}
