import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app.dart';
import 'core/config/env_config.dart';
import 'core/providers/theme_provider.dart';

/// Ponto de entrada só para pré-visualização, com dados simulados.
///
/// A app por defeito liga à base de dados real, que ainda não tem produtos:
/// os ecrãs apareciam vazios e não se via o desenho. Este ponto de entrada
/// liga o modo simulado, que já traz produtos, lojas e encomendas.
///
///   flutter build web --target lib/main_preview.dart
///   flutter build web --target lib/main_preview.dart --dart-define=PREVIEW_DARK=true
///
/// Não altera `main.dart` nem o ambiente por defeito.
void main() {
  WidgetsFlutterBinding.ensureInitialized();
  EnvConfig.current = EnvConfig.dev;
  const escuro = bool.fromEnvironment('PREVIEW_DARK');
  runApp(
    ProviderScope(
      overrides: [
        if (escuro)
          themeProvider.overrideWith(
            (ref) => ThemeNotifier()..setTheme(ThemeMode.dark),
          ),
      ],
      child: const BancaApp(),
    ),
  );
}
