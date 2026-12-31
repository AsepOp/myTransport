import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../config/app_config.dart';
import '../providers/auth_provider.dart';
import '../providers/theme_provider.dart';
import '../providers/transit_provider.dart';
import '../theme/app_theme.dart';
import '../utils/formatters.dart';
import '../widgets/confirm_logout_dialog.dart';
import 'report_form_screen.dart';

/// Screen 10: User Profile & Settings in sleek grouped OLED dark sheets
/// with validated name edit, Dark/Light toggle, activity summary, demo tools, and logout.
class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  String? _seededUserId;
  bool _hasSubmittedOnce = false;

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _saveName() async {
    if (!_formKey.currentState!.validate()) {
      if (!_hasSubmittedOnce) setState(() => _hasSubmittedOnce = true);
      return;
    }
    final auth = context.read<AuthProvider>();
    final ok = await auth.updateFullName(_nameController.text);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          ok
              ? 'Profile name updated.'
              : (auth.errorMessage ?? 'Could not update profile name.'),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final themeProvider = context.watch<ThemeProvider>();
    final transit = context.watch<TransitProvider>();
    final user = auth.currentUser;
    final colorScheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    if (user != null && _seededUserId != user.userId) {
      _seededUserId = user.userId;
      _nameController.text = user.fullName;
    }

    final myReports =
        user != null ? transit.getReportsByUser(user.userId) : const [];

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
      children: [
        // User Profile Header
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: colorScheme.surfaceContainerLow,
            borderRadius: BorderRadius.circular(20),
          ),
          child: Row(
            children: [
              CircleAvatar(
                radius: 28,
                backgroundColor: colorScheme.primary,
                foregroundColor: colorScheme.onPrimary,
                child: Text(
                  (user?.fullName.isNotEmpty ?? false)
                      ? user!.fullName[0].toUpperCase()
                      : 'U',
                  style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      user?.fullName ?? 'Commuter',
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                            fontWeight: FontWeight.w800,
                            letterSpacing: -0.3,
                          ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      user?.email ?? '',
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                            color: colorScheme.onSurfaceVariant,
                          ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),

        // Account Form
        _SectionLabel(label: 'ACCOUNT'),
        const SizedBox(height: 8),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: colorScheme.surfaceContainerLow,
            borderRadius: BorderRadius.circular(20),
          ),
          child: Form(
            key: _formKey,
            autovalidateMode: _hasSubmittedOnce
                ? AutovalidateMode.onUserInteraction
                : AutovalidateMode.disabled,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextFormField(
                  controller: _nameController,
                  textCapitalization: TextCapitalization.words,
                  validator: AppValidators.validateName,
                  decoration: const InputDecoration(
                    labelText: 'Display Name',
                    prefixIcon: Icon(Icons.badge_outlined),
                  ),
                ),
                const SizedBox(height: 12),
                FilledButton.icon(
                  onPressed: auth.isLoading ? null : _saveName,
                  icon: auth.isLoading
                      ? SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2.2,
                            color: isDark ? AppTheme.obsidian : Colors.white,
                          ),
                        )
                      : const Icon(Icons.check_rounded, size: 18),
                  label: Text(auth.isLoading ? 'Saving...' : 'Update Name'),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 20),

        // Appearance
        _SectionLabel(label: 'APPEARANCE'),
        const SizedBox(height: 8),
        Card(
          clipBehavior: Clip.antiAlias,
          child: SwitchListTile(
            secondary: Icon(
              themeProvider.isDarkMode
                  ? Icons.dark_mode_rounded
                  : Icons.light_mode_rounded,
            ),
            title: const Text(
              'OLED Dark Theme',
              style: TextStyle(fontWeight: FontWeight.w600),
            ),
            subtitle: const Text('High-contrast dark map & interface'),
            value: themeProvider.isDarkMode,
            onChanged: themeProvider.toggleTheme,
          ),
        ),
        const SizedBox(height: 20),

        // Activity Summary
        _SectionLabel(label: 'MY ACTIVITY'),
        const SizedBox(height: 8),
        Card(
          clipBehavior: Clip.antiAlias,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: _StatTile(
                      label: 'Saved Routes',
                      value: '${auth.favoriteRouteIds.length}',
                      icon: Icons.star_rounded,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _StatTile(
                      label: 'My Reports',
                      value: '${myReports.length}',
                      icon: Icons.campaign_rounded,
                    ),
                  ),
                ],
              ),
              if (myReports.isNotEmpty) ...[
                const SizedBox(height: 14),
                Divider(height: 1, color: colorScheme.outlineVariant),
                for (var i = 0; i < myReports.take(5).length; i++) ...[
                  if (i > 0)
                    Divider(height: 1, color: colorScheme.outlineVariant),
                  Builder(
                    builder: (context) {
                      final report = myReports[i];
                      return ListTile(
                        contentPadding: EdgeInsets.zero,
                        title: Text(
                          '${transit.getRouteById(report.routeId)?.routeNumber ?? report.routeId} • ${report.issueType} (${report.occupancyLevel})',
                          style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 14,
                          ),
                        ),
                        subtitle: Text(
                          '${report.description} (${Formatters.timeAgo(report.timestamp)})',
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(color: colorScheme.onSurfaceVariant),
                        ),
                        trailing: IconButton(
                          tooltip: 'Open report screen',
                          icon: const Icon(Icons.open_in_new_rounded, size: 18),
                          onPressed: () {
                            Navigator.of(context).push(
                              MaterialPageRoute<void>(
                                builder: (_) => ReportFormScreen(
                                  initialRouteId: report.routeId,
                                ),
                              ),
                            );
                          },
                        ),
                      );
                    },
                  ),
                ],
              ],
            ],
          ),
        ),
        ),
        const SizedBox(height: 20),

        // Grouped Demo & Prototype Controls
        Card(
          clipBehavior: Clip.antiAlias,
          child: Theme(
            data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
            child: ExpansionTile(
              leading: const Icon(Icons.tune_rounded),
              title: const Text(
                'Demo & Prototype Controls',
                style: TextStyle(fontWeight: FontWeight.w600),
              ),
              subtitle: Text(
                auth.isFirebaseConnected
                    ? 'Firebase connected • Role: ${user?.role ?? 'passenger'}'
                    : 'Offline demo mode • Role: ${user?.role ?? 'passenger'}',
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                    ),
              ),
              children: [
                Divider(height: 1, color: colorScheme.outlineVariant),
                SwitchListTile(
                  secondary: const Icon(Icons.satellite_alt_rounded),
                  title: const Text('GPS Bus Simulator'),
                  subtitle: const Text('Move demo buses along routes'),
                  value: transit.isSimulatorRunning,
                  onChanged: (enabled) {
                    if (enabled) {
                      transit.startSimulator();
                    } else {
                      transit.stopSimulator();
                    }
                  },
                ),
                Divider(height: 1, color: colorScheme.outlineVariant),
                ListTile(
                  leading: const Icon(Icons.skip_next_rounded),
                  title: const Text('Step Simulated Bus Once'),
                  onTap: () {
                    transit.stepSimulatorOnce(stepFraction: 0.12);
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        duration: Duration(seconds: 2),
                        content: Text(
                          'Advanced simulated buses along their routes.',
                        ),
                      ),
                    );
                  },
                ),
                Divider(height: 1, color: colorScheme.outlineVariant),
                SwitchListTile(
                  secondary: const Icon(Icons.map_outlined),
                  title: const Text('Use Google Maps'),
                  subtitle: Text(
                    AppConfig.hasGoogleMapsApiKey && !kIsWeb
                        ? 'Switch between Google Maps and OpenStreetMap'
                        : 'OpenStreetMap active (Google Maps requires an Android API key)',
                  ),
                  value: transit.useGoogleMaps &&
                      AppConfig.hasGoogleMapsApiKey &&
                      !kIsWeb,
                  onChanged: (enabled) {
                    if (enabled && (!AppConfig.hasGoogleMapsApiKey || kIsWeb)) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text(
                            'Google Maps is unavailable on this platform without an API key.',
                          ),
                        ),
                      );
                      return;
                    }
                    transit.toggleMapRenderer(enabled);
                  },
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 20),

        // Logout Button
        OutlinedButton.icon(
          key: const ValueKey('profile_logout_button'),
          style: OutlinedButton.styleFrom(
            minimumSize: const Size.fromHeight(50),
            foregroundColor: colorScheme.error,
            side: BorderSide(color: colorScheme.error.withValues(alpha: 0.65)),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
            ),
          ),
          onPressed: () => confirmAndSignOut(context),
          icon: const Icon(Icons.logout_rounded, size: 19),
          label: const Text('Logout'),
        ),
      ],
    );
  }
}

class _SectionLabel extends StatelessWidget {
  final String label;

  const _SectionLabel({required this.label});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 4),
      child: Text(
        label,
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
              fontWeight: FontWeight.w700,
              letterSpacing: 1.0,
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
      ),
    );
  }
}

class _StatTile extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;

  const _StatTile({
    required this.label,
    required this.value,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainerHigh,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          Icon(icon, color: colorScheme.primary, size: 22),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  value,
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w800,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                ),
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                      ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
