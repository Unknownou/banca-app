import 'package:flutter/services.dart';

const _channel = MethodChannel('banca/sound');

/// Nothing to prepare on a phone.
void primeAlertSound() {}

/// Plays the phone's notification tone while the app is open.
Future<void> playAlertSound() async {
  try {
    await _channel.invokeMethod('alert');
  } catch (_) {
    // no sound available on this platform: the message still shows
  }
}
