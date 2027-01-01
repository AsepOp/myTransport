// AI-assisted: Google Antigravity (Gemini), see AI Log #2
import 'dart:async';

import 'package:flutter/foundation.dart';

import '../config/app_config.dart';
import '../data/seed_data.dart';
import '../models/bus_route.dart';
import '../models/crowdsync_summary.dart';
import '../models/incident_report.dart';
import '../models/live_bus.dart';
import '../services/location_service.dart';
import '../services/road_routing_service.dart';
import '../services/transit_backend_service.dart';
import '../utils/crowdsync_engine.dart';

/// Represents a stop paired with its parent route and distance from the user.
class NearbyStopInfo {
  final BusRoute route;
  final BusStop stop;
  final double distanceKm;

  const NearbyStopInfo({
    required this.route,
    required this.stop,
    required this.distanceKm,
  });
}

/// Manages bus routes, real-time Firestore streams, CrowdSync consensus,
/// incident report CRUD, and the authorized GPS prototype simulator.
class TransitProvider extends ChangeNotifier {
  final TransitBackendService _backend;
  final LocationService _locationService;
  final RoadRoutingService _roadRoutingService;

  List<BusRoute> _routes = List<BusRoute>.from(SeedData.routes);
  List<LiveBus> _liveBuses = SeedData.initialLiveBuses(DateTime.now());
  List<IncidentReport> _reports = [];

  String _searchQuery = '';
  bool _isSubmitting = false;
  String? _lastError;

  // Map renderer preference: defaults to interactive preview until API key is added.
  bool _useGoogleMaps = AppConfig.defaultUseGoogleMaps;

  // Geolocation state for nearby stops.
  double _userLat = LocationService.defaultUmtLat;
  double _userLng = LocationService.defaultUmtLng;
  bool _isLiveUserGps = false;

  // Authorized GPS simulator state (moves simulated buses along predefined routes).
  Timer? _simulatorTimer;
  bool _isSimulatorRunning = false;
  bool _isSteppingSimulator = false;
  bool _localPreviewOnly = false;
  bool _isDisposed = false;
  String? _simulatorNotice;
  final Map<String, double> _simProgress = {
    'bus_t01': 0.28,
    'bus_t02': 0.35,
    'bus_t03': 0.50,
    'bus_t04': 0.42,
  };
  final Map<String, DateTime> _lastSubmittedAt = {};

  StreamSubscription<List<BusRoute>>? _routesSub;
  StreamSubscription<List<LiveBus>>? _busesSub;
  StreamSubscription<List<IncidentReport>>? _reportsSub;

  TransitProvider({
    required this._backend,
    LocationService? locationService,
    RoadRoutingService? roadRoutingService,
  })  : _locationService = locationService ?? LocationService(),
        _roadRoutingService = roadRoutingService ?? RoadRoutingService() {
    // In local demo mode there is no auth gate on streams, so start immediately.
    // In Firebase mode, streams are started via startRealtimeSync() once authenticated
    // so Firestore Security Rules don't terminate listeners with PERMISSION_DENIED.
    if (!_backend.isFirebaseConnected) {
      _startStreams();
    }
    refreshUserLocation();
  }

  List<BusRoute> get routes => _routes;
  List<LiveBus> get liveBuses => _liveBuses;
  List<IncidentReport> get reports => _reports;
  String get searchQuery => _searchQuery;
  bool get isSubmitting => _isSubmitting;
  String? get lastError => _lastError;
  bool get useGoogleMaps => _useGoogleMaps;
  bool get isSimulatorRunning => _isSimulatorRunning;
  String? get simulatorNotice => _simulatorNotice;
  bool get isLiveUserGps => _isLiveUserGps;
  double get userLat => _userLat;
  double get userLng => _userLng;
  bool get isFirebaseConnected => _backend.isFirebaseConnected;

  List<BusRoute> get filteredRoutes {
    final q = _searchQuery.trim().toLowerCase();
    if (q.isEmpty) return _routes;
    return _routes.where((route) {
      final matchesHeader = route.routeNumber.toLowerCase().contains(q) ||
          route.originName.toLowerCase().contains(q) ||
          route.destinationName.toLowerCase().contains(q);
      final matchesStop =
          route.stopsList.any((s) => s.name.toLowerCase().contains(q));
      return matchesHeader || matchesStop;
    }).toList();
  }

  List<NearbyStopInfo> get nearbyStops {
    final items = <NearbyStopInfo>[];
    for (final route in _routes) {
      for (final stop in route.stopsList) {
        final dist = CrowdSyncEngine.distanceKm(
          _userLat,
          _userLng,
          stop.latitude,
          stop.longitude,
        );
        items.add(NearbyStopInfo(route: route, stop: stop, distanceKm: dist));
      }
    }
    items.sort((a, b) => a.distanceKm.compareTo(b.distanceKm));
    return items.take(5).toList();
  }

  List<({BusRoute route, CrowdSyncSummary summary})> get activeDelayAlerts {
    final alerts = <({BusRoute route, CrowdSyncSummary summary})>[];
    for (final route in _routes) {
      final summary = getCrowdSyncForRoute(route.routeId);
      if (summary.hasDelayAlert) {
        alerts.add((route: route, summary: summary));
      }
    }
    return alerts;
  }

  BusRoute? getRouteById(String routeId) {
    for (final route in _routes) {
      if (route.routeId == routeId) return route;
    }
    return null;
  }

  LiveBus? getLiveBusForRoute(String routeId) {
    for (final bus in _liveBuses) {
      if (bus.routeId == routeId) return bus;
    }
    return null;
  }

  CrowdSyncSummary getCrowdSyncForRoute(String routeId, {DateTime? now}) {
    return CrowdSyncEngine.evaluate(
      routeId: routeId,
      allReports: _reports,
      now: now,
    );
  }

  List<IncidentReport> getReportsForRoute(String routeId) {
    return _reports.where((r) => r.routeId == routeId).toList();
  }

  List<IncidentReport> getReportsByUser(String userId) {
    return _reports.where((r) => r.userId == userId).toList();
  }

  /// Returns road-snapped polyline coordinates for [route] (using pre-baked
  /// geometry for bundled routes and automatic OSRM routing for new routes).
  List<(double lat, double lng)> getRoadPathForRoute(BusRoute route) {
    return _roadRoutingService.getPathForRoute(route);
  }

  /// Resolves real road geometry via OSRM if [route] is not yet cached.
  Future<void> ensureRoadPathLoaded(BusRoute route) async {
    final updated = await _roadRoutingService.ensureRoadPath(route);
    if (updated) {
      _safeNotify();
    }
  }

  /// Direction-aware ETA for [targetStop] along [route]'s forward road path.
  ({bool hasPassed, int minutes}) getDirectionalEta({
    required BusRoute route,
    BusStop? targetStop,
  }) {
    final bus = getLiveBusForRoute(route.routeId);
    final summary = getCrowdSyncForRoute(route.routeId);
    final stop = targetStop ??
        (route.stopsList.isNotEmpty ? route.stopsList.last : null);
    if (bus == null || stop == null) {
      return (hasPassed: false, minutes: 6 + summary.estimatedDelayMinutes);
    }
    return CrowdSyncEngine.estimateDirectionalArrival(
      roadPath: getRoadPathForRoute(route),
      busLat: bus.latitude,
      busLng: bus.longitude,
      targetStop: stop,
      delayAdjustmentMins: summary.estimatedDelayMinutes,
    );
  }

  /// Returns the index of the next upcoming stop ahead of the live bus.
  int getNextUpcomingStopIndex(BusRoute route) {
    final stops = route.stopsList;
    if (stops.isEmpty) return 0;
    final bus = getLiveBusForRoute(route.routeId);
    if (bus == null) return 0;
    final path = getRoadPathForRoute(route);
    for (var i = 0; i < stops.length; i++) {
      final res = CrowdSyncEngine.estimateDirectionalArrival(
        roadPath: path,
        busLat: bus.latitude,
        busLng: bus.longitude,
        targetStop: stops[i],
      );
      if (!res.hasPassed) return i;
    }
    return stops.length - 1;
  }

  /// Computes approximate rule-based ETA (minutes) for a specific stop.
  int getEstimatedEtaMinutes({
    required BusRoute route,
    BusStop? targetStop,
  }) {
    return getDirectionalEta(route: route, targetStop: targetStop).minutes;
  }

  void setSearchQuery(String value) {
    if (_searchQuery == value) return;
    _searchQuery = value;
    _safeNotify();
  }

  void toggleMapRenderer(bool useGoogle) {
    if (_useGoogleMaps == useGoogle) return;
    _useGoogleMaps = useGoogle;
    _safeNotify();
  }

  Future<({double lat, double lng, bool isLiveGps})> refreshUserLocation() async {
    final loc = await _locationService.getCurrentOrDefault();
    if (_isDisposed) {
      return (lat: _userLat, lng: _userLng, isLiveGps: _isLiveUserGps);
    }
    // Preserve an existing real GPS fix if a subsequent indoor refresh times out.
    if (loc.isLiveGps || !_isLiveUserGps) {
      _userLat = loc.lat;
      _userLng = loc.lng;
      _isLiveUserGps = loc.isLiveGps;
      _safeNotify();
    }
    return (lat: _userLat, lng: _userLng, isLiveGps: _isLiveUserGps);
  }

  /// Starts (or restarts) real-time backend streams after authentication.
  void startRealtimeSync() {
    if (_isDisposed) return;
    _lastError = null;
    _startStreams();
  }

  /// Stops simulator, cancels active Firestore streams, and resets session state
  /// before signing out so listeners don't hit PERMISSION_DENIED.
  void handleSignOut() {
    stopSimulator();
    _cancelStreams();
    _searchQuery = '';
    _simulatorNotice = null;
    _localPreviewOnly = false;
    _lastError = null;
    _lastSubmittedAt.clear();
    _reports = [];
    _routes = List<BusRoute>.from(SeedData.routes);
    _liveBuses = SeedData.initialLiveBuses(DateTime.now());
    _safeNotify();
  }

  Future<void> seedCloudDataIfNeeded() async {
    await _backend.seedInitialDataIfEmpty();
  }

  // --- Anti-Spoofing Helpers (Cooldown + GPS Proximity) ---

  /// Returns remaining cooldown seconds before [userId] can submit another new
  /// report for [routeId], or `0` if allowed now.
  int remainingCooldownSeconds({
    required String userId,
    required String routeId,
    DateTime? now,
  }) {
    final reference = now ?? DateTime.now();
    const cooldownSecs = AppConfig.reportCooldownMinutes * 60;
    var maxRemaining = 0;

    final localLast = _lastSubmittedAt['$userId|$routeId'];
    if (localLast != null) {
      final remaining =
          cooldownSecs - reference.difference(localLast).inSeconds;
      if (remaining > maxRemaining) {
        maxRemaining = remaining;
      }
    }

    for (final r in _reports) {
      if (r.userId == userId &&
          r.routeId == routeId &&
          !r.isExpiredAt(reference)) {
        final elapsed = reference.difference(r.timestamp).inSeconds;
        final remaining = cooldownSecs - elapsed;
        if (remaining > maxRemaining) {
          maxRemaining = remaining;
        }
      }
    }
    return maxRemaining;
  }

  /// Shortest distance (km) from the user's current coordinates to [route] or its live bus.
  double getUserDistanceToRouteKm(BusRoute route) {
    return CrowdSyncEngine.distanceToRouteKm(
      lat: _userLat,
      lng: _userLng,
      route: route,
      liveBus: getLiveBusForRoute(route.routeId),
    );
  }

  /// Returns `true` if the user is within [AppConfig.proximityRadiusKm] of [route],
  /// or if live device GPS is unavailable (prototype fallback mode).
  bool isUserWithinRouteProximity(BusRoute route) {
    if (!_isLiveUserGps) return true;
    return CrowdSyncEngine.isWithinRouteProximity(
      lat: _userLat,
      lng: _userLng,
      route: route,
      liveBus: getLiveBusForRoute(route.routeId),
    );
  }

  // --- Incident Report CRUD ---

  Future<bool> submitIncidentReport({
    required String userId,
    required String reporterName,
    required String routeId,
    required String issueType,
    required String occupancyLevel,
    required String description,
  }) async {
    final now = DateTime.now();

    // 1. Anti-spam cooldown guard per user per route
    final waitSecs = remainingCooldownSeconds(
      userId: userId,
      routeId: routeId,
      now: now,
    );
    if (waitSecs > 0) {
      final waitMins = (waitSecs / 60).ceil();
      _lastError =
          'Please wait ~$waitMins min before submitting another report on this route (you can edit your existing report below).';
      _safeNotify();
      return false;
    }

    // 2. GPS proximity guard when live phone GPS is active
    final route = getRouteById(routeId);
    if (route != null && !isUserWithinRouteProximity(route)) {
      final dist = getUserDistanceToRouteKm(route).toStringAsFixed(1);
      _lastError =
          'Location check: you are $dist km from Route ${route.routeNumber}. Move within ${AppConfig.proximityRadiusKm.toStringAsFixed(1)} km of the route to submit a live report.';
      _safeNotify();
      return false;
    }

    _isSubmitting = true;
    _lastError = null;
    _safeNotify();

    try {
      final bus = getLiveBusForRoute(routeId);
      final report = IncidentReport(
        reportId: '',
        userId: userId,
        reporterName: reporterName,
        busId: bus?.busId ?? 'bus_$routeId',
        routeId: routeId,
        issueType: issueType,
        occupancyLevel: occupancyLevel,
        description: description.trim(),
        timestamp: now,
        expiresAt:
            now.add(const Duration(minutes: AppConfig.reportExpiryMinutes)),
      );
      await _backend.createIncidentReport(report);
      _lastSubmittedAt['$userId|$routeId'] = now;
      return true;
    } catch (e) {
      _lastError = _cleanError(e);
      return false;
    } finally {
      _isSubmitting = false;
      _safeNotify();
    }
  }

  Future<bool> updateIncidentReport({
    required String reportId,
    required String issueType,
    required String occupancyLevel,
    required String description,
  }) async {
    _isSubmitting = true;
    _lastError = null;
    _safeNotify();

    try {
      await _backend.updateIncidentReport(
        reportId: reportId,
        issueType: issueType,
        occupancyLevel: occupancyLevel,
        description: description.trim(),
      );
      return true;
    } catch (e) {
      _lastError = _cleanError(e);
      return false;
    } finally {
      _isSubmitting = false;
      _safeNotify();
    }
  }

  Future<bool> deleteIncidentReport(String reportId) async {
    _lastError = null;
    try {
      await _backend.deleteIncidentReport(reportId);
      return true;
    } catch (e) {
      _lastError = _cleanError(e);
      _safeNotify();
      return false;
    }
  }

  // --- Authorized Prototype GPS Simulator ---

  void startSimulator() {
    if (_isSimulatorRunning || _isDisposed) return;
    _isSimulatorRunning = true;
    _simulatorNotice = null;
    _safeNotify();

    stepSimulatorOnce();
    _simulatorTimer = Timer.periodic(
      const Duration(seconds: 3),
      (_) => stepSimulatorOnce(),
    );
  }

  void stopSimulator() {
    _simulatorTimer?.cancel();
    _simulatorTimer = null;
    if (_isSimulatorRunning) {
      _isSimulatorRunning = false;
      _safeNotify();
    }
  }

  void dismissSimulatorNotice() {
    if (_simulatorNotice != null) {
      _simulatorNotice = null;
      _safeNotify();
    }
  }

  /// Ensures every active route in [_routes] has a corresponding [LiveBus]
  /// entry even if Firestore's `live_buses` collection only contains a subset.
  List<LiveBus> _mergeMissingRouteBuses(List<LiveBus> incoming) {
    final merged = List<LiveBus>.from(incoming);
    final now = DateTime.now();
    final defaults = SeedData.initialLiveBuses(now);

    for (final route in _routes) {
      final hasBus = merged.any((b) => b.routeId == route.routeId);
      if (hasBus) continue;

      LiveBus? seeded;
      for (final d in defaults) {
        if (d.routeId == route.routeId) {
          seeded = d;
          break;
        }
      }
      if (seeded != null) {
        merged.add(seeded);
      } else if (route.stopsList.isNotEmpty) {
        final first = route.stopsList.first;
        merged.add(
          LiveBus(
            busId: 'bus_${route.routeId}',
            routeId: route.routeId,
            latitude: first.latitude,
            longitude: first.longitude,
            estimatedArrivalMins: 8,
            occupancyStatus: OccupancyLevels.unknown,
            updatedBy: 'authorized_simulator',
            simulationMode: true,
            lastUpdated: now,
          ),
        );
      }
    }
    return merged;
  }

  /// Advances simulated buses one step along their routes.
  Future<void> stepSimulatorOnce({double stepFraction = 0.05}) async {
    if (_isSteppingSimulator || _isDisposed) return;
    _isSteppingSimulator = true;

    try {
      _liveBuses = _mergeMissingRouteBuses(_liveBuses);
      final targetBusIds = _liveBuses.map((b) => b.busId).toList();
      final now = DateTime.now();

      for (final busId in targetBusIds) {
        if (_isDisposed) return;
        final busIdx = _liveBuses.indexWhere((b) => b.busId == busId);
        if (busIdx < 0) continue;

        final currentBus = _liveBuses[busIdx];
        final route = getRouteById(currentBus.routeId);
        if (route == null || route.stopsList.length < 2) continue;

        final nextT = ((_simProgress[busId] ?? 0.0) + stepFraction) % 1.0;
        _simProgress[busId] = nextT;

        final pos = CrowdSyncEngine.interpolateAlongPath(
          getRoadPathForRoute(route),
          nextT,
        );
        final summary = getCrowdSyncForRoute(route.routeId, now: now);
        final eta = CrowdSyncEngine.estimateDirectionalArrival(
          roadPath: getRoadPathForRoute(route),
          busLat: pos.lat,
          busLng: pos.lng,
          targetStop: route.stopsList.last,
          delayAdjustmentMins: summary.estimatedDelayMinutes,
        ).minutes;

        final updatedBus = currentBus.copyWith(
          latitude: pos.lat,
          longitude: pos.lng,
          estimatedArrivalMins: eta,
          occupancyStatus: summary.occupancyStatus,
          updatedBy: 'authorized_simulator',
          simulationMode: true,
          lastUpdated: now,
        );

        if (_localPreviewOnly) {
          final freshIdx = _liveBuses.indexWhere((b) => b.busId == busId);
          if (freshIdx >= 0) {
            _liveBuses = List<LiveBus>.from(_liveBuses)..[freshIdx] = updatedBus;
          }
          continue;
        }

        try {
          await _backend.updateSimulatedBusPosition(updatedBus);
          if (_isDisposed) return;
          _simulatorNotice = null;
        } catch (_) {
          if (_isDisposed) return;
          // When connected to Firebase with a standard 'passenger' role, Firestore
          // Security Rules protect live_buses from direct passenger writes.
          // Lock into local preview mode so Firestore rollback snapshots don't
          // overwrite simulated positions back to stale coordinates.
          _localPreviewOnly = true;
          final freshIdx = _liveBuses.indexWhere((b) => b.busId == busId);
          if (freshIdx >= 0) {
            _liveBuses = List<LiveBus>.from(_liveBuses)..[freshIdx] = updatedBus;
          }
          _simulatorNotice =
              'Demo preview mode — bus movement is simulated locally on your device.';
        }
      }
      _safeNotify();
    } finally {
      _isSteppingSimulator = false;
    }
  }

  void _cancelStreams() {
    _routesSub?.cancel();
    _routesSub = null;
    _busesSub?.cancel();
    _busesSub = null;
    _reportsSub?.cancel();
    _reportsSub = null;
  }

  void _startStreams() {
    _cancelStreams();

    _routesSub = _backend.streamRoutes().listen(
      (data) {
        if (_isDisposed) return;
        _routes = data;
        _liveBuses = _mergeMissingRouteBuses(_liveBuses);
        _safeNotify();
        for (final route in data) {
          if (!_roadRoutingService.hasResolvedPath(route.routeId)) {
            unawaited(ensureRoadPathLoaded(route));
          }
        }
      },
      onError: (Object e) {
        _lastError = _cleanError(e);
        _safeNotify();
      },
    );

    _busesSub = _backend.streamLiveBuses().listen(
      (data) {
        if (_isDisposed || _localPreviewOnly) return;
        _liveBuses = _mergeMissingRouteBuses(data);
        _safeNotify();
      },
      onError: (Object e) {
        _lastError = _cleanError(e);
        _safeNotify();
      },
    );

    _reportsSub = _backend.streamIncidentReports().listen(
      (data) {
        if (_isDisposed) return;
        _reports = data;
        _safeNotify();
      },
      onError: (Object e) {
        _lastError = _cleanError(e);
        _safeNotify();
      },
    );
  }

  void _safeNotify() {
    if (!_isDisposed) {
      notifyListeners();
    }
  }

  String _cleanError(Object e) {
    final text = e.toString();
    return text.startsWith('Exception: ') ? text.substring(11) : text;
  }

  @override
  void dispose() {
    _isDisposed = true;
    _simulatorTimer?.cancel();
    _cancelStreams();
    _roadRoutingService.dispose();
    super.dispose();
  }
}
