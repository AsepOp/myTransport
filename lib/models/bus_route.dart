import 'package:cloud_firestore/cloud_firestore.dart';

import '../data/route_polylines.dart';

/// Represents a single stop along a bus route.
class BusStop {
  final String name;
  final double latitude;
  final double longitude;

  /// Scheduled offset in minutes from the route's departure time.
  final int offsetMinutes;

  const BusStop({
    required this.name,
    required this.latitude,
    required this.longitude,
    this.offsetMinutes = 0,
  });

  factory BusStop.fromMap(Map<String, dynamic> data) {
    return BusStop(
      name: (data['name'] as String?) ?? 'Unnamed Stop',
      latitude: (data['latitude'] as num?)?.toDouble() ?? 0.0,
      longitude: (data['longitude'] as num?)?.toDouble() ?? 0.0,
      offsetMinutes: (data['offsetMinutes'] as num?)?.toInt() ?? 0,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'name': name,
      'latitude': latitude,
      'longitude': longitude,
      'offsetMinutes': offsetMinutes,
    };
  }
}

/// Represents a route document in `routes/{routeId}`.
class BusRoute {
  final String routeId;
  final String routeNumber;
  final String originName;
  final String destinationName;
  final List<BusStop> stopsList;
  final List<String> scheduledDepartures;

  const BusRoute({
    required this.routeId,
    required this.routeNumber,
    required this.originName,
    required this.destinationName,
    required this.stopsList,
    required this.scheduledDepartures,
  });

  String get displayName => '$routeNumber  $originName - $destinationName';

  /// Returns real road-snapped coordinates when available, falling back to
  /// stop coordinates for any custom routes.
  List<(double lat, double lng)> get roadPath {
    final snapped = RoutePolylines.byRouteId[routeId];
    if (snapped != null && snapped.length >= 2) {
      return snapped;
    }
    return [for (final s in stopsList) (s.latitude, s.longitude)];
  }

  factory BusRoute.fromFirestore(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data() ?? <String, dynamic>{};
    return BusRoute.fromMap(doc.id, data);
  }

  factory BusRoute.fromMap(String id, Map<String, dynamic> data) {
    final rawStops = data['stopsList'];
    final stops = rawStops is List
        ? rawStops
            .whereType<Map>()
            .map((m) => BusStop.fromMap(Map<String, dynamic>.from(m)))
            .toList()
        : <BusStop>[];

    final rawDepartures = data['scheduledDepartures'];
    final departures = rawDepartures is List
        ? rawDepartures.map((e) => e.toString()).toList()
        : <String>[];

    return BusRoute(
      routeId: (data['routeId'] as String?) ?? id,
      routeNumber: (data['routeNumber'] as String?) ?? id.toUpperCase(),
      originName: (data['originName'] as String?) ?? '',
      destinationName: (data['destinationName'] as String?) ?? '',
      stopsList: stops,
      scheduledDepartures: departures,
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'routeId': routeId,
      'routeNumber': routeNumber,
      'originName': originName,
      'destinationName': destinationName,
      'stopsList': stopsList.map((s) => s.toMap()).toList(),
      'scheduledDepartures': scheduledDepartures,
    };
  }
}
