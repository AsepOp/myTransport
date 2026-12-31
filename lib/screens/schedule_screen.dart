import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../providers/transit_provider.dart';
import '../theme/app_theme.dart';
import '../utils/formatters.dart';
import '../widgets/delay_alert_banner.dart';
import '../widgets/route_badge.dart';
import 'report_form_screen.dart';

/// Screen 7: Clock-aware & live-GPS vertical transit-line Schedule & Timetable.
/// Defaults to the active "Live Bus" trip computed from the phone clock + live
/// directional ETA, followed only by upcoming scheduled departures.
class ScheduleScreen extends StatefulWidget {
  final String routeId;

  const ScheduleScreen({super.key, required this.routeId});

  @override
  State<ScheduleScreen> createState() => _ScheduleScreenState();
}

class _ScheduleScreenState extends State<ScheduleScreen> {
  /// `-1` means the active Live Bus trip; `>= 0` selects an upcoming departure.
  int _selectedChipIndex = -1;
  int _selectedStopIndex = 0;
  bool _didInitStop = false;

  int _parseClockMinutes(String hhmm) {
    final parts = hhmm.split(':');
    if (parts.length != 2) return 0;
    final h = int.tryParse(parts[0]) ?? 0;
    final m = int.tryParse(parts[1]) ?? 0;
    return h * 60 + m;
  }

  String _formatClock(DateTime dt) {
    final hh = dt.hour.toString().padLeft(2, '0');
    final mm = dt.minute.toString().padLeft(2, '0');
    return '$hh:$mm';
  }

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

    final now = DateTime.now();
    final nowMinutes = now.hour * 60 + now.minute;

    // Filter out past departures so e.g. 11:00 isn't shown as active at 15:00.
    final todayUpcoming = route.scheduledDepartures
        .where((t) => _parseClockMinutes(t) >= nowMinutes)
        .toList();
    final showingTomorrow = todayUpcoming.isEmpty;
    final visibleDepartures =
        showingTomorrow ? route.scheduledDepartures : todayUpcoming;

    final stops = route.stopsList;
    if (!_didInitStop && stops.isNotEmpty) {
      _didInitStop = true;
      _selectedStopIndex = transit.getNextUpcomingStopIndex(route);
    }
    if (_selectedChipIndex >= visibleDepartures.length) {
      _selectedChipIndex = -1;
    }
    if (_selectedStopIndex >= stops.length) {
      _selectedStopIndex = stops.isEmpty ? 0 : stops.length - 1;
    }

    final isLiveTrip = _selectedChipIndex < 0;
    final selectedDeparture = !isLiveTrip && visibleDepartures.isNotEmpty
        ? visibleDepartures[_selectedChipIndex]
        : null;
    final selectedStop = stops.isNotEmpty ? stops[_selectedStopIndex] : null;
    final summary = transit.getCrowdSyncForRoute(route.routeId);
    final selectedDirectionalEta = transit.getDirectionalEta(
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
                  isLiveTrip
                      ? 'Showing live ETA from current bus position (${_formatClock(now)})'
                      : showingTomorrow
                          ? 'Today\'s trips ended • showing tomorrow\'s $selectedDeparture departure'
                          : 'Upcoming scheduled departure at $selectedDeparture',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                      ),
                ),
                const SizedBox(height: 12),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      ChoiceChip(
                        avatar: Icon(
                          Icons.gps_fixed_rounded,
                          size: 16,
                          color: isLiveTrip
                              ? routeColor
                              : colorScheme.onSurfaceVariant,
                        ),
                        label: const Text('Live Bus'),
                        selected: isLiveTrip,
                        onSelected: (_) {
                          setState(() => _selectedChipIndex = -1);
                        },
                      ),
                      for (var idx = 0; idx < visibleDepartures.length; idx++) ...[
                        const SizedBox(width: 8),
                        ChoiceChip(
                          label: Text(
                            showingTomorrow
                                ? 'Tmr ${visibleDepartures[idx]}'
                                : visibleDepartures[idx],
                          ),
                          selected: idx == _selectedChipIndex,
                          onSelected: (_) {
                            setState(() => _selectedChipIndex = idx);
                          },
                        ),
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
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Material(
                color: colorScheme.surfaceContainerLow,
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(20),
                ),
                clipBehavior: Clip.antiAlias,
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

                    final stopEta = transit.getDirectionalEta(
                      route: route,
                      targetStop: stop,
                    );
                    final isPassed = isLiveTrip && stopEta.hasPassed;

                    late final String rightTimeText;
                    late final String subtitleText;
                    if (isLiveTrip) {
                      if (isPassed) {
                        rightTimeText = 'Passed';
                        subtitleText = 'Bus already passed this stop';
                      } else {
                        final liveArrival =
                            now.add(Duration(minutes: stopEta.minutes));
                        rightTimeText = _formatClock(liveArrival);
                        subtitleText = summary.hasDelayAlert
                            ? '~${stopEta.minutes} min away (+${summary.estimatedDelayMinutes}m delay)'
                            : '~${stopEta.minutes} min away • Live GPS';
                      }
                    } else {
                      final dep = selectedDeparture ?? '08:00';
                      final scheduledTime = Formatters.addMinutesToClock(
                        dep,
                        stop.offsetMinutes,
                      );
                      final adjustedTime = summary.hasDelayAlert
                          ? Formatters.addMinutesToClock(
                              scheduledTime,
                              summary.estimatedDelayMinutes,
                            )
                          : scheduledTime;
                      rightTimeText = adjustedTime;
                      subtitleText = summary.hasDelayAlert
                          ? 'Scheduled $scheduledTime (+${summary.estimatedDelayMinutes}m delay)'
                          : 'Stop ${index + 1} • +${stop.offsetMinutes} min from origin';
                    }

                    final dotColor = isPassed
                        ? colorScheme.outline
                        : (isSelected ? routeColor : colorScheme.surface);
                    final lineColor = isPassed
                        ? colorScheme.outlineVariant
                        : routeColor.withValues(alpha: 0.7);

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
                                        : lineColor,
                                  ),
                                  Container(
                                    width: isSelected ? 16 : 12,
                                    height: isSelected ? 16 : 12,
                                    decoration: BoxDecoration(
                                      color: dotColor,
                                      shape: BoxShape.circle,
                                      border: Border.all(
                                        color: isPassed
                                            ? colorScheme.outline
                                            : (isSelected
                                                ? Colors.white
                                                : routeColor),
                                        width: 3,
                                      ),
                                    ),
                                  ),
                                  Expanded(
                                    child: Container(
                                      width: 3,
                                      color: isLast
                                          ? Colors.transparent
                                          : lineColor,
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
                                              color: isPassed
                                                  ? colorScheme.onSurfaceVariant
                                                  : null,
                                            ),
                                          ),
                                          const SizedBox(height: 2),
                                          Text(
                                            subtitleText,
                                            style: Theme.of(context)
                                                .textTheme
                                                .bodySmall
                                                ?.copyWith(
                                                  color: (!isPassed &&
                                                          summary.hasDelayAlert)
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
                                      rightTimeText,
                                      style: Theme.of(context)
                                          .textTheme
                                          .titleSmall
                                          ?.copyWith(
                                            fontWeight: FontWeight.w800,
                                            color: isPassed
                                                ? colorScheme.onSurfaceVariant
                                                : null,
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
                    Icon(
                      selectedDirectionalEta.hasPassed
                          ? Icons.check_circle_outline_rounded
                          : Icons.timer_outlined,
                      color: selectedDirectionalEta.hasPassed
                          ? colorScheme.onSurfaceVariant
                          : routeColor,
                    ),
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
                            selectedDirectionalEta.hasPassed
                                ? 'Live bus already passed • heading to ${route.destinationName}'
                                : summary.hasDelayAlert
                                    ? 'Live bus ETA: ~${selectedDirectionalEta.minutes} min (${_formatClock(now.add(Duration(minutes: selectedDirectionalEta.minutes)))}, adjusted for delay)'
                                    : 'Live bus ETA: ~${selectedDirectionalEta.minutes} min (${_formatClock(now.add(Duration(minutes: selectedDirectionalEta.minutes)))})',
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
