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
///   flutter build web --target lib/main_preview.dart --dart-define=PREVIEW_TEXT_SCALE=150
///
/// Não altera `main.dart` nem o ambiente por defeito.
void main() {
  WidgetsFlutterBinding.ensureInitialized();
  EnvConfig.current = EnvConfig.dev;
  const escuro = bool.fromEnvironment('PREVIEW_DARK');
  // Para ver como a app se porta com a letra aumentada nas definições do
  // telemóvel, em percentagem (150 = 150%). 0 = sem alteração.
  const escalaPct = int.fromEnvironment('PREVIEW_TEXT_SCALE');
  const escala = escalaPct / 100;
  runApp(
    ProviderScope(
      overrides: [
        if (escuro)
          themeProvider.overrideWith(
            (ref) => ThemeNotifier()..setTheme(ThemeMode.dark),
          ),
      ],
      child: escala > 0
          ? Builder(
              builder: (context) => MediaQuery(
                data: MediaQueryData.fromView(View.of(context))
                    .copyWith(textScaler: TextScaler.linear(escala)),
                child: const BancaApp(),
              ),
            )
          : const BancaApp(),
    ),
  );
}
