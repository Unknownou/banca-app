import 'package:banca_app/core/l10n/tr.dart';
import 'package:flutter/material.dart';

import '../../../core/theme/design_tokens.dart';
import '../../../core/widgets/banca_logo.dart';

/// A marca e a acção de notificações no topo do ecrã inicial.
class HomeHeader extends StatelessWidget {
  final int unreadCount;
  final VoidCallback onNotifications;

  const HomeHeader({
    super.key,
    required this.unreadCount,
    required this.onNotifications,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        const BancaLogoTile(size: 44, animate: true),
        const SizedBox(width: AppSpacing.md),
        TrText('BANCA', style: AppText.display.copyWith(letterSpacing: 1.5)),
        const Spacer(),
        IconButton(
          onPressed: onNotifications,
          tooltip: tr(context, 'Notificações'),
          icon: Badge(
            label: unreadCount > 0 ? TrText('$unreadCount') : null,
            isLabelVisible: unreadCount > 0,
            child: const Icon(
              Icons.notifications_outlined,
              size: AppSizes.iconLg,
            ),
          ),
        ),
      ],
    );
  }
}
