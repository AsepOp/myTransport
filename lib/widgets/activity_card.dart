// AI-assisted: Google Antigravity (Gemini), see AI Log #4
import 'package:material_ui/material_ui.dart';

/// Dark editorial activity feed card using the app's unified typography.
///
/// Uses a `#242424` fill (adaptive in light mode), `20px` border radius,
/// `16px` padding, `12px` vertical spacing (no dividers), a muted metadata row
/// (`timestamp` left, `#ID` right in `#9E9E9E`), a `40×40` rounded-square avatar
/// or custom [leading], optional rounded-square photo thumbnails, sage-green
/// (`#76B87A`) whole-word status keyword highlighting, and a `0.98x` tap scale.
class ActivityCard extends StatefulWidget {
  final String timestamp;
  final String idTag;
  final String authorName;
  final String description;
  final List<String> highlightedKeywords;
  final List<ImageProvider> thumbnails;
  final Widget? leading;
  final Widget? trailing;
  final VoidCallback? onTap;

  const ActivityCard({
    super.key,
    required this.timestamp,
    required this.idTag,
    required this.authorName,
    required this.description,
    this.highlightedKeywords = const [
      'completed',
      'verified',
      'resolved',
      'low',
      'on time',
    ],
    this.thumbnails = const [],
    this.leading,
    this.trailing,
    this.onTap,
  });

  @override
  State<ActivityCard> createState() => _ActivityCardState();
}

class _ActivityCardState extends State<ActivityCard> {
  bool _pressed = false;

  static const Color _cardFillDark = Color(0xFF242424);
  static const Color _metaGreyDark = Color(0xFF9E9E9E);
  static const Color _bodyInkDark = Color(0xFFE5E5E5);
  static const Color _sageGreen = Color(0xFF76B87A);

  List<TextSpan> _buildHighlightedSpans(String text, TextStyle baseStyle) {
    if (widget.highlightedKeywords.isEmpty) {
      return [TextSpan(text: text, style: baseStyle)];
    }

    // Whole-word match (\b) so "Unverified" does not falsely match "verified".
    final pattern = RegExp(
      '\\b(?:${widget.highlightedKeywords.map(RegExp.escape).join('|')})\\b',
      caseSensitive: false,
    );
    final spans = <TextSpan>[];
    var start = 0;

    for (final match in pattern.allMatches(text)) {
      if (match.start > start) {
        spans.add(TextSpan(
          text: text.substring(start, match.start),
          style: baseStyle,
        ));
      }
      spans.add(TextSpan(
        text: text.substring(match.start, match.end),
        style: baseStyle.copyWith(
          color: _sageGreen,
          fontWeight: FontWeight.w600,
        ),
      ));
      start = match.end;
    }

    if (start < text.length) {
      spans.add(TextSpan(text: text.substring(start), style: baseStyle));
    }
    return spans;
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    final cardColor = isDark ? _cardFillDark : colorScheme.surfaceContainerLow;
    final metaColor = isDark ? _metaGreyDark : colorScheme.onSurfaceVariant;
    final bodyColor = isDark ? _bodyInkDark : colorScheme.onSurface;
    final avatarBg = isDark
        ? const Color(0xFF323232)
        : colorScheme.surfaceContainerHigh;

    final metaStyle = (textTheme.labelMedium ?? const TextStyle()).copyWith(
      fontSize: 12.5,
      color: metaColor,
      fontWeight: FontWeight.w600,
      fontFeatures: const [FontFeature.tabularFigures()],
    );
    final titleStyle = (textTheme.titleSmall ?? const TextStyle()).copyWith(
      fontSize: 14.5,
      fontWeight: FontWeight.w700,
      color: bodyColor,
    );
    final bodyStyle = (textTheme.bodyMedium ?? const TextStyle()).copyWith(
      fontSize: 13.5,
      height: 1.45,
      color: isDark ? const Color(0xFFC8C8C8) : colorScheme.onSurfaceVariant,
      fontWeight: FontWeight.w400,
    );

    final initial = widget.authorName.trim().isNotEmpty
        ? widget.authorName.trim()[0].toUpperCase()
        : 'U';

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: GestureDetector(
        onTapDown: widget.onTap != null
            ? (_) => setState(() => _pressed = true)
            : null,
        onTapUp: widget.onTap != null
            ? (_) => setState(() => _pressed = false)
            : null,
        onTapCancel: widget.onTap != null
            ? () => setState(() => _pressed = false)
            : null,
        onTap: widget.onTap,
        child: AnimatedScale(
          scale: _pressed ? 0.98 : 1.0,
          duration: const Duration(milliseconds: 120),
          curve: Curves.easeOut,
          child: Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: cardColor,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: isDark
                    ? Colors.white.withValues(alpha: 0.08)
                    : colorScheme.outlineVariant.withValues(alpha: 0.6),
                width: 1.0,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Top metadata row (timestamp left, #ID right)
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(widget.timestamp, style: metaStyle),
                    Text(widget.idTag, style: metaStyle),
                  ],
                ),
                const SizedBox(height: 12),

                // Avatar (40x40 rounded-square radius 10) or custom leading + description
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    widget.leading ??
                        Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            color: avatarBg,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          alignment: Alignment.center,
                          child: Text(
                            initial,
                            style: titleStyle.copyWith(fontSize: 16),
                          ),
                        ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(widget.authorName, style: titleStyle),
                          const SizedBox(height: 4),
                          Text.rich(
                            TextSpan(
                              children: _buildHighlightedSpans(
                                widget.description,
                                bodyStyle,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (widget.trailing != null) ...[
                      const SizedBox(width: 6),
                      widget.trailing!,
                    ],
                  ],
                ),

                // Optional rounded-square photo thumbnails below text
                if (widget.thumbnails.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  SizedBox(
                    height: 64,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      itemCount: widget.thumbnails.length,
                      separatorBuilder: (_, _) => const SizedBox(width: 8),
                      itemBuilder: (context, idx) {
                        return ClipRRect(
                          borderRadius: BorderRadius.circular(10),
                          child: Image(
                            image: widget.thumbnails[idx],
                            width: 64,
                            height: 64,
                            fit: BoxFit.cover,
                          ),
                        );
                      },
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
