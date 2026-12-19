import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';

/// One marker on a [FreshMap].
class MapPin {
  const MapPin({
    required this.lat,
    required this.lng,
    required this.label,
    this.icon = Icons.store,
    this.color,
  });

  final double lat;
  final double lng;

  /// Shown as a tooltip and read out by screen readers.
  final String label;
  final IconData icon;
  final Color? color;
}

/// OpenStreetMap view with labelled pins. It needs no API key.
///
/// Pass [onTap] to let the person choose a position on the map.
class FreshMap extends StatelessWidget {
  const FreshMap({
    super.key,
    required this.pins,
    this.height = 220,
    this.onTap,
    this.semanticLabel = 'Map',
  });

  final List<MapPin> pins;
  final double height;
  final void Function(double lat, double lng)? onTap;
  final String semanticLabel;

  // Used only when there are no pins to show yet.
  static const LatLng _fallback = LatLng(7.0731, 125.6128);

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final points = [for (final p in pins) LatLng(p.lat, p.lng)];

    final MapOptions options = points.length > 1
        ? MapOptions(
            initialCameraFit: CameraFit.coordinates(
              coordinates: points,
              padding: const EdgeInsets.all(48),
              maxZoom: 16,
            ),
            onTap: onTap == null
                ? null
                : (tapPosition, point) => onTap!(point.latitude, point.longitude),
          )
        : MapOptions(
            initialCenter: points.isEmpty ? _fallback : points.first,
            initialZoom: points.isEmpty ? 11 : 15,
            onTap: onTap == null
                ? null
                : (tapPosition, point) => onTap!(point.latitude, point.longitude),
          );

    return Semantics(
      label: semanticLabel,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: SizedBox(
          height: height,
          child: FlutterMap(
            options: options,
            children: [
              TileLayer(
                urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                userAgentPackageName: 'com.example.freshfold',
              ),
              MarkerLayer(
                markers: [
                  for (var i = 0; i < pins.length; i++)
                    Marker(
                      point: points[i],
                      width: 44,
                      height: 44,
                      child: Tooltip(
                        message: pins[i].label,
                        child: Container(
                          decoration: BoxDecoration(
                            color: pins[i].color ?? scheme.primary,
                            shape: BoxShape.circle,
                            border: Border.all(color: Colors.white, width: 2.5),
                            boxShadow: const [
                              BoxShadow(
                                color: Color(0x40000000),
                                blurRadius: 6,
                                offset: Offset(0, 2),
                              ),
                            ],
                          ),
                          child: Icon(
                            pins[i].icon,
                            color: Colors.white,
                            size: 22,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
              const SimpleAttributionWidget(
                source: Text('OpenStreetMap contributors'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
