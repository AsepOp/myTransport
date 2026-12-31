import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';

/// Compact, high-contrast route plate (T01 emerald, T02 amber, T03 cobalt, T04 red).
class RouteBadge extends StatelessWidget {
  final String routeNumber;
  final bool large;

  const RouteBadge({
    super.key,
    required this.routeNumber,
    this.large = false,
  });

  @override
  Widget build(BuildContext context) {
    final bg = AppTheme.colorForRoute(routeNumber);
    final fg = bg.computeLuminance() > 0.45
        ? const Color(0xFF090B0E)
        : Colors.white;

    return Container(
      width: large ? 52 : 44,
      height: large ? 34 : 30,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        routeNumber,
        style: TextStyle(
          color: fg,
          fontWeight: FontWeight.w800,
          fontSize: large ? 14 : 12.5,
          letterSpacing: 0.3,
        ),
      ),
    );
  }
}
