// AI-assisted: Google Antigravity (Gemini), see AI Log #3
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../data/route_polylines.dart';
import '../models/bus_route.dart';

/// Dynamically resolves real road-following polylines via OSRM for any new
/// bus route added in Cloud Firestore, while serving pre-computed routes
/// (`T01`–`T04`) instantaneously from the local cache.
class RoadRoutingService {
  final http.Client _client;
  final Map<String, List<(double lat, double lng)>> _cache = {
    for (final entry in RoutePolylines.byRouteId.entries)
      entry.key: entry.value,
  };
  final Set<String> _inFlight = {};

  RoadRoutingService({http.Client? client}) : _client = client ?? http.Client();

  bool hasResolvedPath(String routeId) => _cache.containsKey(routeId);

  /// Returns the road-snapped polyline if already cached/pre-computed, or
  /// falls back to the route's stop coordinates until async resolution finishes.
  List<(double lat, double lng)> getPathForRoute(BusRoute route) {
    final cached = _cache[route.routeId];
    if (cached != null && cached.length >= 2) {
      return cached;
    }
    return route.roadPath;
  }

  /// Fetches and caches the driving road polyline from OSRM for any route not
  /// yet in the cache. Returns `true` if a new road path was fetched and stored.
  Future<bool> ensureRoadPath(BusRoute route) async {
    if (_cache.containsKey(route.routeId)) return false;
    if (route.stopsList.length < 2) return false;
    if (_inFlight.contains(route.routeId)) return false;

    _inFlight.add(route.routeId);
    try {
      final waypoints = route.stopsList
          .map((s) => '${s.longitude},${s.latitude}')
          .join(';');
      final uri = Uri.parse(
        'https://router.project-osrm.org/route/v1/driving/$waypoints'
        '?overview=full&geometries=geojson',
      );

      final response = await _client.get(uri).timeout(
            const Duration(seconds: 10),
          );
      if (response.statusCode != 200) return false;

      final decoded = jsonDecode(response.body);
      if (decoded is! Map<String, dynamic>) return false;
      final routes = decoded['routes'];
      if (routes is! List || routes.isEmpty) return false;

      final geometry = routes.first['geometry'];
      if (geometry is! Map<String, dynamic>) return false;
      final coords = geometry['coordinates'];
      if (coords is! List || coords.length < 2) return false;

      final parsed = <(double lat, double lng)>[];
      for (final item in coords) {
        if (item is List && item.length >= 2) {
          final lng = (item[0] as num).toDouble();
          final lat = (item[1] as num).toDouble();
          parsed.add((lat, lng));
        }
      }

      if (parsed.length >= 2) {
        _cache[route.routeId] = List.unmodifiable(parsed);
        return true;
      }
      return false;
    } catch (_) {
      // Offline or OSRM unreachable: keep graceful stop-to-stop fallback.
      return false;
    } finally {
      _inFlight.remove(route.routeId);
    }
  }

  void dispose() {
    _client.close();
  }
}
