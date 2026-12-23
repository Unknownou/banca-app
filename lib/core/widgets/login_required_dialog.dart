import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../theme/app_colors.dart';

class LoginRequiredDialog extends StatelessWidget {
  final String message;

  const LoginRequiredDialog({
    super.key,
    this.message = 'Precisa de uma conta para aceder a esta funcionalidade.',
  });

  static Future<bool> show(BuildContext context, {String? message}) async {
    final result = await showDialog<bool>(
      context: context,
      builder: (_) => LoginRequiredDialog(
        message:
            message ??
            'Precisa de uma conta para aceder a esta funcionalidade.',
      ),
    );
    return result ?? false;
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      title: const Row(
        children: [
          Icon(Icons.lock_outline, color: AppColors.primary),
          SizedBox(width: 8),
          Text('Conta necessária'),
        ],
      ),
      content: Text(message),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: const Text('Cancelar'),
        ),
        FilledButton(
          onPressed: () {
            Navigator.of(context).pop(true);
            context.go('/login');
          },
          child: const Text('Entrar'),
        ),
      ],
    );
  }
}
