import 'package:geolocator/geolocator.dart';

/// Geolocation helper for finding nearby bus stops and showing the user's
/// live blue dot on the map. Uses cached last-known position when an indoor
/// GPS fix times out, and falls back to UMT Campus when permissions are denied.
class LocationService {
  // Slightly inside UMT Campus (FSKM area) so the fallback blue dot never
  // sits hidden directly underneath the Pintu Utama UMT stop marker.
  static const double defaultUmtLat = 5.4075;
  static const double defaultUmtLng = 103.0908;

  Future<({double lat, double lng, bool isLiveGps})> getCurrentOrDefault() async {
    try {
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        return (lat: defaultUmtLat, lng: defaultUmtLng, isLiveGps: false);
      }

      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }

      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        return (lat: defaultUmtLat, lng: defaultUmtLng, isLiveGps: false);
      }

      try {
        final position = await Geolocator.getCurrentPosition(
          locationSettings: const LocationSettings(
            accuracy: LocationAccuracy.medium,
            timeLimit: Duration(seconds: 6),
          ),
        );
        return (
          lat: position.latitude,
          lng: position.longitude,
          isLiveGps: true,
        );
      } catch (_) {
        // Fast indoor fallback to Android's last known fused location.
        final lastKnown = await Geolocator.getLastKnownPosition();
        if (lastKnown != null) {
          return (
            lat: lastKnown.latitude,
            lng: lastKnown.longitude,
            isLiveGps: true,
          );
        }
        return (lat: defaultUmtLat, lng: defaultUmtLng, isLiveGps: false);
      }
    } catch (_) {
      return (lat: defaultUmtLat, lng: defaultUmtLng, isLiveGps: false);
    }
  }
}
