import 'package:geolocator/geolocator.dart';

/// Result of asking the device for its position. Either [lat] and [lng] are
/// set, or [error] holds a message that is safe to show to the person.
class LocationResult {
  const LocationResult.ok(double this.lat, double this.lng) : error = null;
  const LocationResult.failed(String this.error) : lat = null, lng = null;

  final double? lat;
  final double? lng;
  final String? error;

  bool get ok => error == null && lat != null && lng != null;
}

/// Reads the device position once. Asks for permission when needed and
/// explains clearly what to do when it cannot get a position.
Future<LocationResult> currentLocation() async {
  try {
    final enabled = await Geolocator.isLocationServiceEnabled();
    if (!enabled) {
      return const LocationResult.failed(
        'Location is turned off on this device. Turn it on and try again.',
      );
    }
    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    if (permission == LocationPermission.denied) {
      return const LocationResult.failed(
        'Location permission was not granted.',
      );
    }
    if (permission == LocationPermission.deniedForever) {
      return const LocationResult.failed(
        'Location permission is blocked. Allow it for FreshFold in your device settings.',
      );
    }
    final position = await Geolocator.getCurrentPosition(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.high,
        timeLimit: Duration(seconds: 20),
      ),
    );
    return LocationResult.ok(position.latitude, position.longitude);
  } catch (_) {
    return const LocationResult.failed(
      'Could not get your location. Check that location is on and try again.',
    );
  }
}
