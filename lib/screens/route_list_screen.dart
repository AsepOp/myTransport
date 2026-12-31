import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../providers/auth_provider.dart';
import '../providers/transit_provider.dart';
import '../theme/app_theme.dart';
import '../widgets/occupancy_badge.dart';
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
              : Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 104),
                  child: Material(
                    color: colorScheme.surfaceContainerLow,
                    borderRadius: BorderRadius.circular(20),
                    clipBehavior: Clip.antiAlias,
                    child: ListView.separated(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      itemCount: routes.length,
                      separatorBuilder: (_, _) => Divider(
                        height: 1,
                        indent: 72,
                        color: colorScheme.outlineVariant,
                      ),
                      itemBuilder: (context, index) {
                        final route = routes[index];
                        final isFav = auth.isFavoriteRoute(route.routeId);
                        final summary =
                            transit.getCrowdSyncForRoute(route.routeId);
                        final eta =
                            transit.getEstimatedEtaMinutes(route: route);

                        return ListTile(
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 10,
                          ),
                          leading: RouteBadge(
                            routeNumber: route.routeNumber,
                            large: true,
                          ),
                          title: Text(
                            '${route.originName} → ${route.destinationName}',
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 15,
                            ),
                          ),
                          subtitle: Padding(
                            padding: const EdgeInsets.only(top: 6),
                            child: Wrap(
                              spacing: 8,
                              runSpacing: 6,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: [
                                Text(
                                  '~$eta min • ${route.stopsList.length} stops',
                                  style: Theme.of(context)
                                      .textTheme
                                      .bodySmall
                                      ?.copyWith(
                                        color: colorScheme.onSurfaceVariant,
                                        fontFeatures: const [
                                          FontFeature.tabularFigures(),
                                        ],
                                      ),
                                ),
                                OccupancyBadge(
                                  status: summary.occupancyStatus,
                                  customLabel: summary.voteBadgeText,
                                  compact: true,
                                ),
                              ],
                            ),
                          ),
                          trailing: IconButton(
                            tooltip: isFav
                                ? 'Remove from favorites'
                                : 'Add to favorites',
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
                        );
                      },
                    ),
                  ),
                ),
        ),
      ],
    );
  }
}
