import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../models/bus_route.dart';
import '../models/live_bus.dart';

/// Built-in interactive route map canvas used when no Google Maps API key is
/// configured yet. Plots real UMT / Kuala Terengganu lat/lng coordinates to a
/// responsive viewport with route polyline, stop pins, and a live moving bus.
class SimulatedRouteMap extends StatelessWidget {
  final BusRoute route;
  final LiveBus? liveBus;
  final int selectedStopIndex;
  final ValueChanged<int>? onStopSelected;

  const SimulatedRouteMap({
    super.key,
    required this.route,
    required this.liveBus,
    required this.selectedStopIndex,
    this.onStopSelected,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF10211B) : const Color(0xFFE8F3EE),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: colorScheme.outlineVariant),
      ),
      clipBehavior: Clip.antiAlias,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final size = Size(constraints.maxWidth, constraints.maxHeight);
          final projection = _MapProjection(
            stops: route.stopsList,
            liveBus: liveBus,
            size: size,
          );

          return Stack(
            children: [
              // Grid + Route Polyline
              CustomPaint(
                size: size,
                painter: _RouteCanvasPainter(
                  stops: route.stopsList,
                  projection: projection,
                  lineColor: colorScheme.primary,
                  gridColor: colorScheme.onSurface.withValues(alpha: 0.06),
                ),
              ),

              // Tappable Stop Markers
              for (var i = 0; i < route.stopsList.length; i++)
                _buildStopMarker(
                  context,
                  index: i,
                  stop: route.stopsList[i],
                  offset: projection.project(
                    route.stopsList[i].latitude,
                    route.stopsList[i].longitude,
                  ),
                ),

              // Animated Simulated Live Bus Marker
              if (liveBus != null)
                AnimatedPositioned(
                  duration: const Duration(milliseconds: 650),
                  curve: Curves.easeInOut,
                  left: projection
                          .project(liveBus!.latitude, liveBus!.longitude)
                          .dx -
                      20,
                  top: projection
                          .project(liveBus!.latitude, liveBus!.longitude)
                          .dy -
                      20,
                  child: Tooltip(
                    message:
                        'Simulated Bus ${route.routeNumber}\n(${liveBus!.latitude.toStringAsFixed(4)}, ${liveBus!.longitude.toStringAsFixed(4)})',
                    child: Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: colorScheme.primary,
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.white, width: 3),
                        boxShadow: [
                          BoxShadow(
                            color: colorScheme.primary.withValues(alpha: 0.45),
                            blurRadius: 12,
                            spreadRadius: 2,
                          ),
                        ],
                      ),
                      child: const Icon(
                        Icons.directions_bus_rounded,
                        color: Colors.white,
                        size: 20,
                      ),
                    ),
                  ),
                ),

              // Top-left coordinate & prototype badge
              Positioned(
                top: 10,
                left: 10,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: colorScheme.surface.withValues(alpha: 0.92),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: colorScheme.outlineVariant),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.gps_fixed_rounded,
                        size: 14,
                        color: colorScheme.primary,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        liveBus != null
                            ? 'Simulated GPS: ${liveBus!.latitude.toStringAsFixed(4)}, ${liveBus!.longitude.toStringAsFixed(4)}'
                            : 'Kuala Terengganu • UMT',
                        style: Theme.of(context).textTheme.labelSmall?.copyWith(
                              fontWeight: FontWeight.w600,
                            ),
                      ),
                    ],
                  ),
                ),
              ),

              // Bottom-right legend
              Positioned(
                bottom: 8,
                right: 10,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: colorScheme.surface.withValues(alpha: 0.88),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    'Interactive Preview (tap a stop)',
                    style: Theme.of(context).textTheme.labelSmall,
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildStopMarker(
    BuildContext context, {
    required int index,
    required BusStop stop,
    required Offset offset,
  }) {
    final isSelected = index == selectedStopIndex;
    final colorScheme = Theme.of(context).colorScheme;

    return Positioned(
      left: (offset.dx - 55).clamp(4.0, double.infinity),
      top: (offset.dy - 14).clamp(36.0, double.infinity),
      child: GestureDetector(
        onTap: () => onStopSelected?.call(index),
        child: SizedBox(
          width: 110,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: isSelected ? 18 : 14,
                height: isSelected ? 18 : 14,
                decoration: BoxDecoration(
                  color: isSelected
                      ? colorScheme.secondary
                      : colorScheme.surface,
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: isSelected
                        ? Colors.white
                        : colorScheme.primary,
                    width: 2.5,
                  ),
                ),
              ),
              const SizedBox(height: 2),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
                decoration: BoxDecoration(
                  color: isSelected
                      ? colorScheme.secondaryContainer
                      : colorScheme.surface.withValues(alpha: 0.9),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  stop.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                    color: isSelected
                        ? colorScheme.onSecondaryContainer
                        : colorScheme.onSurface,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MapProjection {
  late final double minLat;
  late final double maxLat;
  late final double minLng;
  late final double maxLng;
  final Size size;

  _MapProjection({
    required List<BusStop> stops,
    required LiveBus? liveBus,
    required this.size,
  }) {
    final lats = <double>[
      for (final s in stops) s.latitude,
      if (liveBus != null) liveBus.latitude,
    ];
    final lngs = <double>[
      for (final s in stops) s.longitude,
      if (liveBus != null) liveBus.longitude,
    ];

    if (lats.isEmpty) {
      minLat = 5.32;
      maxLat = 5.41;
      minLng = 103.08;
      maxLng = 103.15;
    } else {
      minLat = lats.reduce(math.min);
      maxLat = lats.reduce(math.max);
      minLng = lngs.reduce(math.min);
      maxLng = lngs.reduce(math.max);
    }
  }

  Offset project(double lat, double lng) {
    const padX = 56.0;
    const padTop = 58.0;
    const padBottom = 46.0;
    final usableW = math.max(1.0, size.width - padX * 2);
    final usableH = math.max(1.0, size.height - padTop - padBottom);

    final latSpan = math.max(0.005, maxLat - minLat);
    final lngSpan = math.max(0.005, maxLng - minLng);

    final nx = (lng - minLng) / lngSpan;
    final ny = 1.0 - ((lat - minLat) / latSpan);

    return Offset(
      padX + nx * usableW,
      padTop + ny * usableH,
    );
  }
}

class _RouteCanvasPainter extends CustomPainter {
  final List<BusStop> stops;
  final _MapProjection projection;
  final Color lineColor;
  final Color gridColor;

  _RouteCanvasPainter({
    required this.stops,
    required this.projection,
    required this.lineColor,
    required this.gridColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final gridPaint = Paint()
      ..color = gridColor
      ..strokeWidth = 1;

    const step = 32.0;
    for (double x = 0; x < size.width; x += step) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), gridPaint);
    }
    for (double y = 0; y < size.height; y += step) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
    }

    if (stops.length < 2) return;

    final routePath = Path();
    for (var i = 0; i < stops.length; i++) {
      final p = projection.project(stops[i].latitude, stops[i].longitude);
      if (i == 0) {
        routePath.moveTo(p.dx, p.dy);
      } else {
        routePath.lineTo(p.dx, p.dy);
      }
    }

    final shadowPaint = Paint()
      ..color = lineColor.withValues(alpha: 0.2)
      ..strokeWidth = 9
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final linePaint = Paint()
      ..color = lineColor
      ..strokeWidth = 4
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    canvas.drawPath(routePath, shadowPaint);
    canvas.drawPath(routePath, linePaint);
  }

  @override
  bool shouldRepaint(covariant _RouteCanvasPainter oldDelegate) => true;
}
