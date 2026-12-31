import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../models/bus_route.dart';
import '../providers/auth_provider.dart';
import '../providers/transit_provider.dart';
import '../theme/app_theme.dart';
import '../widgets/activity_card.dart';
import '../widgets/route_badge.dart';
import 'live_tracker_screen.dart';

/// Screen 9: Bookmarked favorite routes styled with Dark Editorial ActivityCards
/// matching RouteListScreen, scrolling smoothly behind the floating GlassNavBar.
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
          padding: const EdgeInsets.fromLTRB(28, 28, 28, 100),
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

    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 112),
      itemCount: favoriteRoutes.length + 1,
      itemBuilder: (context, index) {
        if (index == 0) {
          return Padding(
            padding: const EdgeInsets.fromLTRB(4, 0, 4, 10),
            child: Text(
              'PINNED LINES (${favoriteRoutes.length})',
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1.0,
                  ),
            ),
          );
        }

        final route = favoriteRoutes[index - 1];
        final eta = transit.getEstimatedEtaMinutes(route: route);
        final summary = transit.getCrowdSyncForRoute(route.routeId);
        final stopNames = route.stopsList.map((s) => s.name).join(' • ');

        return ActivityCard(
          timestamp: '~$eta min • ${route.stopsList.length} stops',
          idTag: '#${route.routeNumber}',
          authorName: '${route.originName} → ${route.destinationName}',
          description: 'Capacity: ${summary.voteBadgeText} — $stopNames',
          leading: RouteBadge(
            routeNumber: route.routeNumber,
            large: true,
          ),
          trailing: IconButton(
            tooltip: 'Remove from favorites',
            visualDensity: VisualDensity.compact,
            icon: const Icon(
              Icons.star_rounded,
              color: AppTheme.warnAmber,
            ),
            onPressed: () async {
              final ok = await auth.toggleFavoriteRoute(route.routeId);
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
          onTap: () {
            Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => LiveTrackerScreen(routeId: route.routeId),
              ),
            );
          },
        );
      },
    );
  }
}
