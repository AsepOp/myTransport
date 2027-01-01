// AI-assisted: Google Antigravity (Gemini), see AI Log #4
import 'dart:ui';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

/// Descriptor for a single tab inside [GlassNavBar].
class GlassNavItem {
  final IconData icon;
  final IconData? activeIcon;
  final String label;

  const GlassNavItem({
    required this.icon,
    this.activeIcon,
    required this.label,
  });
}

/// Floating Apple-style dark Liquid Glass navigation dock.
///
/// Detached capsule (`height: 64`, `borderRadius: 32`) floating above the bottom
/// safe area with `ImageFilter.blur(sigmaX: 18, sigmaY: 18)`, a `1px` top-to-bottom
/// white gradient specular border (`alpha: 0.25 -> 0.06`), a smoothly gliding
/// frosted active-tab glow, `0.92x` spring tap bounce, and `HapticFeedback.lightImpact()`.
class GlassNavBar extends StatelessWidget {
  final int currentIndex;
  final ValueChanged<int> onTap;
  final List<GlassNavItem> items;

  const GlassNavBar({
    super.key,
    required this.currentIndex,
    required this.onTap,
    required this.items,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bottomInset = MediaQuery.paddingOf(context).bottom;
    final radius = BorderRadius.circular(32);

    final fillColor = isDark
        ? Colors.black.withValues(alpha: 0.45)
        : Colors.white.withValues(alpha: 0.78);
    final activeGlowColor = isDark
        ? Colors.white.withValues(alpha: 0.14)
        : Colors.black.withValues(alpha: 0.08);
    final activeIconColor = isDark ? Colors.white : const Color(0xFF0B0F17);
    final inactiveIconColor = isDark
        ? Colors.white.withValues(alpha: 0.62)
        : const Color(0xFF5B6575);

    return Padding(
      padding: EdgeInsets.fromLTRB(24, 0, 24, bottomInset + 12),
      child: RepaintBoundary(
        child: Container(
          height: 64,
          decoration: BoxDecoration(
            borderRadius: radius,
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: isDark ? 0.45 : 0.14),
                blurRadius: 24,
                offset: const Offset(0, 10),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: radius,
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
              child: CustomPaint(
                foregroundPainter: _SpecularGradientBorderPainter(
                  borderRadius: 32,
                  strokeWidth: 1.0,
                  topColor: isDark
                      ? Colors.white.withValues(alpha: 0.25)
                      : Colors.white.withValues(alpha: 0.90),
                  bottomColor: isDark
                      ? Colors.white.withValues(alpha: 0.06)
                      : Colors.black.withValues(alpha: 0.10),
                ),
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: fillColor,
                    borderRadius: radius,
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 6,
                    ),
                    child: LayoutBuilder(
                      builder: (context, constraints) {
                        final count = items.isEmpty ? 1 : items.length;
                        final slotWidth = constraints.maxWidth / count;
                        final clampedIndex = currentIndex.clamp(0, count - 1);

                        return Stack(
                          children: [
                            // Smoothly gliding frosted pill glow behind active icon
                            AnimatedPositioned(
                              duration: const Duration(milliseconds: 280),
                              curve: Curves.easeOutCubic,
                              left: clampedIndex * slotWidth + 4,
                              top: 0,
                              bottom: 0,
                              width: slotWidth - 8,
                              child: DecoratedBox(
                                decoration: BoxDecoration(
                                  color: activeGlowColor,
                                  borderRadius: BorderRadius.circular(26),
                                ),
                              ),
                            ),

                            // Monochrome outline icon buttons with 0.92x spring bounce
                            Row(
                              children: [
                                for (var i = 0; i < items.length; i++)
                                  Expanded(
                                    child: _GlassNavButton(
                                      item: items[i],
                                      selected: i == clampedIndex,
                                      activeColor: activeIconColor,
                                      inactiveColor: inactiveIconColor,
                                      onTap: () {
                                        HapticFeedback.lightImpact();
                                        onTap(i);
                                      },
                                    ),
                                  ),
                              ],
                            ),
                          ],
                        );
                      },
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _GlassNavButton extends StatefulWidget {
  final GlassNavItem item;
  final bool selected;
  final Color activeColor;
  final Color inactiveColor;
  final VoidCallback onTap;

  const _GlassNavButton({
    required this.item,
    required this.selected,
    required this.activeColor,
    required this.inactiveColor,
    required this.onTap,
  });

  @override
  State<_GlassNavButton> createState() => _GlassNavButtonState();
}

class _GlassNavButtonState extends State<_GlassNavButton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _bounceController;
  late final Animation<double> _scaleAnim;

  @override
  void initState() {
    super.initState();
    _bounceController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 220),
    );
    _scaleAnim = TweenSequence<double>([
      TweenSequenceItem(
        tween: Tween(begin: 1.0, end: 0.92)
            .chain(CurveTween(curve: Curves.easeOut)),
        weight: 40,
      ),
      TweenSequenceItem(
        tween: Tween(begin: 0.92, end: 1.0)
            .chain(CurveTween(curve: Curves.elasticOut)),
        weight: 60,
      ),
    ]).animate(_bounceController);
  }

  @override
  void dispose() {
    _bounceController.dispose();
    super.dispose();
  }

  void _handleTap() {
    _bounceController.forward(from: 0.0);
    widget.onTap();
  }

  @override
  Widget build(BuildContext context) {
    final iconColor =
        widget.selected ? widget.activeColor : widget.inactiveColor;

    return Tooltip(
      message: widget.item.label,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: _handleTap,
        child: ScaleTransition(
          scale: _scaleAnim,
          child: Center(
            child: Icon(
              widget.item.icon,
              size: 24,
              color: iconColor,
            ),
          ),
        ),
      ),
    );
  }
}

class _SpecularGradientBorderPainter extends CustomPainter {
  final double borderRadius;
  final double strokeWidth;
  final Color topColor;
  final Color bottomColor;

  const _SpecularGradientBorderPainter({
    required this.borderRadius,
    required this.strokeWidth,
    required this.topColor,
    required this.bottomColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Rect.fromLTWH(
      strokeWidth / 2,
      strokeWidth / 2,
      size.width - strokeWidth,
      size.height - strokeWidth,
    );
    final rrect = RRect.fromRectAndRadius(rect, Radius.circular(borderRadius));
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [topColor, bottomColor],
      ).createShader(rect);
    canvas.drawRRect(rrect, paint);
  }

  @override
  bool shouldRepaint(covariant _SpecularGradientBorderPainter oldDelegate) {
    return oldDelegate.topColor != topColor ||
        oldDelegate.bottomColor != bottomColor ||
        oldDelegate.borderRadius != borderRadius ||
        oldDelegate.strokeWidth != strokeWidth;
  }
}
