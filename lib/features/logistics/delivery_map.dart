import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../../core/theme/app_colors.dart';

/// A small OpenStreetMap view with the courier, and the destination when known.
/// OSM tiles need no API key.
class DeliveryMap extends StatelessWidget {
  final double courierLat;
  final double courierLng;
  final double? destLat;
  final double? destLng;

  const DeliveryMap({
    super.key,
    required this.courierLat,
    required this.courierLng,
    this.destLat,
    this.destLng,
  });

  @override
  Widget build(BuildContext context) {
    final courier = LatLng(courierLat, courierLng);
    final dest = (destLat != null && destLng != null)
        ? LatLng(destLat!, destLng!)
        : null;
    final points = [courier, if (dest != null) dest];
    final center = LatLng(
      points.map((p) => p.latitude).reduce((a, b) => a + b) / points.length,
      points.map((p) => p.longitude).reduce((a, b) => a + b) / points.length,
    );

    return ClipRRect(
      borderRadius: BorderRadius.circular(14),
      child: SizedBox(
        height: 200,
        child: FlutterMap(
          options: MapOptions(
            initialCenter: center,
            initialZoom: dest == null ? 15 : 13,
            interactionOptions: const InteractionOptions(
              flags: InteractiveFlag.pinchZoom | InteractiveFlag.drag,
            ),
          ),
          children: [
            TileLayer(
              urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
              userAgentPackageName: 'mz.banca.app',
              maxZoom: 19,
            ),
            MarkerLayer(
              markers: [
                Marker(
                  point: courier,
                  width: 44,
                  height: 44,
                  child: const _Pin(
                    icon: Icons.delivery_dining,
                    color: AppColors.primary,
                  ),
                ),
                if (dest != null)
                  Marker(
                    point: dest,
                    width: 44,
                    height: 44,
                    child: const _Pin(
                      icon: Icons.home,
                      color: AppColors.secondary,
                    ),
                  ),
              ],
            ),
            const RichAttributionWidget(
              attributions: [TextSourceAttribution('OpenStreetMap')],
            ),
          ],
        ),
      ),
    );
  }
}

class _Pin extends StatelessWidget {
  final IconData icon;
  final Color color;

  const _Pin({required this.icon, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: color,
        shape: BoxShape.circle,
        border: Border.all(color: Colors.white, width: 2),
        boxShadow: const [BoxShadow(color: Colors.black26, blurRadius: 4)],
      ),
      child: Icon(icon, color: Colors.white, size: 24),
    );
  }
}
