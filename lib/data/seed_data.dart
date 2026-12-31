import '../models/bus_route.dart';
import '../models/incident_report.dart';
import '../models/live_bus.dart';

/// UMT & Kuala Terengganu sample transit routes and prototype simulation data.
/// Clearly labelled as prototype/simulated data rather than live operator feeds.
class SeedData {
  SeedData._();

  static final List<BusRoute> routes = [
    const BusRoute(
      routeId: 'route_t01',
      routeNumber: 'T01',
      originName: 'Kampus (UMT)',
      destinationName: 'Bandar Kuala Terengganu',
      stopsList: [
        BusStop(
          name: 'Pintu Utama UMT',
          latitude: 5.4058,
          longitude: 103.0890,
          offsetMinutes: 0,
        ),
        BusStop(
          name: 'Komersial Gong Badak',
          latitude: 5.3767,
          longitude: 103.0839,
          offsetMinutes: 8,
        ),
        BusStop(
          name: 'Jambatan Sultan Mahmud',
          latitude: 5.3367,
          longitude: 103.1144,
          offsetMinutes: 16,
        ),
        BusStop(
          name: 'KTCC / Pusat Bandar',
          latitude: 5.3302,
          longitude: 103.1408,
          offsetMinutes: 24,
        ),
      ],
      scheduledDepartures: [
        '07:30',
        '08:00',
        '08:30',
        '09:30',
        '11:00',
        '13:00',
        '15:00',
        '17:00',
        '18:30',
      ],
    ),
    const BusRoute(
      routeId: 'route_t02',
      routeNumber: 'T02',
      originName: 'Bandar KT',
      destinationName: 'Terminal MBKT',
      stopsList: [
        BusStop(
          name: 'KTCC Mall',
          latitude: 5.3324,
          longitude: 103.1471,
          offsetMinutes: 0,
        ),
        BusStop(
          name: 'Pasar Payang',
          latitude: 5.3366,
          longitude: 103.1363,
          offsetMinutes: 6,
        ),
        BusStop(
          name: 'Jalan Sultan Ismail',
          latitude: 5.3251,
          longitude: 103.1366,
          offsetMinutes: 12,
        ),
        BusStop(
          name: 'Terminal Bas MBKT',
          latitude: 5.3280,
          longitude: 103.1431,
          offsetMinutes: 18,
        ),
      ],
      scheduledDepartures: [
        '07:45',
        '08:15',
        '09:00',
        '10:30',
        '12:30',
        '14:30',
        '16:30',
        '18:00',
      ],
    ),
    const BusRoute(
      routeId: 'route_t03',
      routeNumber: 'T03',
      originName: 'Pusat Bandar',
      destinationName: 'Universiti (UMT / UniSZA)',
      stopsList: [
        BusStop(
          name: 'Terminal Bas MBKT',
          latitude: 5.3280,
          longitude: 103.1431,
          offsetMinutes: 0,
        ),
        BusStop(
          name: 'Dataran Austin',
          latitude: 5.3640,
          longitude: 103.0905,
          offsetMinutes: 12,
        ),
        BusStop(
          name: 'Pintu Utama UniSZA',
          latitude: 5.3977,
          longitude: 103.0845,
          offsetMinutes: 20,
        ),
        BusStop(
          name: 'Hab Kampus UMT',
          latitude: 5.4058,
          longitude: 103.0890,
          offsetMinutes: 25,
        ),
      ],
      scheduledDepartures: [
        '07:00',
        '08:00',
        '09:00',
        '11:30',
        '13:30',
        '15:30',
        '17:30',
      ],
    ),
    const BusRoute(
      routeId: 'route_t04',
      routeNumber: 'T04',
      originName: 'Pantai Tok Jembal',
      destinationName: 'Terminal MBKT',
      stopsList: [
        BusStop(
          name: 'Pantai Tok Jembal',
          latitude: 5.3946,
          longitude: 103.1065,
          offsetMinutes: 0,
        ),
        BusStop(
          name: 'Teluk Ketapang',
          latitude: 5.3770,
          longitude: 103.1195,
          offsetMinutes: 8,
        ),
        BusStop(
          name: 'Jambatan Angkat KT',
          latitude: 5.3396,
          longitude: 103.1450,
          offsetMinutes: 18,
        ),
        BusStop(
          name: 'Terminal Bas MBKT',
          latitude: 5.3280,
          longitude: 103.1431,
          offsetMinutes: 24,
        ),
      ],
      scheduledDepartures: [
        '08:00',
        '10:00',
        '12:00',
        '14:00',
        '16:00',
        '18:00',
      ],
    ),
  ];

  static List<LiveBus> initialLiveBuses(DateTime now) {
    return [
      LiveBus(
        busId: 'bus_t01',
        routeId: 'route_t01',
        latitude: 5.3767,
        longitude: 103.0839,
        estimatedArrivalMins: 5,
        occupancyStatus: OccupancyLevels.moderate,
        updatedBy: 'authorized_simulator',
        simulationMode: true,
        lastUpdated: now,
      ),
      LiveBus(
        busId: 'bus_t02',
        routeId: 'route_t02',
        latitude: 5.3366,
        longitude: 103.1363,
        estimatedArrivalMins: 8,
        occupancyStatus: OccupancyLevels.low,
        updatedBy: 'authorized_simulator',
        simulationMode: true,
        lastUpdated: now,
      ),
      LiveBus(
        busId: 'bus_t03',
        routeId: 'route_t03',
        latitude: 5.3640,
        longitude: 103.0905,
        estimatedArrivalMins: 11,
        occupancyStatus: OccupancyLevels.full,
        updatedBy: 'authorized_simulator',
        simulationMode: true,
        lastUpdated: now,
      ),
      LiveBus(
        busId: 'bus_t04',
        routeId: 'route_t04',
        latitude: 5.3770,
        longitude: 103.1195,
        estimatedArrivalMins: 14,
        occupancyStatus: OccupancyLevels.unknown,
        updatedBy: 'authorized_simulator',
        simulationMode: true,
        lastUpdated: now,
      ),
    ];
  }

  static List<IncidentReport> initialReports(DateTime now) {
    return [
      IncidentReport(
        reportId: 'rep_demo_1',
        userId: 'commuter_a',
        reporterName: 'Aina (Student)',
        busId: 'bus_t01',
        routeId: 'route_t01',
        issueType: IssueTypes.delay,
        occupancyLevel: OccupancyLevels.moderate,
        description:
            'Heavy morning traffic approaching Gong Badak roundabout; bus moving slowly.',
        timestamp: now.subtract(const Duration(minutes: 6)),
        expiresAt: now.add(const Duration(minutes: 24)),
      ),
      IncidentReport(
        reportId: 'rep_demo_2',
        userId: 'commuter_b',
        reporterName: 'Danish',
        busId: 'bus_t01',
        routeId: 'route_t01',
        issueType: IssueTypes.delay,
        occupancyLevel: OccupancyLevels.moderate,
        description:
            'Still queued near Gong Badak traffic lights, around 4-5 minutes behind schedule.',
        timestamp: now.subtract(const Duration(minutes: 3)),
        expiresAt: now.add(const Duration(minutes: 27)),
      ),
      IncidentReport(
        reportId: 'rep_demo_3',
        userId: 'commuter_c',
        reporterName: 'Farah',
        busId: 'bus_t03',
        routeId: 'route_t03',
        issueType: IssueTypes.crowd,
        occupancyLevel: OccupancyLevels.full,
        description:
            'Standing room almost full heading toward UniSZA and UMT after peak departure.',
        timestamp: now.subtract(const Duration(minutes: 4)),
        expiresAt: now.add(const Duration(minutes: 26)),
      ),
      IncidentReport(
        reportId: 'rep_demo_4',
        userId: 'commuter_d',
        reporterName: 'Hafiz',
        busId: 'bus_t02',
        routeId: 'route_t02',
        issueType: IssueTypes.crowd,
        occupancyLevel: OccupancyLevels.low,
        description: 'Plenty of seats available near Pasar Payang stop.',
        timestamp: now.subtract(const Duration(minutes: 5)),
        expiresAt: now.add(const Duration(minutes: 25)),
      ),
    ];
  }
}
