import 'package:geolocator/geolocator.dart';

/// Optional geolocation helper for finding nearby bus stops.
/// Gracefully falls back to UMT Campus coordinates when permissions are denied.
class LocationService {
  static const double defaultUmtLat = 5.4058;
  static const double defaultUmtLng = 103.0890;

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

      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.medium,
          timeLimit: Duration(seconds: 5),
        ),
      );
      return (lat: position.latitude, lng: position.longitude, isLiveGps: true);
    } catch (_) {
      return (lat: defaultUmtLat, lng: defaultUmtLng, isLiveGps: false);
    }
  }
}
