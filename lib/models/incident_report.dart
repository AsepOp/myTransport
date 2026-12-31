import 'package:cloud_firestore/cloud_firestore.dart';

/// Allowed passenger issue categories for crowdsourced reports.
class IssueTypes {
  IssueTypes._();
  static const String delay = 'Delay';
  static const String crowd = 'Crowd';
  static const String breakdown = 'Breakdown';

  static const List<String> all = [delay, crowd, breakdown];
}

/// Allowed CrowdSync occupancy levels.
class OccupancyLevels {
  OccupancyLevels._();
  static const String low = 'Low';
  static const String moderate = 'Moderate';
  static const String full = 'Full';
  static const String unknown = 'Unknown / Unverified';

  static const List<String> selectable = [low, moderate, full];
}

/// Represents a passenger report document in `incident_reports/{reportId}`.
class IncidentReport {
  final String reportId;
  final String userId;
  final String reporterName;
  final String busId;
  final String routeId;
  final String issueType;
  final String occupancyLevel;
  final String description;
  final DateTime timestamp;
  final DateTime expiresAt;

  const IncidentReport({
    required this.reportId,
    required this.userId,
    this.reporterName = 'Commuter',
    required this.busId,
    required this.routeId,
    required this.issueType,
    required this.occupancyLevel,
    required this.description,
    required this.timestamp,
    required this.expiresAt,
  });

  bool isExpiredAt(DateTime now) => now.isAfter(expiresAt);

  IncidentReport copyWith({
    String? issueType,
    String? occupancyLevel,
    String? description,
    DateTime? timestamp,
    DateTime? expiresAt,
  }) {
    return IncidentReport(
      reportId: reportId,
      userId: userId,
      reporterName: reporterName,
      busId: busId,
      routeId: routeId,
      issueType: issueType ?? this.issueType,
      occupancyLevel: occupancyLevel ?? this.occupancyLevel,
      description: description ?? this.description,
      timestamp: timestamp ?? this.timestamp,
      expiresAt: expiresAt ?? this.expiresAt,
    );
  }

  factory IncidentReport.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final data = doc.data() ?? <String, dynamic>{};
    return IncidentReport.fromMap(doc.id, data);
  }

  factory IncidentReport.fromMap(String id, Map<String, dynamic> data) {
    final rawTs = data['timestamp'];
    final ts = rawTs is Timestamp
        ? rawTs.toDate()
        : (rawTs is DateTime ? rawTs : DateTime.now());

    final rawExp = data['expiresAt'];
    final exp = rawExp is Timestamp
        ? rawExp.toDate()
        : (rawExp is DateTime
            ? rawExp
            : ts.add(const Duration(minutes: 30)));

    return IncidentReport(
      reportId: (data['reportId'] as String?) ?? id,
      userId: (data['userId'] as String?) ?? '',
      reporterName: (data['reporterName'] as String?) ?? 'Commuter',
      busId: (data['busId'] as String?) ?? '',
      routeId: (data['routeId'] as String?) ?? '',
      issueType: (data['issueType'] as String?) ?? IssueTypes.delay,
      occupancyLevel:
          (data['occupancyLevel'] as String?) ?? OccupancyLevels.moderate,
      description: (data['description'] as String?) ?? '',
      timestamp: ts,
      expiresAt: exp,
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'reportId': reportId,
      'userId': userId,
      'reporterName': reporterName,
      'busId': busId,
      'routeId': routeId,
      'issueType': issueType,
      'occupancyLevel': occupancyLevel,
      'description': description,
      'timestamp': Timestamp.fromDate(timestamp),
      'expiresAt': Timestamp.fromDate(expiresAt),
    };
  }
}
