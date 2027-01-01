// AI-assisted: Google Antigravity (Gemini), see AI Log #2
import 'dart:math' as math;

import '../config/app_config.dart';
import '../models/bus_route.dart';
import '../models/crowdsync_summary.dart';
import '../models/incident_report.dart';
import '../models/live_bus.dart';

/// Pure logic engine for CrowdSync occupancy consensus, rule-based delay alerts,
/// and route distance / ETA calculations.
class CrowdSyncEngine {
  CrowdSyncEngine._();

  /// Evaluates all valid (non-expired, within-window) reports for [routeId].
  ///
  /// - Uses strict majority vote among `Low`, `Moderate`, and `Full`.
  /// - Returns `Unknown / Unverified` when reports are missing, expired, or tied.
  /// - Triggers a rule-based delay alert when at least [delayThreshold] recent
  ///   reports on the route have `issueType == 'Delay'`.
  static CrowdSyncSummary evaluate({
    required String routeId,
    required List<IncidentReport> allReports,
    DateTime? now,
    int windowMinutes = AppConfig.crowdSyncWindowMinutes,
    int delayThreshold = AppConfig.delayAlertThreshold,
  }) {
    final referenceTime = now ?? DateTime.now();
    final cutoff = referenceTime.subtract(Duration(minutes: windowMinutes));

    final validReports = allReports.where((report) {
      if (report.routeId != routeId) return false;
      if (report.isExpiredAt(referenceTime)) return false;
      return !report.timestamp.isBefore(cutoff);
    }).toList()
      ..sort((a, b) => b.timestamp.compareTo(a.timestamp));

    // Anti-spoofing: keep only the latest active report per distinct userId so
    // a single user cannot spam votes or solo-trigger a delay alert.
    final seenUsers = <String>{};
    final uniqueUserReports = <IncidentReport>[];
    for (final report in validReports) {
      final key = report.userId.isEmpty ? report.reportId : report.userId;
      if (seenUsers.add(key)) {
        uniqueUserReports.add(report);
      }
    }

    if (uniqueUserReports.isEmpty) {
      return const CrowdSyncSummary(
        occupancyStatus: OccupancyLevels.unknown,
        winningVotes: 0,
        totalValidReports: 0,
        latestReportTime: null,
        recentDelayReports: 0,
        hasDelayAlert: false,
        estimatedDelayMinutes: 0,
      );
    }

    final counts = <String, int>{
      OccupancyLevels.low: 0,
      OccupancyLevels.moderate: 0,
      OccupancyLevels.full: 0,
    };

    var delayReports = 0;
    for (final report in uniqueUserReports) {
      if (counts.containsKey(report.occupancyLevel)) {
        counts[report.occupancyLevel] = counts[report.occupancyLevel]! + 1;
      }
      if (report.issueType == IssueTypes.delay) {
        delayReports++;
      }
    }

    final sortedVotes = counts.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    final top = sortedVotes[0];
    final runnerUp = sortedVotes[1];

    final bool hasClearWinner = top.value > 0 && top.value > runnerUp.value;
    final String status =
        hasClearWinner ? top.key : OccupancyLevels.unknown;
    final int winningVotes = hasClearWinner ? top.value : 0;

    final bool hasDelayAlert = delayReports >= delayThreshold;
    final int delayMins = hasDelayAlert
        ? AppConfig.estimatedDelayAdjustmentMins +
            math.max(0, delayReports - delayThreshold) * 2
        : 0;

    return CrowdSyncSummary(
      occupancyStatus: status,
      winningVotes: winningVotes,
      totalValidReports: uniqueUserReports.length,
      latestReportTime: uniqueUserReports.first.timestamp,
      recentDelayReports: delayReports,
      hasDelayAlert: hasDelayAlert,
      estimatedDelayMinutes: delayMins,
    );
  }

  /// Haversine distance in kilometers between two lat/lng coordinates.
  static double distanceKm(
    double lat1,
    double lng1,
    double lat2,
    double lng2,
  ) {
    const double earthRadiusKm = 6371.0;
    final dLat = _degToRad(lat2 - lat1);
    final dLng = _degToRad(lng2 - lng1);
    final a = math.sin(dLat / 2) * math.sin(dLat / 2) +
        math.cos(_degToRad(lat1)) *
            math.cos(_degToRad(lat2)) *
            math.sin(dLng / 2) *
            math.sin(dLng / 2);
    final c = 2 * math.atan2(math.sqrt(a), math.sqrt(1 - a));
    return earthRadiusKm * c;
  }

  /// Minimum distance (km) from ([lat], [lng]) to any stop on [route] or its [liveBus].
  static double distanceToRouteKm({
    required double lat,
    required double lng,
    required BusRoute route,
    LiveBus? liveBus,
  }) {
    var minDist = double.infinity;
    for (final stop in route.stopsList) {
      final d = distanceKm(lat, lng, stop.latitude, stop.longitude);
      if (d < minDist) minDist = d;
    }
    if (liveBus != null) {
      final busDist = distanceKm(lat, lng, liveBus.latitude, liveBus.longitude);
      if (busDist < minDist) minDist = busDist;
    }
    return minDist.isFinite ? minDist : 0.0;
  }

  /// Returns `true` when ([lat], [lng]) is within [maxRadiusKm] of [route] or [liveBus].
  static bool isWithinRouteProximity({
    required double lat,
    required double lng,
    required BusRoute route,
    LiveBus? liveBus,
    double maxRadiusKm = AppConfig.proximityRadiusKm,
  }) {
    return distanceToRouteKm(
          lat: lat,
          lng: lng,
          route: route,
          liveBus: liveBus,
        ) <=
        maxRadiusKm;
  }

  /// Approximates travel ETA (minutes) assuming average urban bus speed (~26 km/h).
  static int estimateArrivalMinutes({
    required double busLat,
    required double busLng,
    required BusStop targetStop,
    int delayAdjustmentMins = 0,
  }) {
    final km = distanceKm(busLat, busLng, targetStop.latitude, targetStop.longitude);
    const averageBusSpeedKmH = 26.0;
    final baseMins = math.max(1, ((km / averageBusSpeedKmH) * 60).round());
    return baseMins + delayAdjustmentMins;
  }

  /// Total road distance in kilometers along [path].
  static double pathLengthKm(List<(double lat, double lng)> path) {
    if (path.length < 2) return 0.0;
    var total = 0.0;
    for (var i = 0; i < path.length - 1; i++) {
      total += distanceKm(
        path[i].$1,
        path[i].$2,
        path[i + 1].$1,
        path[i + 1].$2,
      );
    }
    return total;
  }

  /// Projects ([lat], [lng]) onto [path] and returns normalized progress in `[0.0, 1.0]`.
  static double progressAlongPath(
    List<(double lat, double lng)> path,
    double lat,
    double lng,
  ) {
    if (path.length < 2) return 0.0;
    final cumulative = <double>[0.0];
    var total = 0.0;
    for (var i = 0; i < path.length - 1; i++) {
      total += distanceKm(
        path[i].$1,
        path[i].$2,
        path[i + 1].$1,
        path[i + 1].$2,
      );
      cumulative.add(total);
    }
    if (total <= 0) return 0.0;

    var bestIdx = 0;
    var bestDist = double.infinity;
    for (var i = 0; i < path.length; i++) {
      final d = distanceKm(lat, lng, path[i].$1, path[i].$2);
      if (d < bestDist) {
        bestDist = d;
        bestIdx = i;
      }
    }
    return (cumulative[bestIdx] / total).clamp(0.0, 1.0);
  }

  /// Direction-aware ETA along [roadPath].
  ///
  /// Returns `hasPassed: true` when the bus has already passed [targetStop]
  /// along the route's forward travel direction (origin -> destination).
  static ({bool hasPassed, int minutes}) estimateDirectionalArrival({
    required List<(double lat, double lng)> roadPath,
    required double busLat,
    required double busLng,
    required BusStop targetStop,
    int delayAdjustmentMins = 0,
  }) {
    if (roadPath.length < 2) {
      return (
        hasPassed: false,
        minutes: estimateArrivalMinutes(
          busLat: busLat,
          busLng: busLng,
          targetStop: targetStop,
          delayAdjustmentMins: delayAdjustmentMins,
        ),
      );
    }

    final busProgress = progressAlongPath(roadPath, busLat, busLng);
    final stopProgress = progressAlongPath(
      roadPath,
      targetStop.latitude,
      targetStop.longitude,
    );

    // Small 2% tolerance so a bus currently arriving at the stop isn't marked passed.
    if (stopProgress + 0.02 < busProgress) {
      return (hasPassed: true, minutes: 0);
    }

    final remainingFraction = (stopProgress - busProgress).clamp(0.0, 1.0);
    final remainingKm = remainingFraction * pathLengthKm(roadPath);
    const averageBusSpeedKmH = 26.0;
    final baseMins = math.max(1, ((remainingKm / averageBusSpeedKmH) * 60).round());
    return (hasPassed: false, minutes: baseMins + delayAdjustmentMins);
  }

  /// Interpolates a position along [stops] for progress `t` in `[0.0, 1.0]`.
  static ({double lat, double lng}) interpolateAlongStops(
    List<BusStop> stops,
    double t,
  ) {
    return interpolateAlongPath(
      [for (final s in stops) (s.latitude, s.longitude)],
      t,
    );
  }

  /// Distance-weighted interpolation along a detailed road polyline so the
  /// simulated bus moves smoothly along real streets and bridges.
  static ({double lat, double lng}) interpolateAlongPath(
    List<(double lat, double lng)> path,
    double t,
  ) {
    if (path.isEmpty) return (lat: 5.4058, lng: 103.0890);
    if (path.length == 1) return (lat: path.first.$1, lng: path.first.$2);

    final clamped = t.clamp(0.0, 1.0);
    final cumulative = <double>[0.0];
    var total = 0.0;
    for (var i = 0; i < path.length - 1; i++) {
      total += distanceKm(
        path[i].$1,
        path[i].$2,
        path[i + 1].$1,
        path[i + 1].$2,
      );
      cumulative.add(total);
    }

    if (total <= 0) return (lat: path.first.$1, lng: path.first.$2);

    final targetDist = clamped * total;
    for (var i = 0; i < cumulative.length - 1; i++) {
      if (targetDist <= cumulative[i + 1]) {
        final segLen = cumulative[i + 1] - cumulative[i];
        final localT =
            segLen > 0 ? (targetDist - cumulative[i]) / segLen : 0.0;
        final start = path[i];
        final end = path[i + 1];
        return (
          lat: start.$1 + (end.$1 - start.$1) * localT,
          lng: start.$2 + (end.$2 - start.$2) * localT,
        );
      }
    }

    return (lat: path.last.$1, lng: path.last.$2);
  }

  static double _degToRad(double deg) => deg * (math.pi / 180.0);
}
