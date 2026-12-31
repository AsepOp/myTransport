import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart' as osm;
import 'package:material_ui/material_ui.dart';

import '../models/bus_route.dart';
import '../models/live_bus.dart';
import '../theme/app_theme.dart';
import 'glass_card.dart';

/// Sleek dark/light OpenStreetMap view (free OSM tiles with OLED Dark color
/// filter in Dark Mode and native OSM tiles in Light Mode) supporting both
/// full-bleed multi-route overview on Home and single-route Live Tracking.
class OsmRouteMap extends StatefulWidget {
  /// Single-route focus mode (Live Tracker).
  final BusRoute? route;
  final List<(double lat, double lng)>? roadPath;
  final LiveBus? liveBus;
  final int selectedStopIndex;
  final ValueChanged<int>? onStopSelected;

  /// Multi-route overview mode (Home Dashboard).
  final List<BusRoute>? overviewRoutes;
  final Map<String, List<(double lat, double lng)>>? overviewPaths;
  final List<LiveBus>? overviewBuses;
  final ValueChanged<BusRoute>? onBusRouteTapped;

  /// Optional live user GPS location shown as a blue "You are here" dot.
  final (double lat, double lng)? userLocation;
  final bool isLiveUserGps;
  final Future<({double lat, double lng, bool isLiveGps})> Function()?
      onLocateUser;

  /// Removes outer border radius and chrome padding for edge-to-edge layouts.
  final bool fullBleed;
  final double controlsBottomPadding;
  final bool showHud;

  const OsmRouteMap({
    super.key,
    this.route,
    this.roadPath,
    this.liveBus,
    this.selectedStopIndex = 0,
    this.onStopSelected,
    this.overviewRoutes,
    this.overviewPaths,
    this.overviewBuses,
    this.onBusRouteTapped,
    this.userLocation,
    this.isLiveUserGps = false,
    this.onLocateUser,
    this.fullBleed = false,
    this.controlsBottomPadding = 28,
    this.showHud = true,
  });

  @override
  State<OsmRouteMap> createState() => _OsmRouteMapState();
}

class _OsmRouteMapState extends State<OsmRouteMap> {
  final MapController _mapController = MapController();

  bool get _isOverview =>
      widget.route == null && (widget.overviewRoutes?.isNotEmpty ?? false);

  osm.LatLng get _initialCenter {
    if (_isOverview) {
      return const osm.LatLng(5.3660, 103.1140);
    }
    final bus = widget.liveBus;
    if (bus != null) {
      return osm.LatLng(bus.latitude, bus.longitude);
    }
    final stops = widget.route?.stopsList ?? const [];
    if (stops.isNotEmpty) {
      return osm.LatLng(stops.first.latitude, stops.first.longitude);
    }
    return const osm.LatLng(5.3770, 103.1120);
  }

  Future<void> _centerMap() async {
    double? lat = widget.userLocation?.$1;
    double? lng = widget.userLocation?.$2;
    bool isLive = widget.isLiveUserGps;

    if (widget.onLocateUser != null) {
      final fresh = await widget.onLocateUser!();
      lat = fresh.lat;
      lng = fresh.lng;
      isLive = fresh.isLiveGps;
    }
    if (!mounted) return;

    if (lat != null && lng != null) {
      _mapController.move(
        osm.LatLng(lat, lng),
        isLive ? 14.8 : 13.8,
      );
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          duration: const Duration(seconds: 2),
          content: Text(
            isLive
                ? 'Centered on your live GPS (${lat.toStringAsFixed(4)}, ${lng.toStringAsFixed(4)}).'
                : 'GPS unavailable — centered on UMT Campus.',
          ),
        ),
      );
      return;
    }
    _mapController.move(_initialCenter, _isOverview ? 12.1 : 13.4);
  }

  void _zoomBy(double delta) {
    final camera = _mapController.camera;
    final nextZoom = (camera.zoom + delta).clamp(5.0, 18.0);
    _mapController.move(camera.center, nextZoom);
  }

  /// OLED Dark map tile filter (turns standard free OSM tiles into a sleek
  /// obsidian / slate dark basemap with zero API key required).
  static const ColorFilter _darkMapFilter = ColorFilter.matrix(<double>[
    -0.82, 0.00, 0.00, 0.0, 222.0,
     0.00, -0.80, 0.00, 0.0, 226.0,
     0.00, 0.00, -0.74, 0.0, 234.0,
     0.00, 0.00, 0.00, 1.0,   0.0,
  ]);

  Widget _darkTileBuilder(
    BuildContext context,
    Widget tileWidget,
    TileImage tile,
  ) {
    return ColorFiltered(
      colorFilter: _darkMapFilter,
      child: tileWidget,
    );
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    // Free OpenStreetMap tiles (no API key required)
    const tileUrl = 'https://tile.openstreetmap.org/{z}/{x}/{y}.png';

    final polylines = <Polyline>[];
    final markers = <Marker>[];

    if (_isOverview) {
      final routes = widget.overviewRoutes!;
      final paths = widget.overviewPaths ?? const {};
      final buses = widget.overviewBuses ?? const [];

      for (final r in routes) {
        final pts = paths[r.routeId] ?? r.roadPath;
        if (pts.length >= 2) {
          final routeColor = AppTheme.colorForRoute(r.routeNumber);
          polylines.add(
            Polyline(
              points: [for (final p in pts) osm.LatLng(p.$1, p.$2)],
              strokeWidth: 4.0,
              color: routeColor.withValues(alpha: 0.85),
            ),
          );
        }
      }

      for (final bus in buses) {
        BusRoute? parentRoute;
        for (final r in routes) {
          if (r.routeId == bus.routeId) {
            parentRoute = r;
            break;
          }
        }
        if (parentRoute == null) continue;
        final routeColor = AppTheme.colorForRoute(parentRoute.routeNumber);
        final capturedRoute = parentRoute;

        markers.add(
          Marker(
            point: osm.LatLng(bus.latitude, bus.longitude),
            width: 82,
            height: 44,
            child: GestureDetector(
              onTap: () => widget.onBusRouteTapped?.call(capturedRoute),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 7,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: routeColor,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: Colors.white, width: 2),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.35),
                          blurRadius: 8,
                          offset: const Offset(0, 3),
                        ),
                      ],
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.directions_bus_rounded,
                          size: 13,
                          color: routeColor.computeLuminance() > 0.45
                              ? const Color(0xFF090B0E)
                              : Colors.white,
                        ),
                        const SizedBox(width: 3),
                        Text(
                          capturedRoute.routeNumber,
                          style: TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w900,
                            color: routeColor.computeLuminance() > 0.45
                                ? const Color(0xFF090B0E)
                                : Colors.white,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      }
    } else if (widget.route != null) {
      final route = widget.route!;
      final stops = route.stopsList;
      final liveBus = widget.liveBus;
      final routeColor = AppTheme.colorForRoute(route.routeNumber);
      final activePath = widget.roadPath ?? route.roadPath;

      if (activePath.length >= 2) {
        polylines.add(
          Polyline(
            points: [for (final pt in activePath) osm.LatLng(pt.$1, pt.$2)],
            strokeWidth: 5.0,
            color: routeColor,
            borderStrokeWidth: 1.5,
            borderColor: isDark ? const Color(0xFF090B0E) : Colors.white,
          ),
        );
      }

      for (var i = 0; i < stops.length; i++) {
        final isSelected = i == widget.selectedStopIndex;
        markers.add(
          Marker(
            point: osm.LatLng(stops[i].latitude, stops[i].longitude),
            width: 152,
            height: 58,
            alignment: Alignment.topCenter,
            child: GestureDetector(
              onTap: () => widget.onStopSelected?.call(i),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: isSelected
                          ? Colors.white
                          : (isDark
                              ? const Color(0xE812161C)
                              : Colors.white.withValues(alpha: 0.96)),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: isSelected
                            ? routeColor
                            : colorScheme.outlineVariant,
                        width: isSelected ? 1.5 : 1,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.28),
                          blurRadius: 6,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: Text(
                      stops[i].name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                        color: isSelected
                            ? const Color(0xFF090B0E)
                            : colorScheme.onSurface,
                      ),
                    ),
                  ),
                  const SizedBox(height: 3),
                  Container(
                    width: isSelected ? 16 : 12,
                    height: isSelected ? 16 : 12,
                    decoration: BoxDecoration(
                      color: isSelected ? routeColor : colorScheme.surface,
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: isSelected ? Colors.white : routeColor,
                        width: 3,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      }

      if (liveBus != null) {
        markers.add(
          Marker(
            point: osm.LatLng(liveBus.latitude, liveBus.longitude),
            width: 48,
            height: 48,
            child: Tooltip(
              message:
                  'Bus ${route.routeNumber}\n(${liveBus.latitude.toStringAsFixed(4)}, ${liveBus.longitude.toStringAsFixed(4)})',
              child: Container(
                decoration: BoxDecoration(
                  color: routeColor,
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white, width: 3),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.35),
                      blurRadius: 10,
                      offset: const Offset(0, 3),
                    ),
                  ],
                ),
                child: Icon(
                  Icons.directions_bus_rounded,
                  color: routeColor.computeLuminance() > 0.45
                      ? const Color(0xFF090B0E)
                      : Colors.white,
                  size: 22,
                ),
              ),
            ),
          ),
        );
      }
    }

    // Dedicated top-layer blue "You are here" live GPS marker so stop labels
    // or bus pills can never cover the user's position.
    final userMarkers = <Marker>[];
    if (widget.userLocation != null) {
      final loc = widget.userLocation!;
      userMarkers.add(
        Marker(
          point: osm.LatLng(loc.$1, loc.$2),
          width: 44,
          height: 44,
          alignment: Alignment.center,
          child: Tooltip(
            message: widget.isLiveUserGps
                ? 'Your live GPS location'
                : 'UMT Campus (tap crosshair to enable live GPS)',
            child: Center(
              child: Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: const Color(0xFF3B82F6).withValues(alpha: 0.28),
                  shape: BoxShape.circle,
                ),
                alignment: Alignment.center,
                child: Container(
                  width: 17,
                  height: 17,
                  decoration: BoxDecoration(
                    color: const Color(0xFF2563EB),
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.white, width: 2.8),
                    boxShadow: [
                      BoxShadow(
                        color: const Color(0xFF2563EB).withValues(alpha: 0.65),
                        blurRadius: 10,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      );
    }

    final mapStack = Stack(
      children: [
        FlutterMap(
          mapController: _mapController,
          options: MapOptions(
            initialCenter: _initialCenter,
            initialZoom: _isOverview ? 12.1 : 12.8,
            minZoom: 5,
            maxZoom: 18,
          ),
          children: [
            TileLayer(
              urlTemplate: tileUrl,
              userAgentPackageName: 'com.umt.mytransport.my_transport',
              tileBuilder: isDark ? _darkTileBuilder : null,
            ),
            if (polylines.isNotEmpty) PolylineLayer(polylines: polylines),
            if (markers.isNotEmpty) MarkerLayer(markers: markers),
            if (userMarkers.isNotEmpty) MarkerLayer(markers: userMarkers),
          ],
        ),

        if (widget.showHud && !_isOverview)
          Positioned(
            top: 10,
            left: 10,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: colorScheme.surfaceContainerLow.withValues(alpha: 0.92),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: colorScheme.outlineVariant),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.gps_fixed_rounded,
                    size: 13,
                    color: colorScheme.primary,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    widget.liveBus != null
                        ? '${widget.liveBus!.latitude.toStringAsFixed(4)}, ${widget.liveBus!.longitude.toStringAsFixed(4)}'
                        : 'Kuala Terengganu • UMT',
                    style: Theme.of(context).textTheme.labelSmall?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                  ),
                ],
              ),
            ),
          ),

        // Right-side Apple Maps style frosted glass control capsule (1 GPU blur pass)
        Positioned(
          right: 12,
          bottom: widget.controlsBottomPadding,
          child: GlassCard(
            borderRadius: 24,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                _MapControlButton(
                  icon: Icons.my_location_rounded,
                  tooltip: 'Locate me',
                  onTap: _centerMap,
                ),
                Container(
                  width: 28,
                  height: 1,
                  color: colorScheme.outlineVariant.withValues(alpha: 0.7),
                ),
                _MapControlButton(
                  icon: Icons.add_rounded,
                  tooltip: 'Zoom in',
                  onTap: () => _zoomBy(1.0),
                ),
                Container(
                  width: 28,
                  height: 1,
                  color: colorScheme.outlineVariant.withValues(alpha: 0.7),
                ),
                _MapControlButton(
                  icon: Icons.remove_rounded,
                  tooltip: 'Zoom out',
                  onTap: () => _zoomBy(-1.0),
                ),
              ],
            ),
          ),
        ),
      ],
    );

    if (widget.fullBleed) {
      return mapStack;
    }

    return ClipRRect(
      borderRadius: BorderRadius.circular(16),
      child: mapStack,
    );
  }
}

class _MapControlButton extends StatelessWidget {
  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;

  const _MapControlButton({
    required this.icon,
    required this.tooltip,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return InkWell(
      onTap: onTap,
      splashColor: Colors.white.withValues(alpha: 0.16),
      highlightColor: Colors.white.withValues(alpha: 0.08),
      child: Tooltip(
        message: tooltip,
        child: SizedBox(
          width: 48,
          height: 48,
          child: Icon(icon, size: 22, color: colorScheme.onSurface),
        ),
      ),
    );
  }
}
