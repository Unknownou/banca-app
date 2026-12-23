import 'package:banca_app/core/l10n/tr.dart';
import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

/// Who makes the app.
class CompanyCredits extends StatelessWidget {
  final Color? color;

  const CompanyCredits({super.key, this.color});

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.all(12),
    child: TrText(
      'Um aplicativo feito pela empresa DeliGo Triunfal, Lda. Todos os direitos reservados.',
      textAlign: TextAlign.center,
      style: TextStyle(fontSize: 11, color: color ?? AppColors.textHint),
    ),
  );
}
