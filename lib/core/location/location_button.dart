import 'package:flutter/material.dart';

import '../l10n/tr.dart';
import '../theme/app_colors.dart';
import 'current_location.dart';

/// Records the current position; used for store and delivery addresses.
class LocationButton extends StatefulWidget {
  const LocationButton({
    super.key,
    required this.recorded,
    required this.onLocation,
  });

  final bool recorded;
  final void Function(double lat, double lng) onLocation;

  @override
  State<LocationButton> createState() => _LocationButtonState();
}

class _LocationButtonState extends State<LocationButton> {
  late bool _recorded = widget.recorded;
  bool _busy = false;
  String? _error;

  Future<void> _read() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final at = await currentLocation();
      widget.onLocation(at.lat, at.lng);
      _recorded = true;
    } catch (e) {
      _error = e is String
          ? e
          : 'Não foi possível obter a localização. Tente de novo.';
    }
    if (mounted) setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      OutlinedButton.icon(
        onPressed: _busy ? null : _read,
        icon: Icon(_recorded ? Icons.check_circle : Icons.my_location),
        label: TrText(
          _busy
              ? 'A obter localização…'
              : _recorded
              ? 'Localização registada'
              : 'Usar a minha localização actual',
        ),
      ),
      if (_error != null)
        TrText(
          _error!,
          style: const TextStyle(color: AppColors.error, fontSize: 12),
        ),
    ],
  );
}
