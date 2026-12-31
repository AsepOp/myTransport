import 'dart:async';

import '../data/seed_data.dart';
import '../models/app_user.dart';
import '../models/bus_route.dart';
import '../models/incident_report.dart';
import '../models/live_bus.dart';
import 'transit_backend_service.dart';

/// Reactive in-memory backend used automatically when Firebase config files
/// (`google-services.json` / `firebase_options.dart`) have not been added yet.
/// Supports full register/login, favorites, real-time bus stream, and CRUD.
class DemoBackendService implements TransitBackendService {
  final Map<String, ({AppUser user, String password})> _accounts = {};
  AppUser? _activeUser;

  final List<BusRoute> _routes = List<BusRoute>.from(SeedData.routes);
  late final List<LiveBus> _liveBuses;
  late final List<IncidentReport> _reports;

  final _routesController = StreamController<List<BusRoute>>.broadcast();
  final _busesController = StreamController<List<LiveBus>>.broadcast();
  final _reportsController = StreamController<List<IncidentReport>>.broadcast();

  int _reportCounter = 100;

  DemoBackendService() {
    final now = DateTime.now();
    _liveBuses = SeedData.initialLiveBuses(now);
    _reports = SeedData.initialReports(now);

    // Pre-seeded demo student account so testing works immediately on launch.
    final demoPassenger = AppUser(
      userId: 'demo_student_1',
      fullName: 'Hasif Harith',
      email: 'student@umt.edu.my',
      role: 'passenger',
      favoriteRoutes: const ['route_t01', 'route_t03'],
      createdAt: now.subtract(const Duration(days: 7)),
    );
    _accounts['student@umt.edu.my'] = (
      user: demoPassenger,
      password: 'password123',
    );
  }

  @override
  bool get isFirebaseConnected => false;

  @override
  Future<AppUser?> restoreSession() async {
    await Future<void>.delayed(const Duration(milliseconds: 250));
    return _activeUser;
  }

  @override
  Future<AppUser> signIn({
    required String email,
    required String password,
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 300));
    final key = email.trim().toLowerCase();
    final record = _accounts[key];
    if (record == null || record.password != password) {
      throw Exception(
        'Invalid credentials. Try student@umt.edu.my / password123 or register a new account.',
      );
    }
    _activeUser = record.user;
    return record.user;
  }

  @override
  Future<AppUser> register({
    required String fullName,
    required String email,
    required String password,
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 300));
    final key = email.trim().toLowerCase();
    if (_accounts.containsKey(key)) {
      throw Exception('An account already exists for that email address.');
    }

    final newUser = AppUser(
      userId: 'demo_user_${DateTime.now().millisecondsSinceEpoch}',
      fullName: fullName.trim(),
      email: email.trim(),
      role: 'passenger',
      favoriteRoutes: const ['route_t01'],
      createdAt: DateTime.now(),
    );

    _accounts[key] = (user: newUser, password: password);
    _activeUser = newUser;
    return newUser;
  }

  @override
  Future<void> signOut() async {
    await Future<void>.delayed(const Duration(milliseconds: 150));
    _activeUser = null;
  }

  @override
  Future<AppUser> updateUserName({
    required String userId,
    required String fullName,
  }) async {
    final trimmed = fullName.trim();
    for (final entry in _accounts.entries) {
      if (entry.value.user.userId == userId) {
        final updated = entry.value.user.copyWith(fullName: trimmed);
        _accounts[entry.key] = (user: updated, password: entry.value.password);
        if (_activeUser?.userId == userId) {
          _activeUser = updated;
        }
        return updated;
      }
    }
    throw Exception('User record not found.');
  }

  @override
  Future<AppUser> toggleFavoriteRoute({
    required String userId,
    required String routeId,
    required List<String> currentFavorites,
  }) async {
    final nextFavs = List<String>.from(currentFavorites);
    if (nextFavs.contains(routeId)) {
      nextFavs.remove(routeId);
    } else {
      nextFavs.add(routeId);
    }

    for (final entry in _accounts.entries) {
      if (entry.value.user.userId == userId) {
        final updated = entry.value.user.copyWith(favoriteRoutes: nextFavs);
        _accounts[entry.key] = (user: updated, password: entry.value.password);
        if (_activeUser?.userId == userId) {
          _activeUser = updated;
        }
        return updated;
      }
    }
    throw Exception('User record not found.');
  }

  @override
  Stream<List<BusRoute>> streamRoutes() async* {
    yield List<BusRoute>.unmodifiable(_routes);
    yield* _routesController.stream;
  }

  @override
  Future<void> seedInitialDataIfEmpty() async {}

  @override
  Stream<List<LiveBus>> streamLiveBuses() async* {
    yield List<LiveBus>.unmodifiable(_liveBuses);
    yield* _busesController.stream;
  }

  @override
  Future<void> updateSimulatedBusPosition(LiveBus bus) async {
    final idx = _liveBuses.indexWhere((b) => b.busId == bus.busId);
    if (idx >= 0) {
      _liveBuses[idx] = bus;
    } else {
      _liveBuses.add(bus);
    }
    if (!_busesController.isClosed) {
      _busesController.add(List<LiveBus>.unmodifiable(_liveBuses));
    }
  }

  @override
  Stream<List<IncidentReport>> streamIncidentReports() async* {
    yield _sortedReports();
    yield* _reportsController.stream;
  }

  @override
  Future<void> createIncidentReport(IncidentReport report) async {
    _reportCounter++;
    final created = IncidentReport(
      reportId: 'rep_local_$_reportCounter',
      userId: report.userId,
      reporterName: report.reporterName,
      busId: report.busId,
      routeId: report.routeId,
      issueType: report.issueType,
      occupancyLevel: report.occupancyLevel,
      description: report.description.trim(),
      timestamp: report.timestamp,
      expiresAt: report.expiresAt,
    );
    _reports.insert(0, created);
    _emitReports();
  }

  @override
  Future<void> updateIncidentReport({
    required String reportId,
    required String issueType,
    required String occupancyLevel,
    required String description,
  }) async {
    final idx = _reports.indexWhere((r) => r.reportId == reportId);
    if (idx < 0) throw Exception('Report not found.');
    _reports[idx] = _reports[idx].copyWith(
      issueType: issueType,
      occupancyLevel: occupancyLevel,
      description: description.trim(),
    );
    _emitReports();
  }

  @override
  Future<void> deleteIncidentReport(String reportId) async {
    _reports.removeWhere((r) => r.reportId == reportId);
    _emitReports();
  }

  List<IncidentReport> _sortedReports() {
    final copy = List<IncidentReport>.from(_reports)
      ..sort((a, b) => b.timestamp.compareTo(a.timestamp));
    return List<IncidentReport>.unmodifiable(copy);
  }

  void _emitReports() {
    if (!_reportsController.isClosed) {
      _reportsController.add(_sortedReports());
    }
  }

  @override
  void dispose() {
    _routesController.close();
    _busesController.close();
    _reportsController.close();
  }
}
