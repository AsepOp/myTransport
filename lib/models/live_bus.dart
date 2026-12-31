import 'package:cloud_firestore/cloud_firestore.dart';

/// Represents a simulated live bus document in `live_buses/{busId}`.
class LiveBus {
  final String busId;
  final String routeId;
  final double latitude;
  final double longitude;
  final int estimatedArrivalMins;
  final String occupancyStatus;
  final String updatedBy;
  final bool simulationMode;
  final DateTime lastUpdated;

  const LiveBus({
    required this.busId,
    required this.routeId,
    required this.latitude,
    required this.longitude,
    required this.estimatedArrivalMins,
    required this.occupancyStatus,
    required this.updatedBy,
    this.simulationMode = true,
    required this.lastUpdated,
  });

  LiveBus copyWith({
    double? latitude,
    double? longitude,
    int? estimatedArrivalMins,
    String? occupancyStatus,
    String? updatedBy,
    bool? simulationMode,
    DateTime? lastUpdated,
  }) {
    return LiveBus(
      busId: busId,
      routeId: routeId,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      estimatedArrivalMins: estimatedArrivalMins ?? this.estimatedArrivalMins,
      occupancyStatus: occupancyStatus ?? this.occupancyStatus,
      updatedBy: updatedBy ?? this.updatedBy,
      simulationMode: simulationMode ?? this.simulationMode,
      lastUpdated: lastUpdated ?? this.lastUpdated,
    );
  }

  factory LiveBus.fromFirestore(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data() ?? <String, dynamic>{};
    return LiveBus.fromMap(doc.id, data);
  }

  factory LiveBus.fromMap(String id, Map<String, dynamic> data) {
    final rawUpdated = data['lastUpdated'];
    final updated = rawUpdated is Timestamp
        ? rawUpdated.toDate()
        : (rawUpdated is DateTime ? rawUpdated : DateTime.now());

    return LiveBus(
      busId: (data['busId'] as String?) ?? id,
      routeId: (data['routeId'] as String?) ?? '',
      latitude: (data['latitude'] as num?)?.toDouble() ?? 0.0,
      longitude: (data['longitude'] as num?)?.toDouble() ?? 0.0,
      estimatedArrivalMins: (data['estimatedArrivalMins'] as num?)?.toInt() ?? 5,
      occupancyStatus:
          (data['occupancyStatus'] as String?) ?? 'Unknown / Unverified',
      updatedBy: (data['updatedBy'] as String?) ?? 'authorized_simulator',
      simulationMode: (data['simulationMode'] as bool?) ?? true,
      lastUpdated: updated,
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'busId': busId,
      'routeId': routeId,
      'latitude': latitude,
      'longitude': longitude,
      'estimatedArrivalMins': estimatedArrivalMins,
      'occupancyStatus': occupancyStatus,
      'updatedBy': updatedBy,
      'simulationMode': simulationMode,
      'lastUpdated': Timestamp.fromDate(lastUpdated),
    };
  }
}
