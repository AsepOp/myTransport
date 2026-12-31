import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:my_transport/models/bus_route.dart';
import 'package:my_transport/models/incident_report.dart';
import 'package:my_transport/providers/transit_provider.dart';
import 'package:my_transport/services/demo_backend_service.dart';
import 'package:my_transport/services/location_service.dart';
import 'package:my_transport/services/road_routing_service.dart';
import 'package:my_transport/utils/crowdsync_engine.dart';
import 'package:my_transport/utils/formatters.dart';

class _StubLocationService extends LocationService {
  final double lat;
  final double lng;
  final bool liveGps;

  _StubLocationService({
    this.lat = LocationService.defaultUmtLat,
    this.lng = LocationService.defaultUmtLng,
    this.liveGps = false,
  });

  @override
  Future<({double lat, double lng, bool isLiveGps})> getCurrentOrDefault() async {
    return (
      lat: lat,
      lng: lng,
      isLiveGps: liveGps,
    );
  }
}

class _FirebaseModeDemoBackend extends DemoBackendService {
  int streamSubscriptions = 0;

  @override
  bool get isFirebaseConnected => true;

  @override
  Stream<List<BusRoute>> streamRoutes() {
    streamSubscriptions++;
    return super.streamRoutes();
  }
}

void main() {
  group('CrowdSyncEngine', () {
    final now = DateTime(2026, 12, 19, 9, 0);

    IncidentReport makeReport({
      required String id,
      String? userId,
      String routeId = 'route_t01',
      String issueType = IssueTypes.crowd,
      required String occupancy,
      required int minutesAgo,
      int expiresInMinutes = 20,
    }) {
      return IncidentReport(
        reportId: id,
        userId: userId ?? 'u_$id',
        busId: 'bus_t01',
        routeId: routeId,
        issueType: issueType,
        occupancyLevel: occupancy,
        description: 'Test commuter report $id',
        timestamp: now.subtract(Duration(minutes: minutesAgo)),
        expiresAt: now.add(Duration(minutes: expiresInMinutes)),
      );
    }

    test('computes majority occupancy matching proposal illustrative case', () {
      // Proposal Section 4.6 illustrative table: Low (8m), Full (6m), Full (3m) -> Full (2 of 3)
      final reports = [
        makeReport(id: '1', occupancy: OccupancyLevels.low, minutesAgo: 8),
        makeReport(id: '2', occupancy: OccupancyLevels.full, minutesAgo: 6),
        makeReport(id: '3', occupancy: OccupancyLevels.full, minutesAgo: 3),
      ];

      final summary = CrowdSyncEngine.evaluate(
        routeId: 'route_t01',
        allReports: reports,
        now: now,
      );

      expect(summary.occupancyStatus, OccupancyLevels.full);
      expect(summary.winningVotes, 2);
      expect(summary.totalValidReports, 3);
      expect(summary.voteBadgeText, 'Full (2 of 3)');
      expect(summary.hasDelayAlert, isFalse);
    });

    test('returns Unknown / Unverified on tied or stale/expired reports', () {
      final tiedReports = [
        makeReport(id: '1', occupancy: OccupancyLevels.low, minutesAgo: 4),
        makeReport(id: '2', occupancy: OccupancyLevels.full, minutesAgo: 2),
      ];

      final tiedSummary = CrowdSyncEngine.evaluate(
        routeId: 'route_t01',
        allReports: tiedReports,
        now: now,
      );
      expect(tiedSummary.occupancyStatus, OccupancyLevels.unknown);
      expect(tiedSummary.isVerified, isFalse);

      final staleReports = [
        makeReport(
          id: '3',
          occupancy: OccupancyLevels.full,
          minutesAgo: 25,
          expiresInMinutes: -5,
        ),
      ];
      final staleSummary = CrowdSyncEngine.evaluate(
        routeId: 'route_t01',
        allReports: staleReports,
        now: now,
      );
      expect(staleSummary.occupancyStatus, OccupancyLevels.unknown);
      expect(staleSummary.totalValidReports, 0);
    });

    test('triggers rule-based delay alert when >= 2 recent delay reports exist', () {
      final reports = [
        makeReport(
          id: '1',
          issueType: IssueTypes.delay,
          occupancy: OccupancyLevels.moderate,
          minutesAgo: 5,
        ),
        makeReport(
          id: '2',
          issueType: IssueTypes.delay,
          occupancy: OccupancyLevels.moderate,
          minutesAgo: 2,
        ),
      ];

      final summary = CrowdSyncEngine.evaluate(
        routeId: 'route_t01',
        allReports: reports,
        now: now,
      );

      expect(summary.hasDelayAlert, isTrue);
      expect(summary.recentDelayReports, 2);
      expect(summary.estimatedDelayMinutes, greaterThan(0));
    });

    test('deduplicates repeated reports from the same user to block vote spoofing', () {
      // One malicious user submits 3 Delay/Full reports; another submits 1 Low.
      final reports = [
        makeReport(
          id: '1',
          userId: 'spammer',
          issueType: IssueTypes.delay,
          occupancy: OccupancyLevels.full,
          minutesAgo: 6,
        ),
        makeReport(
          id: '2',
          userId: 'spammer',
          issueType: IssueTypes.delay,
          occupancy: OccupancyLevels.full,
          minutesAgo: 4,
        ),
        makeReport(
          id: '3',
          userId: 'spammer',
          issueType: IssueTypes.delay,
          occupancy: OccupancyLevels.full,
          minutesAgo: 1,
        ),
        makeReport(
          id: '4',
          userId: 'honest_rider',
          issueType: IssueTypes.crowd,
          occupancy: OccupancyLevels.low,
          minutesAgo: 2,
        ),
      ];

      final summary = CrowdSyncEngine.evaluate(
        routeId: 'route_t01',
        allReports: reports,
        now: now,
      );

      // Spammer only gets 1 active vote -> tied 1-1 -> Unknown & no delay alert!
      expect(summary.totalValidReports, 2);
      expect(summary.recentDelayReports, 1);
      expect(summary.hasDelayAlert, isFalse);
      expect(summary.occupancyStatus, OccupancyLevels.unknown);
    });

    test('checks GPS proximity against route stops and rejects distant reporters', () {
      const route = BusRoute(
        routeId: 'route_t01',
        routeNumber: 'T01',
        originName: 'Kampus (UMT)',
        destinationName: 'Bandar Kuala Terengganu',
        stopsList: [
          BusStop(name: 'Pintu Utama UMT', latitude: 5.4058, longitude: 103.0890),
          BusStop(name: 'KTCC', latitude: 5.3302, longitude: 103.1408),
        ],
        scheduledDepartures: ['08:00'],
      );

      // Nearby student at UMT (~0.1 km) passes proximity check
      expect(
        CrowdSyncEngine.isWithinRouteProximity(
          lat: 5.4060,
          lng: 103.0895,
          route: route,
        ),
        isTrue,
      );

      // Distant person in Kuala Lumpur (~300 km away) is rejected
      expect(
        CrowdSyncEngine.isWithinRouteProximity(
          lat: 3.1390,
          lng: 101.6869,
          route: route,
        ),
        isFalse,
      );
    });
  });

  group('AppValidators', () {
    test('rejects invalid email and short password', () {
      expect(AppValidators.validateEmail('invalid-email'), isNotNull);
      expect(AppValidators.validateEmail('student@umt.edu.my'), isNull);
      expect(AppValidators.validatePassword('123'), isNotNull);
      expect(AppValidators.validatePassword('password123'), isNull);
      expect(
        AppValidators.validateConfirmPassword('different', 'password123'),
        isNotNull,
      );
      expect(
        AppValidators.validateConfirmPassword('password123', 'password123'),
        isNull,
      );
    });

    test('validates incident report descriptions', () {
      expect(AppValidators.validateReportDescription(''), isNotNull);
      expect(AppValidators.validateReportDescription('short'), isNotNull);
      expect(
        AppValidators.validateReportDescription('Traffic jam near Gong Badak'),
        isNull,
      );
    });
  });

  group('RoadRoutingService', () {
    test('automatically resolves and caches OSRM road geometry for new routes', () async {
      var calls = 0;
      final mockClient = MockClient((request) async {
        calls++;
        return http.Response(
          jsonEncode({
            'routes': [
              {
                'geometry': {
                  'coordinates': [
                    [103.0890, 5.4058],
                    [103.0910, 5.3900],
                    [103.0950, 5.3770],
                  ],
                },
              },
            ],
          }),
          200,
        );
      });

      final service = RoadRoutingService(client: mockClient);
      addTearDown(service.dispose);

      const newRoute = BusRoute(
        routeId: 'route_t05',
        routeNumber: 'T05',
        originName: 'UMT',
        destinationName: 'Airport',
        stopsList: [
          BusStop(name: 'UMT', latitude: 5.4058, longitude: 103.0890),
          BusStop(name: 'Airport', latitude: 5.3770, longitude: 103.0950),
        ],
        scheduledDepartures: ['08:00'],
      );

      expect(service.hasResolvedPath('route_t05'), isFalse);
      final fetched = await service.ensureRoadPath(newRoute);
      expect(fetched, isTrue);
      expect(calls, 1);
      expect(service.getPathForRoute(newRoute).length, 3);

      // Second call hits cache without making another HTTP request.
      final fetchedAgain = await service.ensureRoadPath(newRoute);
      expect(fetchedAgain, isFalse);
      expect(calls, 1);
    });
  });

  group('TransitProvider lifecycle & simulator', () {
    test('defers Firebase streams until authenticated and resets on sign-out', () async {
      final backend = _FirebaseModeDemoBackend();
      final provider = TransitProvider(
        backend: backend,
        locationService: _StubLocationService(),
      );
      addTearDown(() {
        provider.dispose();
        backend.dispose();
      });

      // Should not subscribe while unauthenticated in Firebase mode.
      expect(backend.streamSubscriptions, 0);

      // Subscribes once authenticated.
      provider.startRealtimeSync();
      expect(backend.streamSubscriptions, 1);

      // Start simulator and verify handleSignOut stops it and clears state.
      provider.startSimulator();
      provider.setSearchQuery('T01');
      expect(provider.isSimulatorRunning, isTrue);

      provider.handleSignOut();
      expect(provider.isSimulatorRunning, isFalse);
      expect(provider.searchQuery, isEmpty);
      expect(provider.reports, isEmpty);
    });

    test('steps all simulated buses including T03 and T04', () async {
      final backend = DemoBackendService();
      final provider = TransitProvider(
        backend: backend,
        locationService: _StubLocationService(),
      );
      addTearDown(() {
        provider.dispose();
        backend.dispose();
      });

      final beforeT03 = provider.getLiveBusForRoute('route_t03')!;
      final beforeT04 = provider.getLiveBusForRoute('route_t04')!;

      await provider.stepSimulatorOnce();

      final afterT03 = provider.getLiveBusForRoute('route_t03')!;
      final afterT04 = provider.getLiveBusForRoute('route_t04')!;

      expect(
        afterT03.latitude != beforeT03.latitude ||
            afterT03.longitude != beforeT03.longitude,
        isTrue,
      );
      expect(
        afterT04.latitude != beforeT04.latitude ||
            afterT04.longitude != beforeT04.longitude,
        isTrue,
      );
    });

    test('enforces per-route submission cooldown and live GPS proximity guard', () async {
      final backend = DemoBackendService();
      final nearProvider = TransitProvider(
        backend: backend,
        locationService: _StubLocationService(
          lat: 5.4058,
          lng: 103.0890,
          liveGps: true,
        ),
      );
      addTearDown(() {
        nearProvider.dispose();
        backend.dispose();
      });

      await nearProvider.refreshUserLocation();

      // First submission near UMT succeeds
      final firstOk = await nearProvider.submitIncidentReport(
        userId: 'rider_1',
        reporterName: 'Hasif',
        routeId: 'route_t01',
        issueType: IssueTypes.crowd,
        occupancyLevel: OccupancyLevels.moderate,
        description: 'Standing room filling up near UMT gate',
      );
      expect(firstOk, isTrue);

      // Immediate second submission on the same route is blocked by cooldown
      final secondOk = await nearProvider.submitIncidentReport(
        userId: 'rider_1',
        reporterName: 'Hasif',
        routeId: 'route_t01',
        issueType: IssueTypes.delay,
        occupancyLevel: OccupancyLevels.full,
        description: 'Trying to spam a second report immediately',
      );
      expect(secondOk, isFalse);
      expect(nearProvider.lastError, contains('wait'));

      // Distant reporter with live GPS in KL is blocked by proximity check
      final farBackend = DemoBackendService();
      final farProvider = TransitProvider(
        backend: farBackend,
        locationService: _StubLocationService(
          lat: 3.1390,
          lng: 101.6869,
          liveGps: true,
        ),
      );
      addTearDown(() {
        farProvider.dispose();
        farBackend.dispose();
      });
      await farProvider.refreshUserLocation();

      final farOk = await farProvider.submitIncidentReport(
        userId: 'far_user',
        reporterName: 'Remote',
        routeId: 'route_t01',
        issueType: IssueTypes.delay,
        occupancyLevel: OccupancyLevels.full,
        description: 'Fake delay report submitted from another state',
      );
      expect(farOk, isFalse);
      expect(farProvider.lastError, contains('Location check'));
    });
  });
}
