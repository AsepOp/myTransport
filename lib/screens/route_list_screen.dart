import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../providers/auth_provider.dart';
import '../providers/transit_provider.dart';
import '../theme/app_theme.dart';
import '../widgets/activity_card.dart';
import '../widgets/route_badge.dart';
import 'live_tracker_screen.dart';

/// Screen 5: Sleek borderless searchable bus route catalog using ListView.builder.
class RouteListScreen extends StatefulWidget {
  final ValueNotifier<int>? searchFocusTrigger;

  const RouteListScreen({super.key, this.searchFocusTrigger});

  @override
  State<RouteListScreen> createState() => _RouteListScreenState();
}

class _RouteListScreenState extends State<RouteListScreen> {
  final _searchController = TextEditingController();
  final _searchFocusNode = FocusNode();

  @override
  void initState() {
    super.initState();
    widget.searchFocusTrigger?.addListener(_onFocusRequested);
  }

  @override
  void didUpdateWidget(covariant RouteListScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.searchFocusTrigger != widget.searchFocusTrigger) {
      oldWidget.searchFocusTrigger?.removeListener(_onFocusRequested);
      widget.searchFocusTrigger?.addListener(_onFocusRequested);
    }
  }

  void _onFocusRequested() {
    if (mounted) {
      _searchFocusNode.requestFocus();
    }
  }

  @override
  void dispose() {
    widget.searchFocusTrigger?.removeListener(_onFocusRequested);
    _searchController.dispose();
    _searchFocusNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final transit = context.watch<TransitProvider>();
    final auth = context.watch<AuthProvider>();
    final routes = transit.filteredRoutes;
    final colorScheme = Theme.of(context).colorScheme;

    if (_searchController.text != transit.searchQuery) {
      _searchController.value = TextEditingValue(
        text: transit.searchQuery,
        selection: TextSelection.collapsed(offset: transit.searchQuery.length),
      );
    }

    final isDark = Theme.of(context).brightness == Brightness.dark;
    final searchFill =
        isDark ? const Color(0xFF242424) : colorScheme.surfaceContainerLow;

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
          child: TextField(
            controller: _searchController,
            focusNode: _searchFocusNode,
            onChanged: transit.setSearchQuery,
            decoration: InputDecoration(
              hintText: 'Search bus number, destination, or stop...',
              prefixIcon: const Icon(Icons.search_rounded),
              filled: true,
              fillColor: searchFill,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: BorderSide.none,
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: BorderSide.none,
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: BorderSide(
                  color: colorScheme.onSurface.withValues(alpha: 0.35),
                  width: 1.2,
                ),
              ),
              suffixIcon: transit.searchQuery.isNotEmpty
                  ? IconButton(
                      icon: const Icon(Icons.clear_rounded),
                      onPressed: () {
                        _searchController.clear();
                        transit.setSearchQuery('');
                      },
                    )
                  : null,
            ),
          ),
        ),
        Expanded(
          child: routes.isEmpty
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.search_off_rounded,
                          size: 48,
                          color: colorScheme.onSurfaceVariant,
                        ),
                        const SizedBox(height: 10),
                        Text(
                          'No matching routes',
                          style: Theme.of(context)
                              .textTheme
                              .titleMedium
                              ?.copyWith(fontWeight: FontWeight.bold),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Try T01, UMT, Pasar Payang, or Terminal.',
                          style: TextStyle(color: colorScheme.onSurfaceVariant),
                        ),
                      ],
                    ),
                  ),
                )
              : ListView.builder(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 112),
                  itemCount: routes.length,
                  itemBuilder: (context, index) {
                    final route = routes[index];
                    final isFav = auth.isFavoriteRoute(route.routeId);
                    final summary =
                        transit.getCrowdSyncForRoute(route.routeId);
                    final eta = transit.getEstimatedEtaMinutes(route: route);
                    final stopNames = route.stopsList
                        .map((s) => s.name)
                        .join(' • ');

                    return _StaggeredRouteItem(
                      key: ValueKey('stagger_${route.routeId}_$index'),
                      index: index,
                      child: ActivityCard(
                        timestamp:
                            '~$eta min • ${route.stopsList.length} stops',
                        idTag: '#${route.routeNumber}',
                        authorName:
                            '${route.originName} → ${route.destinationName}',
                        description:
                            'Capacity: ${summary.voteBadgeText} — $stopNames',
                        leading: RouteBadge(
                          routeNumber: route.routeNumber,
                          large: true,
                        ),
                        trailing: IconButton(
                          tooltip: isFav
                              ? 'Remove from favorites'
                              : 'Add to favorites',
                          visualDensity: VisualDensity.compact,
                          icon: Icon(
                            isFav
                                ? Icons.star_rounded
                                : Icons.star_outline_rounded,
                            color: isFav
                                ? AppTheme.warnAmber
                                : colorScheme.onSurfaceVariant,
                          ),
                          onPressed: () async {
                            await auth.toggleFavoriteRoute(route.routeId);
                            if (!context.mounted) return;
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                duration: const Duration(seconds: 2),
                                content: Text(
                                  isFav
                                      ? 'Removed ${route.routeNumber} from Favorites.'
                                      : 'Saved ${route.routeNumber} to Favorites.',
                                ),
                              ),
                            );
                          },
                        ),
                        onTap: () {
                          Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) =>
                                  LiveTrackerScreen(routeId: route.routeId),
                            ),
                          );
                        },
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }
}

/// Smooth 50ms-per-item staggered fade + upward slide entrance for route cards.
class _StaggeredRouteItem extends StatefulWidget {
  final int index;
  final Widget child;

  const _StaggeredRouteItem({
    super.key,
    required this.index,
    required this.child,
  });

  @override
  State<_StaggeredRouteItem> createState() => _StaggeredRouteItemState();
}

class _StaggeredRouteItemState extends State<_StaggeredRouteItem>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _opacity;
  late final Animation<Offset> _slide;
  Timer? _delayTimer;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 320),
    );
    final curved = CurvedAnimation(
      parent: _controller,
      curve: Curves.easeOutCubic,
    );
    _opacity = Tween<double>(begin: 0.0, end: 1.0).animate(curved);
    _slide = Tween<Offset>(
      begin: const Offset(0.0, 0.12),
      end: Offset.zero,
    ).animate(curved);

    final delayMs = (widget.index * 50).clamp(0, 400);
    if (delayMs == 0) {
      _controller.forward();
    } else {
      _delayTimer = Timer(Duration(milliseconds: delayMs), () {
        if (mounted) _controller.forward();
      });
    }
  }

  @override
  void dispose() {
    _delayTimer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: _opacity,
      child: SlideTransition(
        position: _slide,
        child: widget.child,
      ),
    );
  }
}
