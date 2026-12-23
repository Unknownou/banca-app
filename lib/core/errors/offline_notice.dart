import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/material.dart';

import '../l10n/tr.dart';
import '../theme/app_colors.dart';

/// Covers the screen while there is no network and leaves when it returns.
class OfflineNotice extends StatefulWidget {
  const OfflineNotice({super.key, required this.child});
  final Widget child;

  @override
  State<OfflineNotice> createState() => _OfflineNoticeState();
}

class _OfflineNoticeState extends State<OfflineNotice> {
  StreamSubscription<List<ConnectivityResult>>? _changes;
  bool _offline = false;
  bool _dismissed = false;

  @override
  void initState() {
    super.initState();
    try {
      _changes = Connectivity().onConnectivityChanged.listen(
        _update,
        onError: (_) {},
      );
      Connectivity().checkConnectivity().then(_update, onError: (_) {});
    } catch (_) {
      // platforms without this service simply get no notice
    }
  }

  void _update(List<ConnectivityResult> result) {
    final offline = result.every((r) => r == ConnectivityResult.none);
    if (!mounted || offline == _offline) return;
    setState(() {
      _offline = offline;
      _dismissed = false;
    });
  }

  @override
  void dispose() {
    _changes?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Stack(
    children: [
      widget.child,
      if (_offline && !_dismissed)
        Positioned.fill(
          child: ColoredBox(
            color: Colors.black54,
            child: AlertDialog(
              icon: const Icon(
                Icons.wifi_off,
                size: 44,
                color: AppColors.error,
              ),
              title: const TrText('Sem ligação à internet'),
              content: const TrText(
                'Ligue os dados móveis ou o Wi-Fi. Este aviso fecha sozinho quando a rede voltar.',
                textAlign: TextAlign.center,
              ),
              actions: [
                TextButton(
                  onPressed: () => setState(() => _dismissed = true),
                  child: const TrText('Continuar sem rede'),
                ),
              ],
            ),
          ),
        ),
    ],
  );
}
