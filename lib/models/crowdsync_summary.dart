import 'incident_report.dart';

/// Aggregated CrowdSync occupancy & rule-based delay decision for a route.
class CrowdSyncSummary {
  final String occupancyStatus;
  final int winningVotes;
  final int totalValidReports;
  final DateTime? latestReportTime;
  final int recentDelayReports;
  final bool hasDelayAlert;
  final int estimatedDelayMinutes;

  const CrowdSyncSummary({
    required this.occupancyStatus,
    required this.winningVotes,
    required this.totalValidReports,
    required this.latestReportTime,
    required this.recentDelayReports,
    required this.hasDelayAlert,
    required this.estimatedDelayMinutes,
  });

  bool get isVerified => occupancyStatus != OccupancyLevels.unknown;

  String get voteBadgeText {
    if (!isVerified || totalValidReports == 0) {
      return 'Unknown / Unverified';
    }
    return '$occupancyStatus ($winningVotes of $totalValidReports)';
  }
}
