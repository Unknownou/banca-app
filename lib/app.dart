import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/errors/offline_notice.dart';
import 'core/realtime/live_updates.dart';
import 'core/router/app_router.dart';
import 'core/theme/app_colors.dart';
import 'core/theme/app_theme.dart';
import 'core/providers/theme_provider.dart';
import 'core/providers/locale_provider.dart';

final _messengerKey = GlobalKey<ScaffoldMessengerState>();

class BancaApp extends ConsumerWidget {
  const BancaApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(routerProvider);
    final themeMode = ref.watch(themeProvider);
    final locale = ref.watch(localeProvider);

    // each theme is built with its own neutral colours
    AppColors.isDark = false;
    final light = AppTheme.lightTheme;
    AppColors.isDark = true;
    final dark = AppTheme.darkTheme;
    AppColors.isDark = themeMode == ThemeMode.dark;
    // screens read AppColors directly, so a change must rebuild all of them
    ref.listen(themeProvider, (_, _) {
      void rebuild(Element element) {
        element.markNeedsBuild();
        element.visitChildren(rebuild);
      }

      WidgetsBinding.instance.addPostFrameCallback(
        (_) => (context as Element).visitChildren(rebuild),
      );
    });

    return MaterialApp.router(
      title: 'BANCA',
      debugShowCheckedModeBanner: false,
      theme: light,
      darkTheme: dark,
      themeMode: themeMode,
      locale: locale,
      supportedLocales: supportedLocales.map((l) => Locale(l.code)),
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      routerConfig: router,
      scaffoldMessengerKey: _messengerKey,
      builder: (context, child) => ColoredBox(
        color: Theme.of(context).scaffoldBackgroundColor,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: OfflineNotice(
              child: LiveUpdates(messenger: _messengerKey, child: child!),
            ),
          ),
        ),
      ),
    );
  }
}
