import 'package:material_ui/material_ui.dart';

import '../models/bus_route.dart';
import '../models/crowdsync_summary.dart';
import '../theme/app_theme.dart';
import '../utils/formatters.dart';

/// Rule-based CrowdSync delay alert banner shown when >= 2 recent delay reports
/// exist for the same route. Harmonized with the OLED dark surface tokens.
class DelayAlertBanner extends StatelessWidget {
  final BusRoute route;
  final CrowdSyncSummary summary;
  final VoidCallback? onTap;

  const DelayAlertBanner({
    super.key,
    required this.route,
    required this.summary,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bg = isDark ? const Color(0xFF231909) : const Color(0xFFFFFBEB);
    final border = isDark
        ? AppTheme.warnAmber.withValues(alpha: 0.45)
        : const Color(0xFFFCD34D);
    final fg = isDark ? const Color(0xFFFDE68A) : const Color(0xFF92400E);

    final updatedText = summary.latestReportTime != null
        ? 'Updated ${Formatters.timeAgo(summary.latestReportTime!)}'
        : 'Recent reports';

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 11),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: border),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(Icons.schedule_send_rounded, color: fg, size: 20),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'CrowdSync Delay Alert • ${route.routeNumber}',
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 13,
                      color: fg,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${summary.recentDelayReports} recent delay reports • '
                    'Est. +${summary.estimatedDelayMinutes} min ($updatedText).',
                    style: TextStyle(
                      fontSize: 12,
                      color: fg.withValues(alpha: 0.9),
                    ),
                  ),
                ],
              ),
            ),
            if (onTap != null) Icon(Icons.chevron_right_rounded, color: fg),
          ],
        ),
      ),
    );
  }
}
