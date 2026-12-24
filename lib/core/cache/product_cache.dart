import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/product.dart';

/// Guarda no telemóvel a última lista pública de produtos, para a app abrir
/// com conteúdo quando a rede falha ou é lenta.
///
/// Só entra aqui o que qualquer visitante já vê (a montra). Nada de uma conta:
/// carrinho, encomendas, moradas e favoritos nunca passam por aqui. Um
/// telemóvel partilhado por várias contas não ganha, por isso, mais um sítio
/// onde os dados de uma se misturem com os de outra.
class ProductCache {
  ProductCache({Future<SharedPreferences> Function()? prefs})
    : _prefs = prefs ?? SharedPreferences.getInstance;

  final Future<SharedPreferences> Function() _prefs;

  static const _key = 'cache.produtos.v1';

  /// O suficiente para encher o ecrã inicial sem pesar no telemóvel.
  static const maxItems = 60;

  Future<void> save(List<Product> products) async {
    if (products.isEmpty) return;
    try {
      final prefs = await _prefs();
      final json = [for (final p in products.take(maxItems)) p.toJson()];
      await prefs.setString(_key, jsonEncode(json));
    } catch (e) {
      // A cache é um extra: se não der para gravar, a app funciona na mesma.
      debugPrint('Cache de produtos: $e');
    }
  }

  /// Lista vazia se não houver nada guardado ou se o conteúdo estiver
  /// estragado: nunca rebenta a app por causa da cache.
  Future<List<Product>> load() async {
    try {
      final prefs = await _prefs();
      final raw = prefs.getString(_key);
      if (raw == null) return const [];
      final list = jsonDecode(raw) as List;
      return [
        for (final item in list)
          Product.fromJson(Map<String, dynamic>.from(item as Map)),
      ];
    } catch (e) {
      debugPrint('Cache de produtos: $e');
      return const [];
    }
  }

  Future<void> clear() async {
    try {
      (await _prefs()).remove(_key);
    } catch (_) {}
  }
}
