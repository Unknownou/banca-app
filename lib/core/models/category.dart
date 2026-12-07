import 'package:flutter/material.dart';

class Category {
  final String id;
  final String name;
  final IconData icon;
  final String? imageUrl;
  final Color? color;

  const Category({
    required this.id,
    required this.name,
    required this.icon,
    this.imageUrl,
    this.color,
  });
}
