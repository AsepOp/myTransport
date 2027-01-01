import 'package:flutter/foundation.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../config/app_config.dart';
import '../models/bus_route.dart';
import '../models/live_bus.dart';
import '../providers/auth_provider.dart';
import '../providers/transit_provider.dart';
import '../theme/app_theme.dart';
import '../utils/formatters.dart';
import '../widgets/delay_alert_banner.dart';
import '../widgets/glass_card.dart';
import '../widgets/occupancy_badge.dart';
import '../widgets/osm_route_map.dart';
import '../widgets/route_badge.dart';
import 'report_form_screen.dart';
import 'schedule_screen.dart';

/// Screen 6: Full-bleed Live Bus Tracker (Uber / Apple Maps Dark style) with
/// floating top controls and a fluid DraggableScrollableSheet for ETA,
/// interactive stop selection, CrowdSync status, and Schedule/Report actions.
class LiveTrackerScreen extends StatefulWidget {
  final String routeId;

  const LiveTrackerScreen({super.key, required this.routeId});

  @override
  State<LiveTrackerScreen> createState() => _LiveTrackerScreenState();
}

class _LiveTrackerScreenState extends State<LiveTrackerScreen> {
  int _selectedStopIndex = 0;
  bool _didInitStop = false;

  @override
  Widget build(BuildContext context) {
    final transit = context.watch<TransitProvider>();
    final auth = context.watch<AuthProvider>();
    final route = transit.getRouteById(widget.routeId);
    final colorScheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final screenH = MediaQuery.sizeOf(context).height;

    if (route == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Live Bus Tracker')),
        body: const Center(child: Text('Route not found.')),
      );
    }

    final stops = route.stopsList;
    if (!_didInitStop && stops.isNotEmpty) {
      _didInitStop = true;
      _selectedStopIndex = transit.getNextUpcomingStopIndex(route);
    }
    if (_selectedStopIndex >= stops.length) {
      _selectedStopIndex = stops.isEmpty ? 0 : stops.length - 1;
    }
    final targetStop = stops.isNotEmpty ? stops[_selectedStopIndex] : null;
    final liveBus = transit.getLiveBusForRoute(route.routeId);
    final roadPath = transit.getRoadPathForRoute(route);
    final summary = transit.getCrowdSyncForRoute(route.routeId);
    final directionalEta = transit.getDirectionalEta(
      route: route,
      targetStop: targetStop,
    );
    final isFav = auth.isFavoriteRoute(route.routeId);
    final routeColor = AppTheme.colorForRoute(route.routeNumber);
    final useGoogle =
        transit.useGoogleMaps && AppConfig.hasGoogleMapsApiKey && !kIsWeb;

    return Scaffold(
      body: Stack(
        children: [
          // 1. Full-bleed Map (Google Maps SDK dark-styled OR CartoDB Dark OSM)
          Positioned.fill(
            child: useGoogle
                ? _buildGoogleMap(
                    route,
                    roadPath,
                    liveBus,
                    routeColor,
                    isDark,
                    transit.isLiveUserGps,
                  )
                : OsmRouteMap(
                    route: route,
                    roadPath: roadPath,
                    liveBus: liveBus,
                    selectedStopIndex: _selectedStopIndex,
                    onStopSelected: (idx) {
                      setState(() => _selectedStopIndex = idx);
                    },
                    userLocation: (transit.userLat, transit.userLng),
                    isLiveUserGps: transit.isLiveUserGps,
                    onLocateUser: transit.refreshUserLocation,
                    fullBleed: true,
                    showHud: false,
                    controlsBottomPadding: (screenH * 0.44).clamp(240.0, 400.0),
                  ),
          ),

          // 2. Floating Top Bar (Back + Route Pill + Favorite + Map Toggle)
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: SafeArea(
              bottom: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(12, 10, 12, 0),
                child: Row(
                  children: [
                    _MapPillButton(
                      icon: Icons.arrow_back_rounded,
                      tooltip: 'Back',
                      onTap: () => Navigator.of(context).pop(),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: GlassCard(
                        borderRadius: 24,
                        child: SizedBox(
                          height: 48,
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 10),
                            child: Row(
                              children: [
                                RouteBadge(routeNumber: route.routeNumber),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Text(
                                    '${route.originName} → ${route.destinationName}',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w700,
                                      fontSize: 13.5,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    _MapPillButton(
                      icon: isFav
                          ? Icons.star_rounded
                          : Icons.star_outline_rounded,
                      iconColor: isFav ? AppTheme.warnAmber : null,
                      tooltip: isFav ? 'Remove favorite' : 'Save favorite',
                      onTap: () => auth.toggleFavoriteRoute(route.routeId),
                    ),
                    const SizedBox(width: 8),
                    _MapPillButton(
                      icon: useGoogle ? Icons.layers_outlined : Icons.map_rounded,
                      tooltip: useGoogle
                          ? 'Switch to OpenStreetMap'
                          : 'Switch to Google Maps',
                      onTap: () {
                        final next = !transit.useGoogleMaps;
                        if (next && (!AppConfig.hasGoogleMapsApiKey || kIsWeb)) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text(
                                'Google Maps requires an Android API key. Staying on dark OpenStreetMap.',
                              ),
                            ),
                          );
                          return;
                        }
                        transit.toggleMapRenderer(next);
                      },
                    ),
                  ],
                ),
              ),
            ),
          ),

          // 3. Fluid Bottom Sheet
          DraggableScrollableSheet(
            initialChildSize: 0.42,
            minChildSize: 0.22,
            maxChildSize: 0.78,
            snap: true,
            snapSizes: const [0.22, 0.42, 0.78],
            builder: (context, scrollController) {
              return GlassCard(
                borderRadiusGeometry: const BorderRadius.vertical(
                  top: Radius.circular(26),
                ),
                baseTint: isDark
                    ? colorScheme.surfaceContainerLow.withValues(alpha: 0.78)
                    : Colors.white.withValues(alpha: 0.80),
                child: ListView(
                  controller: scrollController,
                  padding: const EdgeInsets.fromLTRB(18, 10, 18, 24),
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

                    // Hero ETA + Live Demo Toggle
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.baseline,
                                textBaseline: TextBaseline.alphabetic,
                                children: [
                                  Text(
                                    directionalEta.hasPassed
                                        ? 'Passed'
                                        : '${directionalEta.minutes} min',
                                    style: Theme.of(context)
                                        .textTheme
                                        .headlineMedium
                                        ?.copyWith(
                                          fontWeight: FontWeight.w900,
                                          color: directionalEta.hasPassed
                                              ? colorScheme.onSurfaceVariant
                                              : null,
                                          fontFeatures: const [
                                            FontFeature.tabularFigures(),
                                          ],
                                        ),
                                  ),
                                  const SizedBox(width: 8),
                                  Flexible(
                                    child: Text(
                                      directionalEta.hasPassed
                                          ? 'heading to ${route.destinationName}'
                                          : (summary.hasDelayAlert
                                              ? 'est. delayed'
                                              : 'estimated'),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: Theme.of(context)
                                          .textTheme
                                          .bodySmall
                                          ?.copyWith(
                                            color: directionalEta.hasPassed
                                                ? colorScheme.onSurfaceVariant
                                                : (summary.hasDelayAlert
                                                    ? colorScheme.error
                                                    : colorScheme
                                                        .onSurfaceVariant),
                                            fontWeight: FontWeight.w600,
                                          ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 2),
                              Text(
                                directionalEta.hasPassed
                                    ? 'Bus already passed ${targetStop?.name ?? 'this stop'}'
                                    : 'To ${targetStop?.name ?? route.destinationName}',
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: Theme.of(context)
                                    .textTheme
                                    .bodyMedium
                                    ?.copyWith(
                                      color: colorScheme.onSurfaceVariant,
                                    ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 10),
                        FilledButton.tonal(
                          style: FilledButton.styleFrom(
                            minimumSize: const Size(0, 44),
                            padding: const EdgeInsets.symmetric(horizontal: 14),
                          ),
                          onPressed: () {
                            if (transit.isSimulatorRunning) {
                              transit.stopSimulator();
                            } else {
                              transit.startSimulator();
                            }
                          },
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              AnimatedSwitcher(
                                duration: const Duration(milliseconds: 240),
                                switchInCurve: Curves.easeOutBack,
                                switchOutCurve: Curves.easeIn,
                                transitionBuilder: (child, animation) {
                                  return FadeTransition(
                                    opacity: animation,
                                    child: ScaleTransition(
                                      scale: Tween<double>(
                                        begin: 0.65,
                                        end: 1.0,
                                      ).animate(animation),
                                      child: RotationTransition(
                                        turns: Tween<double>(
                                          begin: -0.15,
                                          end: 0.0,
                                        ).animate(animation),
                                        child: child,
                                      ),
                                    ),
                                  );
                                },
                                child: Icon(
                                  transit.isSimulatorRunning
                                      ? Icons.pause_rounded
                                      : Icons.play_arrow_rounded,
                                  key: ValueKey(transit.isSimulatorRunning),
                                  size: 19,
                                ),
                              ),
                              const SizedBox(width: 6),
                              AnimatedSwitcher(
                                duration: const Duration(milliseconds: 200),
                                child: Text(
                                  transit.isSimulatorRunning ? 'Live' : 'Demo',
                                  key: ValueKey(
                                    transit.isSimulatorRunning
                                        ? 'live_lbl'
                                        : 'demo_lbl',
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 12),

                    // CrowdSync Capacity + freshness
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        OccupancyBadge(
                          status: summary.occupancyStatus,
                          customLabel: 'Capacity: ${summary.voteBadgeText}',
                        ),
                        Text(
                          liveBus != null
                              ? 'GPS ${Formatters.timeAgo(liveBus.lastUpdated)}'
                              : 'Awaiting GPS',
                          style: Theme.of(context)
                              .textTheme
                              .labelSmall
                              ?.copyWith(color: colorScheme.onSurfaceVariant),
                        ),
                      ],
                    ),

                    if (transit.simulatorNotice != null) ...[
                      const SizedBox(height: 12),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: colorScheme.surfaceContainerHigh,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: colorScheme.outlineVariant),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              Icons.info_outline_rounded,
                              size: 18,
                              color: colorScheme.onSurfaceVariant,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                transit.simulatorNotice!,
                                style: Theme.of(context)
                                    .textTheme
                                    .bodySmall
                                    ?.copyWith(
                                      color: colorScheme.onSurfaceVariant,
                                    ),
                              ),
                            ),
                            IconButton(
                              tooltip: 'Dismiss notice',
                              visualDensity: VisualDensity.compact,
                              icon: Icon(
                                Icons.close_rounded,
                                size: 18,
                                color: colorScheme.onSurfaceVariant,
                              ),
                              onPressed: transit.dismissSimulatorNotice,
                            ),
                          ],
                        ),
                      ),
                    ],

                    if (summary.hasDelayAlert) ...[
                      const SizedBox(height: 12),
                      DelayAlertBanner(route: route, summary: summary),
                    ],

                    // Interactive Target Stop Selector Chips
                    const SizedBox(height: 16),
                    Text(
                      'Target Stop',
                      style: Theme.of(context).textTheme.labelMedium?.copyWith(
                            color: colorScheme.onSurfaceVariant,
                            fontWeight: FontWeight.w700,
                          ),
                    ),
                    const SizedBox(height: 8),
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: [
                          for (var i = 0; i < stops.length; i++) ...[
                            Builder(
                              builder: (context) {
                                final stopPassed = transit
                                    .getDirectionalEta(
                                      route: route,
                                      targetStop: stops[i],
                                    )
                                    .hasPassed;
                                return ChoiceChip(
                                  label: Text(
                                    stopPassed
                                        ? '${i + 1}. ${stops[i].name} (Passed)'
                                        : '${i + 1}. ${stops[i].name}',
                                    style: stopPassed
                                        ? TextStyle(
                                            color: colorScheme.onSurfaceVariant,
                                          )
                                        : null,
                                  ),
                                  selected: i == _selectedStopIndex,
                                  onSelected: (_) {
                                    setState(() => _selectedStopIndex = i);
                                  },
                                );
                              },
                            ),
                            if (i < stops.length - 1) const SizedBox(width: 8),
                          ],
                        ],
                      ),
                    ),

                    const SizedBox(height: 18),

                    // Primary Actions
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            style: OutlinedButton.styleFrom(
                              backgroundColor: isDark
                                  ? const Color(0xFF141921)
                                  : const Color(0xFFE9EEF5),
                              foregroundColor: colorScheme.onSurface,
                              side: BorderSide(
                                color: isDark
                                    ? Colors.white.withValues(alpha: 0.28)
                                    : Colors.black.withValues(alpha: 0.16),
                                width: 1.4,
                              ),
                            ),
                            onPressed: () {
                              Navigator.of(context).push(
                                MaterialPageRoute<void>(
                                  builder: (_) =>
                                      ScheduleScreen(routeId: route.routeId),
                                ),
                              );
                            },
                            icon: const Icon(Icons.schedule_rounded, size: 19),
                            label: const Text('Schedule'),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: FilledButton.icon(
                            onPressed: () {
                              Navigator.of(context).push(
                                MaterialPageRoute<void>(
                                  builder: (_) => ReportFormScreen(
                                    initialRouteId: route.routeId,
                                  ),
                                ),
                              );
                            },
                            icon: const Icon(
                              Icons.campaign_rounded,
                              size: 19,
                            ),
                            label: const Text('Report'),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildGoogleMap(
    BusRoute route,
    List<(double lat, double lng)> roadPath,
    LiveBus? liveBus,
    Color routeColor,
    bool isDark,
    bool showMyLocation,
  ) {
    final stops = route.stopsList;
    final initialTarget = liveBus != null
        ? LatLng(liveBus.latitude, liveBus.longitude)
        : (stops.isNotEmpty
            ? LatLng(stops.first.latitude, stops.first.longitude)
            : const LatLng(5.4058, 103.0890));

    final markers = <Marker>{
      for (var i = 0; i < stops.length; i++)
        Marker(
          markerId: MarkerId('stop_${route.routeId}_$i'),
          position: LatLng(stops[i].latitude, stops[i].longitude),
          infoWindow: InfoWindow(
            title: stops[i].name,
            snippet: 'Stop ${i + 1} • +${stops[i].offsetMinutes} min',
          ),
          icon: BitmapDescriptor.defaultMarkerWithHue(
            i == _selectedStopIndex
                ? BitmapDescriptor.hueOrange
                : BitmapDescriptor.hueGreen,
          ),
          onTap: () => setState(() => _selectedStopIndex = i),
        ),
      if (liveBus != null)
        Marker(
          markerId: MarkerId(liveBus.busId),
          position: LatLng(liveBus.latitude, liveBus.longitude),
          infoWindow: InfoWindow(
            title: 'Bus ${route.routeNumber}',
            snippet: 'Occupancy: ${liveBus.occupancyStatus}',
          ),
          icon: BitmapDescriptor.defaultMarkerWithHue(
            BitmapDescriptor.hueAzure,
          ),
        ),
    };

    final polylines = <Polyline>{
      Polyline(
        polylineId: PolylineId('poly_${route.routeId}'),
        color: routeColor,
        width: 5,
        points: [
          for (final pt in roadPath) LatLng(pt.$1, pt.$2),
        ],
      ),
    };

    return GoogleMap(
      style: isDark ? AppTheme.darkMapStyleJson : null,
      initialCameraPosition: CameraPosition(
        target: initialTarget,
        zoom: 12.8,
      ),
      markers: markers,
      polylines: polylines,
      myLocationEnabled: showMyLocation,
      myLocationButtonEnabled: false,
      zoomControlsEnabled: false,
    );
  }
}

class _MapPillButton extends StatelessWidget {
  final IconData icon;
  final Color? iconColor;
  final String tooltip;
  final VoidCallback onTap;

  const _MapPillButton({
    required this.icon,
    this.iconColor,
    required this.tooltip,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Tooltip(
      message: tooltip,
      child: GlassCard(
        borderRadius: 24,
        onTap: onTap,
        child: SizedBox(
          width: 48,
          height: 48,
          child: Icon(
            icon,
            size: 21,
            color: iconColor ?? colorScheme.onSurface,
          ),
        ),
      ),
    );
  }
}
