import 'dart:ui';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class AppLocale {
  final String code;
  final String name;
  final String flag;

  const AppLocale({required this.code, required this.name, required this.flag});
}

const supportedLocales = [
  AppLocale(code: 'pt', name: 'Português', flag: '🇲🇿'),
  AppLocale(code: 'en', name: 'English', flag: '🇬🇧'),
];

final localeProvider = StateNotifierProvider<LocaleNotifier, Locale>((ref) {
  return LocaleNotifier();
});

class LocaleNotifier extends StateNotifier<Locale> {
  static const _key = 'language';
  static const _storage = FlutterSecureStorage();

  LocaleNotifier() : super(const Locale('pt')) {
    _restore();
  }

  Future<void> _restore() async {
    try {
      final code = await _storage.read(key: _key);
      if (mounted && code == 'en') state = const Locale('en');
    } catch (_) {
      // without storage the app simply starts in Portuguese
    }
  }

  void setLocale(String languageCode) {
    state = Locale(languageCode);
    _storage.write(key: _key, value: languageCode).catchError((_) {});
  }

  String get currentCode => state.languageCode;
}
