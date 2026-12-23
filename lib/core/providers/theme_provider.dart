import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

final themeProvider = StateNotifierProvider<ThemeNotifier, ThemeMode>((ref) {
  return ThemeNotifier();
});

class ThemeNotifier extends StateNotifier<ThemeMode> {
  static const _key = 'theme';
  static const _storage = FlutterSecureStorage();

  ThemeNotifier() : super(ThemeMode.light) {
    _restore();
  }

  Future<void> _restore() async {
    try {
      final saved = await _storage.read(key: _key);
      if (mounted && saved == 'dark') state = ThemeMode.dark;
    } catch (_) {
      // without storage the app simply starts light
    }
  }

  void toggleTheme() =>
      setTheme(state == ThemeMode.light ? ThemeMode.dark : ThemeMode.light);

  void setTheme(ThemeMode mode) {
    state = mode;
    _storage.write(key: _key, value: mode.name).catchError((_) {});
  }

  bool get isDark => state == ThemeMode.dark;
}
