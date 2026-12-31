import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../providers/transit_provider.dart';
import '../theme/app_theme.dart';
import '../utils/formatters.dart';
import '../widgets/delay_alert_banner.dart';
import '../widgets/route_badge.dart';
import 'report_form_screen.dart';

/// Screen 7: Vertical transit-line Schedule & Timetable with departure chips
/// and a pinned live ETA footer bar.
class ScheduleScreen extends StatefulWidget {
  final String routeId;

  const ScheduleScreen({super.key, required this.routeId});

  @override
  State<ScheduleScreen> createState() => _ScheduleScreenState();
}

class _ScheduleScreenState extends State<ScheduleScreen> {
  int _selectedDepartureIndex = 0;
  int _selectedStopIndex = 0;

  @override
  Widget build(BuildContext context) {
    final transit = context.watch<TransitProvider>();
    final route = transit.getRouteById(widget.routeId);
    final colorScheme = Theme.of(context).colorScheme;

    if (route == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Schedule')),
        body: const Center(child: Text('Route not found.')),
      );
    }

    final departures = route.scheduledDepartures;
    final stops = route.stopsList;
    if (_selectedDepartureIndex >= departures.length) {
      _selectedDepartureIndex = 0;
    }
    if (_selectedStopIndex >= stops.length) {
      _selectedStopIndex = 0;
    }

    final selectedDeparture =
        departures.isNotEmpty ? departures[_selectedDepartureIndex] : '08:00';
    final selectedStop = stops.isNotEmpty ? stops[_selectedStopIndex] : null;
    final summary = transit.getCrowdSyncForRoute(route.routeId);
    final eta = transit.getEstimatedEtaMinutes(
      route: route,
      targetStop: selectedStop,
    );
    final routeColor = AppTheme.colorForRoute(route.routeNumber);

    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            RouteBadge(routeNumber: route.routeNumber),
            const SizedBox(width: 10),
            const Expanded(
              child: Text(
                'Schedule',
                style: TextStyle(fontWeight: FontWeight.w800),
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Report delay or crowd',
            icon: const Icon(Icons.campaign_outlined),
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) =>
                      ReportFormScreen(initialRouteId: route.routeId),
                ),
              );
            },
          ),
        ],
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 8, 18, 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${route.originName} → ${route.destinationName}',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Choose a departure time and tap any stop:',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                      ),
                ),
                const SizedBox(height: 12),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      for (var idx = 0; idx < departures.length; idx++) ...[
                        ChoiceChip(
                          label: Text(departures[idx]),
                          selected: idx == _selectedDepartureIndex,
                          onSelected: (_) {
                            setState(() => _selectedDepartureIndex = idx);
                          },
                        ),
                        if (idx < departures.length - 1)
                          const SizedBox(width: 8),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),

          if (summary.hasDelayAlert)
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 0, 18, 12),
              child: DelayAlertBanner(route: route, summary: summary),
            ),

          // Vertical Transit Line Timeline
          Expanded(
            child: Container(
              margin: const EdgeInsets.symmetric(horizontal: 16),
              decoration: BoxDecoration(
                color: colorScheme.surfaceContainerLow,
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(20),
                ),
              ),
              child: ListView.builder(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 16,
                ),
                itemCount: stops.length,
                itemBuilder: (context, index) {
                  final stop = stops[index];
                  final isSelected = index == _selectedStopIndex;
                  final isLast = index == stops.length - 1;
                  final scheduledTime = Formatters.addMinutesToClock(
                    selectedDeparture,
                    stop.offsetMinutes,
                  );
                  final estimatedTime = summary.hasDelayAlert
                      ? Formatters.addMinutesToClock(
                          scheduledTime,
                          summary.estimatedDelayMinutes,
                        )
                      : scheduledTime;

                  return InkWell(
                    onTap: () => setState(() => _selectedStopIndex = index),
                    borderRadius: BorderRadius.circular(12),
                    child: IntrinsicHeight(
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          // Vertical route line + stop dot
                          SizedBox(
                            width: 28,
                            child: Column(
                              children: [
                                Container(
                                  width: 3,
                                  height: 16,
                                  color: index == 0
                                      ? Colors.transparent
                                      : routeColor.withValues(alpha: 0.7),
                                ),
                                Container(
                                  width: isSelected ? 16 : 12,
                                  height: isSelected ? 16 : 12,
                                  decoration: BoxDecoration(
                                    color: isSelected
                                        ? routeColor
                                        : colorScheme.surface,
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                      color: isSelected
                                          ? Colors.white
                                          : routeColor,
                                      width: 3,
                                    ),
                                  ),
                                ),
                                Expanded(
                                  child: Container(
                                    width: 3,
                                    color: isLast
                                        ? Colors.transparent
                                        : routeColor.withValues(alpha: 0.7),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Container(
                              margin: const EdgeInsets.only(bottom: 12),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 12,
                              ),
                              decoration: BoxDecoration(
                                color: isSelected
                                    ? colorScheme.surfaceContainerHigh
                                    : Colors.transparent,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Row(
                                children: [
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          stop.name,
                                          style: TextStyle(
                                            fontWeight: isSelected
                                                ? FontWeight.w800
                                                : FontWeight.w600,
                                            fontSize: 15,
                                          ),
                                        ),
                                        const SizedBox(height: 2),
                                        Text(
                                          summary.hasDelayAlert
                                              ? 'Est. $estimatedTime (+${summary.estimatedDelayMinutes}m delay)'
                                              : 'Stop ${index + 1} • +${stop.offsetMinutes} min from origin',
                                          style: Theme.of(context)
                                              .textTheme
                                              .bodySmall
                                              ?.copyWith(
                                                color: summary.hasDelayAlert
                                                    ? colorScheme.error
                                                    : colorScheme
                                                        .onSurfaceVariant,
                                              ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Text(
                                    scheduledTime,
                                    style: Theme.of(context)
                                        .textTheme
                                        .titleSmall
                                        ?.copyWith(
                                          fontWeight: FontWeight.w800,
                                          fontFeatures: const [
                                            FontFeature.tabularFigures(),
                                          ],
                                        ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
          ),

          // Pinned Selected Stop Live ETA Bar
          if (selectedStop != null)
            SafeArea(
              top: false,
              child: Container(
                padding: const EdgeInsets.fromLTRB(18, 14, 18, 14),
                decoration: BoxDecoration(
                  color: colorScheme.surfaceContainerHigh,
                  border: Border(
                    top: BorderSide(color: colorScheme.outlineVariant),
                  ),
                ),
                child: Row(
                  children: [
                    Icon(Icons.timer_outlined, color: routeColor),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            selectedStop.name,
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                          Text(
                            summary.hasDelayAlert
                                ? 'Estimated arrival: ~$eta min (adjusted for delay)'
                                : 'Estimated arrival: ~$eta min',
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
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}
