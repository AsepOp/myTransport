import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../models/bus_route.dart';
import '../providers/auth_provider.dart';
import '../providers/transit_provider.dart';
import '../widgets/occupancy_badge.dart';
import '../widgets/route_badge.dart';
import 'live_tracker_screen.dart';

/// Screen 9: Bookmarked favorite routes in a borderless hairline-divided sheet
/// with live ETA, CrowdSync occupancy status, one-tap tracking, and unbookmarking.
class FavoritesScreen extends StatelessWidget {
  final VoidCallback onBrowseRoutes;

  const FavoritesScreen({super.key, required this.onBrowseRoutes});

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final transit = context.watch<TransitProvider>();
    final colorScheme = Theme.of(context).colorScheme;

    final favoriteRoutes = <BusRoute>[];
    for (final id in auth.favoriteRouteIds) {
      final route = transit.getRouteById(id);
      if (route != null) favoriteRoutes.add(route);
    }

    if (favoriteRoutes.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 64,
                height: 64,
                decoration: BoxDecoration(
                  color: colorScheme.surfaceContainerHigh,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.star_border_rounded,
                  size: 32,
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 16),
              Text(
                'No Saved Routes',
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.3,
                    ),
              ),
              const SizedBox(height: 6),
              Text(
                'Star any bus line to pin it here for one-tap live tracking.',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                    ),
              ),
              const SizedBox(height: 22),
              FilledButton.icon(
                style: FilledButton.styleFrom(minimumSize: const Size(190, 48)),
                onPressed: onBrowseRoutes,
                icon: const Icon(Icons.directions_bus_rounded, size: 18),
                label: const Text('Browse Routes'),
              ),
            ],
          ),
        ),
      );
    }

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 112),
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(4, 0, 4, 10),
          child: Text(
            'PINNED LINES (${favoriteRoutes.length})',
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1.0,
                ),
          ),
        ),
        Material(
          color: colorScheme.surfaceContainerLow,
          borderRadius: BorderRadius.circular(20),
          clipBehavior: Clip.antiAlias,
          child: ListView.separated(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: favoriteRoutes.length,
            separatorBuilder: (_, _) => Divider(
              height: 1,
              indent: 72,
              color: colorScheme.outlineVariant,
            ),
            itemBuilder: (context, index) {
              final route = favoriteRoutes[index];
              final eta = transit.getEstimatedEtaMinutes(route: route);
              final summary = transit.getCrowdSyncForRoute(route.routeId);

              return InkWell(
                onTap: () {
                  Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => LiveTrackerScreen(routeId: route.routeId),
                    ),
                  );
                },
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 14,
                  ),
                  child: Row(
                    children: [
                      RouteBadge(routeNumber: route.routeNumber),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '${route.originName} → ${route.destinationName}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 15,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Wrap(
                              spacing: 8,
                              runSpacing: 4,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: [
                                Text(
                                  '~$eta min',
                                  style: Theme.of(context)
                                      .textTheme
                                      .labelMedium
                                      ?.copyWith(
                                        color: colorScheme.primary,
                                        fontWeight: FontWeight.w800,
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
                          ],
                        ),
                      ),
                      IconButton(
                        tooltip: 'Remove from favorites',
                        icon: Icon(
                          Icons.star_rounded,
                          color: colorScheme.secondary,
                        ),
                        onPressed: () async {
                          final ok =
                              await auth.toggleFavoriteRoute(route.routeId);
                          if (!context.mounted) return;
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              backgroundColor: ok ? null : colorScheme.error,
                              content: Text(
                                ok
                                    ? 'Removed ${route.routeNumber} from Favorites.'
                                    : (auth.errorMessage ??
                                        'Could not remove route from Favorites.'),
                              ),
                            ),
                          );
                        },
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}
