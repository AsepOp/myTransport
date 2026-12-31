import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../models/bus_route.dart';
import '../providers/auth_provider.dart';
import '../providers/transit_provider.dart';
import '../utils/formatters.dart';
import '../widgets/delay_alert_banner.dart';
import '../widgets/occupancy_badge.dart';
import '../widgets/osm_route_map.dart';
import '../widgets/route_badge.dart';
import 'live_tracker_screen.dart';
import 'report_form_screen.dart';

/// Screen 4: Map-first OLED Dark Home Dashboard with floating search bar +
/// drawer trigger over live UMT/Kuala Terengganu routes and a fluid draggable
/// bottom sheet for live departures, nearby stops, and recent reports.
class HomeScreen extends StatefulWidget {
  final ValueChanged<int> onNavigateTab;
  final VoidCallback onOpenSearch;
  final VoidCallback onOpenDrawer;

  const HomeScreen({
    super.key,
    required this.onNavigateTab,
    required this.onOpenSearch,
    required this.onOpenDrawer,
  });

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final DraggableScrollableController _sheetController =
      DraggableScrollableController();
  bool _isRefreshingLocation = false;

  @override
  void dispose() {
    _sheetController.dispose();
    super.dispose();
  }

  void _openLiveTracker(BuildContext context, BusRoute route) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => LiveTrackerScreen(routeId: route.routeId),
      ),
    );
  }

  Future<void> _handleRefreshNearby() async {
    if (_isRefreshingLocation) return;
    setState(() => _isRefreshingLocation = true);
    final transit = context.read<TransitProvider>();
    await transit.refreshUserLocation();
    if (!mounted) return;
    setState(() => _isRefreshingLocation = false);

    if (_sheetController.isAttached) {
      await _sheetController.animateTo(
        0.78,
        duration: const Duration(milliseconds: 350),
        curve: Curves.easeOutCubic,
      );
    }

    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        duration: const Duration(seconds: 2),
        content: Text(
          transit.isLiveUserGps
              ? 'Updated stops closest to your GPS location.'
              : 'Showing stops near UMT Campus (enable GPS for live distance).',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final transit = context.watch<TransitProvider>();
    final colorScheme = Theme.of(context).colorScheme;
    final alerts = transit.activeDelayAlerts;
    final nearbyStops = transit.nearbyStops;
    final recentReports = transit.reports.take(3).toList();
    final screenH = MediaQuery.sizeOf(context).height;

    final overviewPaths = <String, List<(double lat, double lng)>>{
      for (final r in transit.routes) r.routeId: transit.getRoadPathForRoute(r),
    };

    return Stack(
      children: [
        // 1. Full-bleed live map showing all UMT / KT routes and moving buses
        Positioned.fill(
          child: OsmRouteMap(
            overviewRoutes: transit.routes,
            overviewPaths: overviewPaths,
            overviewBuses: transit.liveBuses,
            onBusRouteTapped: (route) => _openLiveTracker(context, route),
            userLocation: (transit.userLat, transit.userLng),
            isLiveUserGps: transit.isLiveUserGps,
            onLocateUser: transit.refreshUserLocation,
            fullBleed: true,
            showHud: false,
            controlsBottomPadding: (screenH * 0.48).clamp(240.0, 420.0),
          ),
        ),

        // 2. Floating top pill bar (Menu + Search + Quick Report)
        Positioned(
          top: 0,
          left: 0,
          right: 0,
          child: SafeArea(
            bottom: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(14, 10, 14, 0),
              child: Row(
                children: [
                  _FloatingIconPill(
                    icon: Icons.menu_rounded,
                    tooltip: 'Open menu',
                    onTap: widget.onOpenDrawer,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Material(
                      color: colorScheme.surfaceContainerLow.withValues(
                        alpha: 0.94,
                      ),
                      elevation: 4,
                      shadowColor: Colors.black.withValues(alpha: 0.45),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(26),
                        side: BorderSide(color: colorScheme.outlineVariant),
                      ),
                      child: InkWell(
                        onTap: widget.onOpenSearch,
                        borderRadius: BorderRadius.circular(26),
                        child: SizedBox(
                          height: 48,
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 16),
                            child: Row(
                              children: [
                                Icon(
                                  Icons.search_rounded,
                                  size: 20,
                                  color: colorScheme.onSurfaceVariant,
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Text(
                                    'Search route or stop...',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w500,
                                      color: colorScheme.onSurfaceVariant,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  _FloatingIconPill(
                    icon: Icons.campaign_outlined,
                    tooltip: 'Report crowd or delay',
                    onTap: () {
                      final defaultRouteId = transit.routes.isNotEmpty
                          ? transit.routes.first.routeId
                          : 'route_t01';
                      Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => ReportFormScreen(
                            initialRouteId: defaultRouteId,
                          ),
                        ),
                      );
                    },
                  ),
                ],
              ),
            ),
          ),
        ),

        // 3. Fluid Draggable Bottom Sheet (Uber / Apple Maps style)
        DraggableScrollableSheet(
          controller: _sheetController,
          initialChildSize: 0.48,
          minChildSize: 0.25,
          maxChildSize: 0.88,
          snap: true,
          snapSizes: const [0.25, 0.48, 0.88],
          builder: (context, scrollController) {
            return DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(24),
                ),
                border: Border(
                  top: BorderSide(color: colorScheme.outlineVariant),
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.45),
                    blurRadius: 20,
                    offset: const Offset(0, -4),
                  ),
                ],
              ),
              child: Material(
                color: colorScheme.surfaceContainerLow,
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(24),
                ),
                clipBehavior: Clip.antiAlias,
                child: ListView(
                controller: scrollController,
                padding: const EdgeInsets.fromLTRB(18, 10, 18, 28),
                children: [
                  // Drag handle
                  Center(
                    child: Container(
                      width: 38,
                      height: 4,
                      margin: const EdgeInsets.only(bottom: 14),
                      decoration: BoxDecoration(
                        color: colorScheme.outline,
                        borderRadius: BorderRadius.circular(99),
                      ),
                    ),
                  ),

                  // Compact header row
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Live Buses',
                              style: Theme.of(context)
                                  .textTheme
                                  .titleLarge
                                  ?.copyWith(fontWeight: FontWeight.w800),
                            ),
                            Text(
                              '${auth.currentUser?.fullName ?? 'Commuter'} • UMT & Kuala Terengganu',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: Theme.of(context)
                                  .textTheme
                                  .bodySmall
                                  ?.copyWith(
                                    color: colorScheme.onSurfaceVariant,
                                  ),
                            ),
                          ],
                        ),
                      ),
                      TextButton(
                        onPressed: () => widget.onNavigateTab(1),
                        child: Text('View all (${transit.routes.length})'),
                      ),
                    ],
                  ),

                  // Active CrowdSync Delay Alerts
                  if (alerts.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    for (final item in alerts) ...[
                      DelayAlertBanner(
                        route: item.route,
                        summary: item.summary,
                        onTap: () => _openLiveTracker(context, item.route),
                      ),
                      const SizedBox(height: 8),
                    ],
                  ],

                  const SizedBox(height: 8),

                  // Borderless hairline-divided live bus rows
                  for (var i = 0; i < transit.routes.length; i++) ...[
                    _LiveBusRow(
                      route: transit.routes[i],
                      etaMins: transit.getEstimatedEtaMinutes(
                        route: transit.routes[i],
                      ),
                      summary: transit.getCrowdSyncForRoute(
                        transit.routes[i].routeId,
                      ),
                      lastUpdated: transit
                          .getLiveBusForRoute(transit.routes[i].routeId)
                          ?.lastUpdated,
                      onTap: () => _openLiveTracker(context, transit.routes[i]),
                    ),
                    if (i < transit.routes.length - 1)
                      Divider(
                        height: 1,
                        color: colorScheme.outlineVariant,
                      ),
                  ],

                  // Nearby Stops strip (revealed cleanly on drag)
                  const SizedBox(height: 22),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Nearby Stops',
                        style: Theme.of(context)
                            .textTheme
                            .titleSmall
                            ?.copyWith(fontWeight: FontWeight.w800),
                      ),
                      TextButton.icon(
                        onPressed: _handleRefreshNearby,
                        icon: Icon(
                          Icons.near_me_rounded,
                          size: 16,
                          color: colorScheme.primary,
                        ),
                        label: Text(
                          _isRefreshingLocation ? 'Locating...' : 'Refresh GPS',
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        for (final item in nearbyStops) ...[
                          ActionChip(
                            avatar: Icon(
                              Icons.place_rounded,
                              size: 16,
                              color: colorScheme.primary,
                            ),
                            label: Text(
                              '${item.stop.name} • ${item.distanceKm.toStringAsFixed(1)} km',
                            ),
                            onPressed: () =>
                                _openLiveTracker(context, item.route),
                          ),
                          const SizedBox(width: 8),
                        ],
                      ],
                    ),
                  ),

                  // Recent passenger reports
                  const SizedBox(height: 22),
                  Text(
                    'Latest CrowdSync Reports',
                    style: Theme.of(context)
                        .textTheme
                        .titleSmall
                        ?.copyWith(fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 8),
                  if (recentReports.isEmpty)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      child: Text(
                        'No recent passenger reports yet.',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              color: colorScheme.onSurfaceVariant,
                            ),
                      ),
                    )
                  else
                    for (var i = 0; i < recentReports.length; i++) ...[
                      Builder(
                        builder: (context) {
                          final report = recentReports[i];
                          final route = transit.getRouteById(report.routeId);
                          return ListTile(
                            contentPadding: EdgeInsets.zero,
                            leading: Icon(
                              report.issueType == 'Delay'
                                  ? Icons.schedule_rounded
                                  : report.issueType == 'Breakdown'
                                      ? Icons.build_circle_outlined
                                      : Icons.groups_rounded,
                              color: colorScheme.primary,
                            ),
                            title: Text(
                              '${route?.routeNumber ?? report.routeId} • ${report.issueType} (${report.occupancyLevel})',
                              style: const TextStyle(
                                fontWeight: FontWeight.w600,
                                fontSize: 13.5,
                              ),
                            ),
                            subtitle: Text(
                              '${report.description} • ${Formatters.timeAgo(report.timestamp)}',
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                            onTap: route != null
                                ? () => _openLiveTracker(context, route)
                                : null,
                          );
                        },
                      ),
                      if (i < recentReports.length - 1)
                        Divider(height: 1, color: colorScheme.outlineVariant),
                    ],
                ],
              ),
              ),
            );
          },
        ),
      ],
    );
  }
}

class _FloatingIconPill extends StatelessWidget {
  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;

  const _FloatingIconPill({
    required this.icon,
    required this.tooltip,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Material(
      color: colorScheme.surfaceContainerLow.withValues(alpha: 0.94),
      elevation: 4,
      shadowColor: Colors.black.withValues(alpha: 0.45),
      shape: CircleBorder(
        side: BorderSide(color: colorScheme.outlineVariant),
      ),
      child: InkWell(
        onTap: onTap,
        customBorder: const CircleBorder(),
        child: Tooltip(
          message: tooltip,
          child: SizedBox(
            width: 48,
            height: 48,
            child: Icon(icon, size: 22, color: colorScheme.onSurface),
          ),
        ),
      ),
    );
  }
}

class _LiveBusRow extends StatelessWidget {
  final BusRoute route;
  final int etaMins;
  final dynamic summary;
  final DateTime? lastUpdated;
  final VoidCallback onTap;

  const _LiveBusRow({
    required this.route,
    required this.etaMins,
    required this.summary,
    required this.lastUpdated,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: Row(
          children: [
            RouteBadge(routeNumber: route.routeNumber),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${route.originName} → ${route.destinationName}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 14.5,
                    ),
                  ),
                  const SizedBox(height: 5),
                  Wrap(
                    spacing: 8,
                    runSpacing: 4,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      OccupancyBadge(
                        status: summary.occupancyStatus as String,
                        customLabel: summary.voteBadgeText as String,
                        compact: true,
                      ),
                      if (lastUpdated != null)
                        Text(
                          Formatters.timeAgo(lastUpdated!),
                          style: Theme.of(context)
                              .textTheme
                              .labelSmall
                              ?.copyWith(color: colorScheme.onSurfaceVariant),
                        ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(width: 10),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  '$etaMins min',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                ),
                Text(
                  (summary.hasDelayAlert as bool) ? 'delayed' : 'est.',
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        color: (summary.hasDelayAlert as bool)
                            ? colorScheme.error
                            : colorScheme.onSurfaceVariant,
                      ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
