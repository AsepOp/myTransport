// AI-assisted: Google Antigravity (Gemini), see AI Log #4
import 'dart:ui';

import 'package:material_ui/material_ui.dart';

/// Reusable Apple-style glassmorphism surface using [ClipRRect] +
/// [BackdropFilter] (`sigmaX: 14, sigmaY: 14`), a subtle translucent white
/// gradient fill, a 1.2px specular light border, and a clipped transparent
/// [Material] + [InkWell] ripple when [onTap] is provided.
///
/// GPU performance tip: prefer using [GlassCard] on floating map overlays,
/// control capsules, or bottom sheets rather than dozens of scrolling rows.
class GlassCard extends StatelessWidget {
  final Widget child;
  final VoidCallback? onTap;
  final double borderRadius;
  final BorderRadius? borderRadiusGeometry;
  final EdgeInsetsGeometry? padding;
  final Color? baseTint;

  const GlassCard({
    super.key,
    required this.child,
    this.onTap,
    this.borderRadius = 20.0,
    this.borderRadiusGeometry,
    this.padding,
    this.baseTint,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final radius = borderRadiusGeometry ?? BorderRadius.circular(borderRadius);

    final tint = baseTint ??
        (isDark
            ? const Color(0xFF0E131A).withValues(alpha: 0.62)
            : Colors.white.withValues(alpha: 0.68));

    final gradientColors = isDark
        ? [
            Colors.white.withValues(alpha: 0.14),
            Colors.white.withValues(alpha: 0.04),
          ]
        : [
            Colors.white.withValues(alpha: 0.50),
            Colors.white.withValues(alpha: 0.22),
          ];

    final borderColor = isDark
        ? Colors.white.withValues(alpha: 0.20)
        : Colors.white.withValues(alpha: 0.75);

    final innerContent =
        padding != null ? Padding(padding: padding!, child: child) : child;

    return RepaintBoundary(
      child: ClipRRect(
        borderRadius: radius,
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: tint,
              borderRadius: radius,
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: gradientColors,
              ),
              border: Border.all(
                color: borderColor,
                width: 1.2,
              ),
            ),
            child: Material(
              type: MaterialType.transparency,
              child: onTap != null
                  ? InkWell(
                      onTap: onTap,
                      borderRadius: radius,
                      splashColor: Colors.white.withValues(alpha: 0.16),
                      highlightColor: Colors.white.withValues(alpha: 0.08),
                      child: innerContent,
                    )
                  : innerContent,
            ),
          ),
        ),
      ),
    );
  }
}
