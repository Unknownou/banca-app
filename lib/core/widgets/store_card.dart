import 'package:banca_app/core/l10n/tr.dart';
import 'package:flutter/material.dart';

import '../providers/store_provider.dart';
import '../theme/app_colors.dart';

class StoreCard extends StatelessWidget {
  final Store store;
  final VoidCallback? onTap;

  const StoreCard({super.key, required this.store, this.onTap});

  @override
  Widget build(BuildContext context) {
    final logo = store.logoUrl;
    return SizedBox(
      width: 140,
      child: Card(
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(12),
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                CircleAvatar(
                  radius: 30,
                  backgroundImage: logo == null || logo.isEmpty
                      ? null
                      : NetworkImage(logo),
                  child: logo == null || logo.isEmpty
                      ? const Icon(Icons.storefront, color: AppColors.primary)
                      : null,
                ),
                const SizedBox(height: 8),
                TrText(
                  store.name,
                  maxLines: 2,
                  textAlign: TextAlign.center,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
                if (store.verified)
                  const Icon(
                    Icons.verified,
                    size: 16,
                    color: AppColors.verified,
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
