import 'package:banca_app/core/l10n/tr.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../core/widgets/app_snackbar.dart';
import 'logistics_api.dart';

/// Lets the user take or choose a photo; null when they give up.
Future<XFile?> pickPhoto(BuildContext context) async {
  final source = await showModalBottomSheet<ImageSource>(
    context: context,
    builder: (ctx) => SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ListTile(
            leading: const Icon(Icons.photo_library_outlined),
            title: const TrText('Escolher do telemóvel'),
            onTap: () => Navigator.pop(ctx, ImageSource.gallery),
          ),
          ListTile(
            leading: const Icon(Icons.photo_camera_outlined),
            title: const TrText('Tirar fotografia'),
            onTap: () => Navigator.pop(ctx, ImageSource.camera),
          ),
        ],
      ),
    ),
  );
  if (source == null) return null;
  return ImagePicker().pickImage(
    source: source,
    maxWidth: 1600,
    imageQuality: 80,
  );
}

/// Declares a handover the customer did not confirm, with a photo as proof.
Future<void> claimWithoutCode(
  BuildContext context,
  String purchaseId,
  VoidCallback reload,
) async {
  final file = await pickPhoto(context);
  if (file == null) return;
  String? error;
  try {
    final path = await uploadCourierDocument('prova', await file.readAsBytes());
    error = await logisticsCall('claim_delivery', {
      'p_purchase': purchaseId,
      'p_photo': path,
    });
  } catch (_) {
    error = 'Não foi possível enviar a fotografia.';
  }
  reload();
  if (!context.mounted) return;
  if (error == null) {
    AppSnackbar.success(
      context,
      'Declaração registada. O cliente foi avisado.',
    );
  } else {
    AppSnackbar.error(context, error);
  }
}
