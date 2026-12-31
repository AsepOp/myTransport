import 'dart:async';

import '../models/app_user.dart';
import '../models/bus_route.dart';
import '../models/incident_report.dart';
import '../models/live_bus.dart';

/// Unified contract for authentication and Firestore CRUD operations.
/// Implemented by [FirebaseBackendService] (production Firebase) and
/// [DemoBackendService] (automatic local fallback when Firebase is unconfigured).
abstract class TransitBackendService {
  bool get isFirebaseConnected;

  // --- Authentication & User Profile (`users/{userId}`) ---
  Future<AppUser?> restoreSession();

  Future<AppUser> signIn({
    required String email,
    required String password,
  });

  Future<AppUser> register({
    required String fullName,
    required String email,
    required String password,
  });

  Future<void> signOut();

  Future<AppUser> updateUserName({
    required String userId,
    required String fullName,
  });

  Future<AppUser> toggleFavoriteRoute({
    required String userId,
    required String routeId,
    required List<String> currentFavorites,
  });

  // --- Routes (`routes/{routeId}`) ---
  Stream<List<BusRoute>> streamRoutes();

  Future<void> seedInitialDataIfEmpty();

  // --- Live Buses (`live_buses/{busId}`) ---
  Stream<List<LiveBus>> streamLiveBuses();

  Future<void> updateSimulatedBusPosition(LiveBus bus);

  // --- Incident Reports (`incident_reports/{reportId}`) ---
  Stream<List<IncidentReport>> streamIncidentReports();

  Future<void> createIncidentReport(IncidentReport report);

  Future<void> updateIncidentReport({
    required String reportId,
    required String issueType,
    required String occupancyLevel,
    required String description,
  });

  /// Document-level Firestore delete (`doc(reportId).delete()`).
  Future<void> deleteIncidentReport(String reportId);

  void dispose();
}
