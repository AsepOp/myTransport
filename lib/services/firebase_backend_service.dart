import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../data/seed_data.dart';
import '../models/app_user.dart';
import '../models/bus_route.dart';
import '../models/incident_report.dart';
import '../models/live_bus.dart';
import 'transit_backend_service.dart';

/// Production backend powered by Firebase Authentication and Cloud Firestore.
class FirebaseBackendService implements TransitBackendService {
  final FirebaseAuth _auth;
  final FirebaseFirestore _firestore;

  FirebaseBackendService({
    FirebaseAuth? auth,
    FirebaseFirestore? firestore,
  })  : _auth = auth ?? FirebaseAuth.instance,
        _firestore = firestore ?? FirebaseFirestore.instance;

  @override
  bool get isFirebaseConnected => true;

  CollectionReference<Map<String, dynamic>> get _usersRef =>
      _firestore.collection('users');

  CollectionReference<Map<String, dynamic>> get _routesRef =>
      _firestore.collection('routes');

  CollectionReference<Map<String, dynamic>> get _liveBusesRef =>
      _firestore.collection('live_buses');

  CollectionReference<Map<String, dynamic>> get _reportsRef =>
      _firestore.collection('incident_reports');

  @override
  Future<AppUser?> restoreSession() async {
    final current = _auth.currentUser;
    if (current == null) return null;
    return _fetchOrCreateUserDoc(current);
  }

  @override
  Future<AppUser> signIn({
    required String email,
    required String password,
  }) async {
    try {
      final cred = await _auth.signInWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      final user = cred.user;
      if (user == null) {
        throw Exception('Sign-in failed. Please try again.');
      }
      return await _fetchOrCreateUserDoc(user);
    } on FirebaseAuthException catch (e) {
      throw Exception(_mapAuthError(e));
    }
  }

  @override
  Future<AppUser> register({
    required String fullName,
    required String email,
    required String password,
  }) async {
    try {
      final cred = await _auth.createUserWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      final user = cred.user;
      if (user == null) {
        throw Exception('Registration failed. Please try again.');
      }

      await user.updateDisplayName(fullName.trim());

      final appUser = AppUser(
        userId: user.uid,
        fullName: fullName.trim(),
        email: email.trim(),
        role: 'passenger',
        favoriteRoutes: const ['route_t01'],
        createdAt: DateTime.now(),
      );

      await _usersRef.doc(user.uid).set(appUser.toFirestore());
      return appUser;
    } on FirebaseAuthException catch (e) {
      throw Exception(_mapAuthError(e));
    }
  }

  @override
  Future<void> signOut() async {
    await _auth.signOut();
  }

  @override
  Future<AppUser> updateUserName({
    required String userId,
    required String fullName,
  }) async {
    final trimmed = fullName.trim();
    await _usersRef.doc(userId).update({'fullName': trimmed});
    await _auth.currentUser?.updateDisplayName(trimmed);
    final doc = await _usersRef.doc(userId).get();
    return AppUser.fromFirestore(doc);
  }

  @override
  Future<AppUser> toggleFavoriteRoute({
    required String userId,
    required String routeId,
    required List<String> currentFavorites,
  }) async {
    final isAlreadyFavorite = currentFavorites.contains(routeId);
    await _usersRef.doc(userId).update({
      'favoriteRoutes': isAlreadyFavorite
          ? FieldValue.arrayRemove([routeId])
          : FieldValue.arrayUnion([routeId]),
    });
    final doc = await _usersRef.doc(userId).get();
    return AppUser.fromFirestore(doc);
  }

  @override
  Stream<List<BusRoute>> streamRoutes() {
    return _routesRef.snapshots().map((snapshot) {
      if (snapshot.docs.isEmpty) {
        return SeedData.routes;
      }
      final list = snapshot.docs.map(BusRoute.fromFirestore).toList()
        ..sort((a, b) => a.routeNumber.compareTo(b.routeNumber));
      return list;
    });
  }

  @override
  Future<void> seedInitialDataIfEmpty() async {
    try {
      final routesSnap = await _routesRef.limit(1).get();
      if (routesSnap.docs.isEmpty) {
        final batch = _firestore.batch();
        for (final route in SeedData.routes) {
          batch.set(_routesRef.doc(route.routeId), route.toFirestore());
        }
        await batch.commit();
      }

      final busesSnap = await _liveBusesRef.limit(1).get();
      if (busesSnap.docs.isEmpty) {
        final batch = _firestore.batch();
        for (final bus in SeedData.initialLiveBuses(DateTime.now())) {
          batch.set(_liveBusesRef.doc(bus.busId), bus.toFirestore());
        }
        await batch.commit();
      }
    } catch (_) {
      // Seed writes may be restricted by Firestore security rules for passenger
      // accounts; the app falls back to bundled UMT prototype routes cleanly.
    }
  }

  @override
  Stream<List<LiveBus>> streamLiveBuses() {
    return _liveBusesRef.snapshots().map((snapshot) {
      if (snapshot.docs.isEmpty) {
        return SeedData.initialLiveBuses(DateTime.now());
      }
      return snapshot.docs.map(LiveBus.fromFirestore).toList();
    });
  }

  @override
  Future<void> updateSimulatedBusPosition(LiveBus bus) async {
    await _liveBusesRef.doc(bus.busId).set(
          bus.toFirestore(),
          SetOptions(merge: true),
        );
  }

  @override
  Stream<List<IncidentReport>> streamIncidentReports() {
    // Sort client-side to avoid requiring a custom composite index during setup.
    return _reportsRef.snapshots().map((snapshot) {
      final list = snapshot.docs.map(IncidentReport.fromFirestore).toList()
        ..sort((a, b) => b.timestamp.compareTo(a.timestamp));
      return list;
    });
  }

  @override
  Future<void> createIncidentReport(IncidentReport report) async {
    final docRef = _reportsRef.doc();
    final withId = IncidentReport(
      reportId: docRef.id,
      userId: report.userId,
      reporterName: report.reporterName,
      busId: report.busId,
      routeId: report.routeId,
      issueType: report.issueType,
      occupancyLevel: report.occupancyLevel,
      description: report.description,
      timestamp: report.timestamp,
      expiresAt: report.expiresAt,
    );
    await docRef.set(withId.toFirestore());
  }

  @override
  Future<void> updateIncidentReport({
    required String reportId,
    required String issueType,
    required String occupancyLevel,
    required String description,
  }) async {
    await _reportsRef.doc(reportId).update({
      'issueType': issueType,
      'occupancyLevel': occupancyLevel,
      'description': description.trim(),
    });
  }

  @override
  Future<void> deleteIncidentReport(String reportId) async {
    await _reportsRef.doc(reportId).delete();
  }

  @override
  void dispose() {}

  Future<AppUser> _fetchOrCreateUserDoc(User user) async {
    final doc = await _usersRef.doc(user.uid).get();
    if (doc.exists) {
      return AppUser.fromFirestore(doc);
    }
    final fallback = AppUser(
      userId: user.uid,
      fullName: (user.displayName?.trim().isNotEmpty ?? false)
          ? user.displayName!.trim()
          : 'UMT Commuter',
      email: user.email ?? '',
      role: 'passenger',
      favoriteRoutes: const ['route_t01'],
      createdAt: DateTime.now(),
    );
    await _usersRef.doc(user.uid).set(fallback.toFirestore());
    return fallback;
  }

  String _mapAuthError(FirebaseAuthException e) {
    switch (e.code) {
      case 'user-not-found':
      case 'wrong-password':
      case 'invalid-credential':
        return 'Invalid email or password. Please check your credentials.';
      case 'email-already-in-use':
        return 'An account already exists for that email address.';
      case 'weak-password':
        return 'Password is too weak. Use at least 6 characters.';
      case 'invalid-email':
        return 'The email address format is invalid.';
      case 'network-request-failed':
        return 'Network error. Please check your internet connection.';
      default:
        return e.message ?? 'Authentication failed (${e.code}).';
    }
  }
}
