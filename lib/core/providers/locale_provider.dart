import 'dart:ui';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class AppLocale {
  final String code;
  final String name;
  final String flag;

  const AppLocale({
    required this.code,
    required this.name,
    required this.flag,
  });
}

const supportedLocales = [
  AppLocale(code: 'pt', name: 'Português', flag: '🇲🇿'),
  AppLocale(code: 'en', name: 'English', flag: '🇬🇧'),
  AppLocale(code: 'fr', name: 'Français', flag: '🇫🇷'),
  AppLocale(code: 'es', name: 'Español', flag: '🇪🇸'),
  AppLocale(code: 'sw', name: 'Kiswahili', flag: '🇹🇿'),
  AppLocale(code: 'ar', name: 'العربية', flag: '🇸🇦'),
  AppLocale(code: 'zh', name: '中文', flag: '🇨🇳'),
  AppLocale(code: 'hi', name: 'हिन्दी', flag: '🇮🇳'),
  AppLocale(code: 'ru', name: 'Русский', flag: '🇷🇺'),
  AppLocale(code: 'de', name: 'Deutsch', flag: '🇩🇪'),
  AppLocale(code: 'it', name: 'Italiano', flag: '🇮🇹'),
  AppLocale(code: 'ja', name: '日本語', flag: '🇯🇵'),
  AppLocale(code: 'ko', name: '한국어', flag: '🇰🇷'),
  AppLocale(code: 'nl', name: 'Nederlands', flag: '🇳🇱'),
  AppLocale(code: 'tr', name: 'Türkçe', flag: '🇹🇷'),
];

final localeProvider = StateNotifierProvider<LocaleNotifier, Locale>((ref) {
  return LocaleNotifier();
});

class LocaleNotifier extends StateNotifier<Locale> {
  LocaleNotifier() : super(const Locale('pt'));

  void setLocale(String languageCode) {
    state = Locale(languageCode);
  }

  String get currentCode => state.languageCode;
}
