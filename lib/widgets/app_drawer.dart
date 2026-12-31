import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../providers/auth_provider.dart';
import '../providers/theme_provider.dart';
import '../providers/transit_provider.dart';
import 'confirm_logout_dialog.dart';

/// Shared Navigation Drawer harmonized with the OLED Dark visual system.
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

    return Drawer(
      child: SafeArea(
        child: Column(
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.fromLTRB(20, 22, 20, 18),
              decoration: BoxDecoration(
                color: colorScheme.surfaceContainerHigh,
                border: Border(
                  bottom: BorderSide(color: colorScheme.outlineVariant),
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
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    user?.email ?? '',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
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
                      color: colorScheme.surfaceContainerLow,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: colorScheme.outlineVariant),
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
                          style:
                              Theme.of(context).textTheme.labelSmall?.copyWith(
                                    fontWeight: FontWeight.w700,
                                  ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.symmetric(vertical: 8),
                children: [
                  ListTile(
                    leading: const Icon(Icons.explore_outlined),
                    title: const Text('Home Map'),
                    selected: currentTabIndex == 0,
                    onTap: () {
                      Navigator.pop(context);
                      onSelectTab(0);
                    },
                  ),
                  ListTile(
                    leading: const Icon(Icons.directions_bus_outlined),
                    title: const Text('Route Catalog'),
                    selected: currentTabIndex == 1,
                    onTap: () {
                      Navigator.pop(context);
                      onSelectTab(1);
                    },
                  ),
                  ListTile(
                    leading: const Icon(Icons.star_outline_rounded),
                    title: const Text('Favorite Routes'),
                    selected: currentTabIndex == 2,
                    onTap: () {
                      Navigator.pop(context);
                      onSelectTab(2);
                    },
                  ),
                  ListTile(
                    leading: const Icon(Icons.person_outline_rounded),
                    title: const Text('Profile & Settings'),
                    selected: currentTabIndex == 3,
                    onTap: () {
                      Navigator.pop(context);
                      onSelectTab(3);
                    },
                  ),
                  Divider(color: colorScheme.outlineVariant),
                  SwitchListTile(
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
                    secondary: const Icon(Icons.satellite_alt_rounded),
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
                  ListTile(
                    leading: const Icon(Icons.skip_next_rounded),
                    title: const Text('Step Simulated Bus Once'),
                    subtitle: const Text('Advance demo buses one stop segment'),
                    onTap: () {
                      final messenger = ScaffoldMessenger.of(context);
                      Navigator.pop(context);
                      transit.stepSimulatorOnce(stepFraction: 0.12);
                      messenger.showSnackBar(
                        const SnackBar(
                          duration: Duration(seconds: 2),
                          content: Text(
                            'Advanced simulated buses along their routes.',
                          ),
                        ),
                      );
                    },
                  ),
                  ListTile(
                    leading: const Icon(Icons.eco_outlined),
                    title: const Text('About myTransport (SDG 11)'),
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
            Divider(height: 1, color: colorScheme.outlineVariant),
            ListTile(
              leading: Icon(Icons.logout_rounded, color: colorScheme.error),
              title: Text(
                'Logout',
                style: TextStyle(
                  color: colorScheme.error,
                  fontWeight: FontWeight.w700,
                ),
              ),
              onTap: () async {
                final rootContext =
                    Navigator.of(context, rootNavigator: true).context;
                Navigator.pop(context);
                await confirmAndSignOut(rootContext);
              },
            ),
          ],
        ),
      ),
    );
  }
}
