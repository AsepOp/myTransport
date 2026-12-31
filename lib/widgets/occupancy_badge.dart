import 'package:material_ui/material_ui.dart';

import '../models/incident_report.dart';
import '../theme/app_theme.dart';

/// Color-coded CrowdSync occupancy pill badge harmonized with OLED Dark tokens.
class OccupancyBadge extends StatelessWidget {
  final String status;
  final String? customLabel;
  final bool compact;

  const OccupancyBadge({
    super.key,
    required this.status,
    this.customLabel,
    this.compact = false,
  });

  @override
  Widget build(BuildContext context) {
    final style = _styleFor(status, Theme.of(context).brightness);
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 8 : 10,
        vertical: compact ? 3 : 5,
      ),
      decoration: BoxDecoration(
        color: style.background,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(style.icon, size: compact ? 12 : 14, color: style.foreground),
          const SizedBox(width: 4),
          Text(
            customLabel ?? status,
            style: TextStyle(
              fontSize: compact ? 11 : 12,
              fontWeight: FontWeight.w700,
              color: style.foreground,
            ),
          ),
        ],
      ),
    );
  }

  ({Color background, Color foreground, IconData icon}) _styleFor(
    String status,
    Brightness brightness,
  ) {
    final isDark = brightness == Brightness.dark;
    switch (status) {
      case OccupancyLevels.low:
        return (
          background: isDark
              ? AppTheme.liveEmerald.withValues(alpha: 0.16)
              : const Color(0xFFD1FAE5),
          foreground: isDark ? const Color(0xFF6EE7B7) : const Color(0xFF065F46),
          icon: Icons.event_seat_rounded,
        );
      case OccupancyLevels.moderate:
        return (
          background: isDark
              ? AppTheme.warnAmber.withValues(alpha: 0.16)
              : const Color(0xFFFEF3C7),
          foreground: isDark ? const Color(0xFFFCD34D) : const Color(0xFF92400E),
          icon: Icons.groups_rounded,
        );
      case OccupancyLevels.full:
        return (
          background: isDark
              ? AppTheme.alertRed.withValues(alpha: 0.18)
              : const Color(0xFFFEE2E2),
          foreground: isDark ? const Color(0xFFFCA5A5) : const Color(0xFF991B1B),
          icon: Icons.warning_amber_rounded,
        );
      default:
        return (
          background: isDark
              ? AppTheme.elevatedSurface
              : const Color(0xFFF1F5F9),
          foreground: isDark
              ? AppTheme.inkSecondary
              : const Color(0xFF475569),
          icon: Icons.help_outline_rounded,
        );
    }
  }
}
