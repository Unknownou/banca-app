import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/product.dart';
import '../providers/cart_provider.dart';
import 'app_snackbar.dart';

/// Adds one unit from a product card. The cart refuses what it cannot take
/// (no more stock, a size to choose) and the person is told why.
void quickAddToCart(
  BuildContext context,
  WidgetRef ref,
  Product product,
  String added,
) {
  try {
    ref.read(cartProvider.notifier).addItem(product);
  } on StateError catch (e) {
    AppSnackbar.warning(context, e.message);
    return;
  }
  AppSnackbar.success(context, added);
}
