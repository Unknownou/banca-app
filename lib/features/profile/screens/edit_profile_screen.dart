import '../../../core/errors/friendly_error.dart';

import 'dart:typed_data';

import 'package:banca_app/core/l10n/tr.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

import '../../../core/providers/auth_provider.dart';
import '../../../core/theme/app_colors.dart';
import '../../../data/di/repositories_module.dart';

class EditProfileScreen extends ConsumerStatefulWidget {
  const EditProfileScreen({super.key});
  @override
  ConsumerState<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends ConsumerState<EditProfileScreen> {
  late final TextEditingController _name;
  late final TextEditingController _province;
  Uint8List? _photo;
  bool _saving = false;
  @override
  void initState() {
    super.initState();
    final u = ref.read(authProvider).user;
    _name = TextEditingController(text: u?.name ?? '');
    _province = TextEditingController(text: u?.province ?? '');
  }

  @override
  void dispose() {
    _name.dispose();
    _province.dispose();
    super.dispose();
  }

  Future<void> _pick() async {
    final f = await ImagePicker().pickImage(
      source: ImageSource.gallery,
      imageQuality: 82,
      maxWidth: 1200,
    );
    if (f == null) return;
    final bytes = await f.readAsBytes();
    if (mounted) setState(() => _photo = bytes);
  }

  Future<void> _save() async {
    final u = ref.read(authProvider).user;
    if (u == null || _saving) return;
    if (_name.text.trim().length < 2) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: TrText('Introduza um nome válido.')),
      );
      return;
    }
    setState(() => _saving = true);
    try {
      var avatar = u.avatarUrl;
      if (_photo != null)
        avatar = await ref.read(authRepositoryProvider).uploadAvatar(_photo!);
      await ref
          .read(authProvider.notifier)
          .updateProfile(
            u.copyWith(
              name: _name.text.trim(),
              province: _province.text.trim().isEmpty
                  ? u.province
                  : _province.text.trim(),
              avatarUrl: avatar,
              id: u.id,
              phone: u.phone,
            ),
          );
      if (!mounted) return;
      Navigator.pop(context);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: TrText('Perfil actualizado com sucesso.')),
      );
    } catch (e) {
      if (mounted)
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: TrText('Falha ao guardar. ${friendlyError(e)}')),
        );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final u = ref.watch(authProvider).user;
    ImageProvider? image;
    if (_photo != null)
      image = MemoryImage(_photo!);
    else if (u?.avatarUrl != null)
      image = NetworkImage(u!.avatarUrl!);
    return Scaffold(
      appBar: AppBar(title: const TrText('Editar Perfil')),
      body: AbsorbPointer(
        absorbing: _saving,
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Center(
              child: GestureDetector(
                onTap: _pick,
                child: Stack(
                  children: [
                    CircleAvatar(
                      radius: 54,
                      backgroundColor: AppColors.primarySurface,
                      backgroundImage: image,
                      child: image == null
                          ? const Icon(
                              Icons.person,
                              size: 48,
                              color: AppColors.primary,
                            )
                          : null,
                    ),
                    const Positioned(
                      right: 0,
                      bottom: 0,
                      child: CircleAvatar(
                        radius: 17,
                        backgroundColor: AppColors.primary,
                        child: Icon(
                          Icons.camera_alt,
                          size: 18,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 10),
            const Center(child: TrText('Toque na fotografia para alterar')),
            const SizedBox(height: 28),
            TextField(
              controller: _name,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(
                label: TrText('Nome completo'),
                prefixIcon: Icon(Icons.person_outline),
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _province,
              decoration: const InputDecoration(
                label: TrText('Província'),
                prefixIcon: Icon(Icons.location_on_outlined),
              ),
            ),
            const SizedBox(height: 16),
            TextFormField(
              initialValue: u?.phone ?? '',
              readOnly: true,
              enableInteractiveSelection: false,
              decoration: InputDecoration(
                label: TrText('Número de cadastro — permanente'),
                prefixIcon: Icon(Icons.lock_outline),
                helperText: tr(
                  context,
                  'O número identifica a sua conta e a carteira BANCA. Não pode ser alterado.',
                ),
              ),
            ),
            const SizedBox(height: 28),
            ElevatedButton(
              onPressed: _save,
              child: _saving
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const TrText('Guardar Alterações'),
            ),
          ],
        ),
      ),
    );
  }
}
