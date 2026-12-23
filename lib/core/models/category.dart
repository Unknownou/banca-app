import 'package:flutter/material.dart';

class Category {
  final String id;
  final String name;

  /// O ícone de recurso, para quando a ilustração não carregar.
  final IconData icon;

  /// A ilustração 3D dentro da app, p. ex. `assets/categories/moda.png`.
  ///
  /// É `assetPath` e não `imageUrl` porque é um ficheiro empacotado na app, e
  /// não um endereço na rede: quem lê o campo precisa de saber qual dos dois é.
  final String? assetPath;

  final String? imageUrl;
  final Color? color;

  const Category({
    required this.id,
    required this.name,
    required this.icon,
    this.assetPath,
    this.imageUrl,
    this.color,
  });
}
