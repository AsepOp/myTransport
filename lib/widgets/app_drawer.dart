import 'dart:ui';

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../providers/auth_provider.dart';
import '../providers/theme_provider.dart';
import '../providers/transit_provider.dart';
import 'confirm_logout_dialog.dart';

/// Shared Navigation Drawer styled with Apple Liquid Glass (translucent
/// BackdropFilter blur, specular glass border, and frosted active-tab pills).
class AppDrawer extends StatelessWidget {
  final int currentTabIndex;
  final ValueChanged<int> onSelectTab;

  const AppDrawer({
    super.key,
    required this.currentTabIndex,
    required this.onSelectTab,
  });

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final themeProvider = context.watch<ThemeProvider>();
    final transit = context.watch<TransitProvider>();
    final user = auth.currentUser;
    final colorScheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    const drawerRadius = BorderRadius.horizontal(right: Radius.circular(28));
    final glassFill = isDark
        ? Colors.black.withValues(alpha: 0.56)
        : Colors.white.withValues(alpha: 0.78);
    final glassBorder = isDark
        ? Colors.white.withValues(alpha: 0.20)
        : Colors.white.withValues(alpha: 0.85);
    final glassDivider = isDark
        ? Colors.white.withValues(alpha: 0.10)
        : Colors.black.withValues(alpha: 0.08);
    final glassCardFill = isDark
        ? Colors.white.withValues(alpha: 0.08)
        : Colors.white.withValues(alpha: 0.55);

    return Drawer(
      backgroundColor: Colors.transparent,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      shape: const RoundedRectangleBorder(borderRadius: drawerRadius),
      child: RepaintBoundary(
        child: ClipRRect(
          borderRadius: drawerRadius,
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: glassFill,
                borderRadius: drawerRadius,
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: isDark
                      ? [
                          Colors.white.withValues(alpha: 0.12),
                          Colors.white.withValues(alpha: 0.03),
                        ]
                      : [
                          Colors.white.withValues(alpha: 0.65),
                          Colors.white.withValues(alpha: 0.35),
                        ],
                ),
                border: Border(
                  right: BorderSide(color: glassBorder, width: 1.2),
                ),
              ),
              child: SafeArea(
                child: Column(
                  children: [
                    // Frosted user header card
                    Padding(
                      padding: const EdgeInsets.fromLTRB(14, 14, 14, 10),
                      child: Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: glassCardFill,
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: glassBorder.withValues(alpha: 0.65),
                            width: 1.0,
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            CircleAvatar(
                              radius: 24,
                              backgroundColor: colorScheme.primary,
                              foregroundColor: colorScheme.onPrimary,
                              child: Text(
                                (user?.fullName.isNotEmpty ?? false)
                                    ? user!.fullName[0].toUpperCase()
                                    : 'M',
                                style: const TextStyle(
                                  fontSize: 20,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                            const SizedBox(height: 12),
                            Text(
                              user?.fullName ?? 'Guest Commuter',
                              style: Theme.of(context)
                                  .textTheme
                                  .titleMedium
                                  ?.copyWith(fontWeight: FontWeight.w800),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              user?.email ?? '',
                              style: Theme.of(context)
                                  .textTheme
                                  .bodySmall
                                  ?.copyWith(
                                    color: colorScheme.onSurfaceVariant,
                                  ),
                            ),
                            const SizedBox(height: 10),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 9,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: isDark
                                    ? Colors.black.withValues(alpha: 0.35)
                                    : Colors.white.withValues(alpha: 0.75),
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(color: glassDivider),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Container(
                                    width: 7,
                                    height: 7,
                                    decoration: BoxDecoration(
                                      color: auth.isFirebaseConnected
                                          ? colorScheme.primary
                                          : colorScheme.secondary,
                                      shape: BoxShape.circle,
                                    ),
                                  ),
                                  const SizedBox(width: 6),
                                  Text(
                                    auth.isFirebaseConnected
                                        ? 'Firebase Connected'
                                        : 'Local Demo Mode',
                                    style: Theme.of(context)
                                        .textTheme
                                        .labelSmall
                                        ?.copyWith(fontWeight: FontWeight.w700),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),

                    // Navigation links + toggles
                    Expanded(
                      child: ListView(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 4,
                        ),
                        children: [
                          _GlassDrawerTile(
                            icon: Icons.explore_outlined,
                            label: 'Home Map',
                            selected: currentTabIndex == 0,
                            onTap: () {
                              Navigator.pop(context);
                              onSelectTab(0);
                            },
                          ),
                          _GlassDrawerTile(
                            icon: Icons.directions_bus_outlined,
                            label: 'Route Catalog',
                            selected: currentTabIndex == 1,
                            onTap: () {
                              Navigator.pop(context);
                              onSelectTab(1);
                            },
                          ),
                          _GlassDrawerTile(
                            icon: Icons.star_outline_rounded,
                            label: 'Favorite Routes',
                            selected: currentTabIndex == 2,
                            onTap: () {
                              Navigator.pop(context);
                              onSelectTab(2);
                            },
                          ),
                          _GlassDrawerTile(
                            icon: Icons.person_outline_rounded,
                            label: 'Profile & Settings',
                            selected: currentTabIndex == 3,
                            onTap: () {
                              Navigator.pop(context);
                              onSelectTab(3);
                            },
                          ),
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 8),
                            child: Divider(height: 1, color: glassDivider),
                          ),
                          SwitchListTile(
                            contentPadding:
                                const EdgeInsets.symmetric(horizontal: 12),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                            secondary: Icon(
                              themeProvider.isDarkMode
                                  ? Icons.dark_mode_rounded
                                  : Icons.light_mode_rounded,
                            ),
                            title: const Text('OLED Dark Theme'),
                            value: themeProvider.isDarkMode,
                            onChanged: themeProvider.toggleTheme,
                          ),
                          SwitchListTile(
                            contentPadding:
                                const EdgeInsets.symmetric(horizontal: 12),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                            secondary:
                                const Icon(Icons.satellite_alt_rounded),
                            title: const Text('Demo GPS Simulator'),
                            subtitle: Text(
                              transit.isSimulatorRunning
                                  ? 'Moving demo buses every 3s'
                                  : 'Simulate live bus movement',
                            ),
                            value: transit.isSimulatorRunning,
                            onChanged: (enabled) {
                              if (enabled) {
                                transit.startSimulator();
                              } else {
                                transit.stopSimulator();
                              }
                            },
                          ),
                          _GlassDrawerTile(
                            icon: Icons.eco_outlined,
                            label: 'About myTransport (SDG 11)',
                            selected: false,
                            onTap: () {
                              Navigator.pop(context);
                              showAboutDialog(
                                context: context,
                                applicationName: 'myTransport',
                                applicationVersion: '1.0.0 (UMT CSM3114)',
                                applicationIcon: Icon(
                                  Icons.directions_bus_filled_rounded,
                                  size: 40,
                                  color: colorScheme.primary,
                                ),
                                children: const [
                                  Text(
                                    'A Mobile App for Tracking Real-Time Public Transport '
                                    'Location and Schedule Supporting SDG 11 (Target 11.2: '
                                    'Sustainable Cities and Communities).\n\n'
                                    'Note: Bus GPS positions and schedules use prototype '
                                    'simulation data rather than an official bus operator feed.',
                                  ),
                                ],
                              );
                            },
                          ),
                        ],
                      ),
                    ),

                    // Bottom Logout action
                    Divider(height: 1, color: glassDivider),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
                      child: Material(
                        type: MaterialType.transparency,
                        child: InkWell(
                          borderRadius: BorderRadius.circular(14),
                          splashColor: colorScheme.error.withValues(alpha: 0.16),
                          onTap: () async {
                            final rootContext =
                                Navigator.of(context, rootNavigator: true)
                                    .context;
                            Navigator.pop(context);
                            await confirmAndSignOut(rootContext);
                          },
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 12,
                            ),
                            decoration: BoxDecoration(
                              color: colorScheme.error.withValues(alpha: 0.10),
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(
                                color:
                                    colorScheme.error.withValues(alpha: 0.25),
                              ),
                            ),
                            child: Row(
                              children: [
                                Icon(
                                  Icons.logout_rounded,
                                  color: colorScheme.error,
                                  size: 21,
                                ),
                                const SizedBox(width: 12),
                                Text(
                                  'Logout',
                                  style: TextStyle(
                                    color: colorScheme.error,
                                    fontWeight: FontWeight.w700,
                                    fontSize: 15,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _GlassDrawerTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _GlassDrawerTile({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final colorScheme = Theme.of(context).colorScheme;

    final activeFill = isDark
        ? Colors.white.withValues(alpha: 0.14)
        : Colors.black.withValues(alpha: 0.08);
    final fg = selected
        ? colorScheme.onSurface
        : colorScheme.onSurface.withValues(alpha: 0.78);

    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          splashColor: Colors.white.withValues(alpha: 0.14),
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              color: selected ? activeFill : Colors.transparent,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Row(
              children: [
                Icon(icon, size: 22, color: fg),
                const SizedBox(width: 14),
                Expanded(
                  child: Text(
                    label,
                    style: TextStyle(
                      fontSize: 14.5,
                      fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                      color: fg,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
