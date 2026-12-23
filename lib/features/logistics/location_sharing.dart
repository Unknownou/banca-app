import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart';

import '../../core/location/current_location.dart';
import 'logistics_api.dart';

/// Shares the courier's position while a delivery is in hand. On the Android
/// app a notification keeps it running with the screen off; in a browser it
/// works only while the page is open.
class LocationSharing {
  StreamSubscription<Position>? _stream;
  bool _starting = false;

  Future<bool> start() async {
    if (_stream != null || _starting) return true;
    _starting = true;
    try {
      // asks for permission first
      await currentLocation();
      final android =
          !kIsWeb && defaultTargetPlatform == TargetPlatform.android;
      _stream =
          Geolocator.getPositionStream(
            locationSettings: android
                ? AndroidSettings(
                    distanceFilter: 25,
                    intervalDuration: const Duration(seconds: 30),
                    foregroundNotificationConfig:
                        const ForegroundNotificationConfig(
                          notificationTitle: 'BANCA — entrega em curso',
                          notificationText:
                              'A partilhar a sua localização com o cliente.',
                          enableWakeLock: true,
                        ),
                  )
                : const LocationSettings(distanceFilter: 25),
          ).listen(
            (p) => logisticsCall('share_location', {
              'p_lat': p.latitude,
              'p_lng': p.longitude,
            }),
            onError: (_) => stop(),
          );
      return true;
    } catch (_) {
      return false;
    } finally {
      _starting = false;
    }
  }

  void stop() {
    _stream?.cancel();
    _stream = null;
  }
}
