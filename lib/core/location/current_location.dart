import 'package:geolocator/geolocator.dart';

/// Where the phone or browser is now. Throws a message ready to show.
Future<({double lat, double lng})> currentLocation() async {
  if (!await Geolocator.isLocationServiceEnabled()) {
    throw 'Ligue a localização do telemóvel.';
  }
  var permission = await Geolocator.checkPermission();
  if (permission == LocationPermission.denied) {
    permission = await Geolocator.requestPermission();
  }
  if (permission == LocationPermission.denied ||
      permission == LocationPermission.deniedForever) {
    throw 'Permita o acesso à localização para calcular a entrega.';
  }
  final p = await Geolocator.getCurrentPosition(
    locationSettings: const LocationSettings(timeLimit: Duration(seconds: 20)),
  );
  return (lat: p.latitude, lng: p.longitude);
}
