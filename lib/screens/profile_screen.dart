// AI-assisted: Google Antigravity (Gemini), see AI Log #4
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../config/app_config.dart';
import '../providers/auth_provider.dart';
import '../providers/theme_provider.dart';
import '../providers/transit_provider.dart';
import '../theme/app_theme.dart';
import '../utils/formatters.dart';
import '../widgets/confirm_logout_dialog.dart';
import '../widgets/route_badge.dart';
import 'report_form_screen.dart';

/// Screen 10: User Profile & Settings styled in the Dark Editorial (#242424)
/// + Liquid Glass aesthetic with a Commuter Identity hero card, oversized
/// tabular KPI stats, modal display-name editor, grouped settings, and logout.
class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  static const Color _cardDark = Color(0xFF242424);

  Future<void> _openEditNameSheet(BuildContext context, String currentName) {
    final formKey = GlobalKey<FormState>();
    final controller = TextEditingController(text: currentName);
    var hasSubmittedOnce = false;
    var saving = false;

    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: Theme.of(context).brightness == Brightness.dark
          ? const Color(0xFF1A1D22)
          : Theme.of(context).colorScheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (sheetContext) {
        final isDark = Theme.of(sheetContext).brightness == Brightness.dark;
        final colorScheme = Theme.of(sheetContext).colorScheme;

        return StatefulBuilder(
          builder: (sheetContext, setSheetState) {
            Future<void> submit() async {
              if (!formKey.currentState!.validate()) {
                if (!hasSubmittedOnce) {
                  setSheetState(() => hasSubmittedOnce = true);
                }
                return;
              }
              setSheetState(() => saving = true);
              final auth = context.read<AuthProvider>();
              final messenger = ScaffoldMessenger.of(context);
              final ok = await auth.updateFullName(controller.text);
              if (!mounted) return;
              if (sheetContext.mounted) {
                Navigator.of(sheetContext).pop();
              }
              messenger.showSnackBar(
                SnackBar(
                  content: Text(
                    ok
                        ? 'Profile name updated.'
                        : (auth.errorMessage ??
                            'Could not update profile name.'),
                  ),
                ),
              );
            }

            return Padding(
              padding: EdgeInsets.fromLTRB(
                20,
                4,
                20,
                MediaQuery.of(sheetContext).viewInsets.bottom + 24,
              ),
              child: Form(
                key: formKey,
                autovalidateMode: hasSubmittedOnce
                    ? AutovalidateMode.onUserInteraction
                    : AutovalidateMode.disabled,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      'Edit Display Name',
                      style: Theme.of(sheetContext)
                          .textTheme
                          .titleLarge
                          ?.copyWith(fontWeight: FontWeight.w800),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'This name appears on your commuter pass and CrowdSync reports.',
                      style: Theme.of(sheetContext)
                          .textTheme
                          .bodySmall
                          ?.copyWith(color: colorScheme.onSurfaceVariant),
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: controller,
                      autofocus: true,
                      textCapitalization: TextCapitalization.words,
                      validator: AppValidators.validateName,
                      decoration: const InputDecoration(
                        labelText: 'Display Name',
                        prefixIcon: Icon(Icons.badge_outlined),
                      ),
                    ),
                    const SizedBox(height: 16),
                    FilledButton.icon(
                      style: FilledButton.styleFrom(
                        minimumSize: const Size.fromHeight(52),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(999),
                        ),
                      ),
                      onPressed: saving ? null : submit,
                      icon: saving
                          ? SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2.2,
                                color: isDark ? AppTheme.obsidian : Colors.white,
                              ),
                            )
                          : const Icon(Icons.check_rounded, size: 18),
                      label: Text(saving ? 'Saving...' : 'Save Name'),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    ).whenComplete(controller.dispose);
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final themeProvider = context.watch<ThemeProvider>();
    final transit = context.watch<TransitProvider>();
    final user = auth.currentUser;
    final colorScheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final cardColor = isDark ? _cardDark : colorScheme.surfaceContainerLow;
    final specularBorder = isDark
        ? Colors.white.withValues(alpha: 0.08)
        : colorScheme.outlineVariant.withValues(alpha: 0.6);
    final dividerColor = isDark
        ? Colors.white.withValues(alpha: 0.07)
        : colorScheme.outlineVariant.withValues(alpha: 0.5);

    final myReports =
        user != null ? transit.getReportsByUser(user.userId) : const [];
    final displayName = user?.fullName.trim().isNotEmpty == true
        ? user!.fullName.trim()
        : 'Commuter';
    final initial = displayName[0].toUpperCase();
    final roleLabel = (user?.role ?? 'passenger');
    final roleDisplay =
        roleLabel[0].toUpperCase() + roleLabel.substring(1).toLowerCase();

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 116),
      children: [
        // 1. Commuter Identity Hero Card
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(24),
            gradient: isDark
                ? const LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      Color(0xFF282C32),
                      Color(0xFF1A1D22),
                    ],
                  )
                : LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      colorScheme.surfaceContainerLow,
                      colorScheme.surfaceContainer,
                    ],
                  ),
            border: Border.all(color: specularBorder, width: 1.0),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  // Rounded-square monogram emblem
                  Container(
                    width: 56,
                    height: 56,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(16),
                      gradient: const LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [
                          AppTheme.liveEmerald,
                          Color(0xFF059669),
                        ],
                      ),
                      boxShadow: isDark
                          ? [
                              BoxShadow(
                                color: AppTheme.liveEmerald
                                    .withValues(alpha: 0.25),
                                blurRadius: 16,
                                offset: const Offset(0, 6),
                              ),
                            ]
                          : null,
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      initial,
                      style: const TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.w800,
                        color: AppTheme.obsidian,
                      ),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          displayName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context)
                              .textTheme
                              .titleLarge
                              ?.copyWith(
                                fontWeight: FontWeight.w800,
                                letterSpacing: -0.4,
                              ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          user?.email ?? '',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context)
                              .textTheme
                              .bodySmall
                              ?.copyWith(
                                color: colorScheme.onSurfaceVariant,
                                fontSize: 13,
                              ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  // Compact Edit Name button
                  Material(
                    color: isDark
                        ? Colors.white.withValues(alpha: 0.08)
                        : colorScheme.surfaceContainerHighest,
                    borderRadius: BorderRadius.circular(12),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(12),
                      onTap: () {
                        HapticFeedback.selectionClick();
                        _openEditNameSheet(context, displayName);
                      },
                      child: Padding(
                        padding: const EdgeInsets.all(10),
                        child: Icon(
                          Icons.edit_outlined,
                          size: 18,
                          color: colorScheme.onSurface,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              // Status & Role pills
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  _IdentityPill(
                    dotColor: auth.isFirebaseConnected
                        ? AppTheme.liveEmerald
                        : AppTheme.warnAmber,
                    label: auth.isFirebaseConnected
                        ? 'Firebase Live'
                        : 'Offline Demo',
                  ),
                  _IdentityPill(
                    icon: Icons.verified_user_outlined,
                    label: roleDisplay,
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),

        // 2. Editorial KPI Stats Row
        Row(
          children: [
            Expanded(
              child: _EditorialKpiCard(
                value: '${auth.favoriteRouteIds.length}',
                label: 'Saved Routes',
                icon: Icons.star_rounded,
                iconTint: AppTheme.warnAmber,
                cardColor: cardColor,
                borderColor: specularBorder,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _EditorialKpiCard(
                value: '${myReports.length}',
                label: 'My Reports',
                icon: Icons.campaign_rounded,
                iconTint: AppTheme.liveEmerald,
                cardColor: cardColor,
                borderColor: specularBorder,
              ),
            ),
          ],
        ),
        const SizedBox(height: 24),

        // 3. Appearance & Preferences Group
        const _SectionLabel(label: 'PREFERENCES'),
        const SizedBox(height: 8),
        _EditorialGroupCard(
          cardColor: cardColor,
          borderColor: specularBorder,
          children: [
            _EditorialSwitchRow(
              icon: themeProvider.isDarkMode
                  ? Icons.dark_mode_rounded
                  : Icons.light_mode_rounded,
              iconColor: const Color(0xFF818CF8),
              title: 'OLED Dark Theme',
              subtitle: 'High-contrast dark map & interface',
              value: themeProvider.isDarkMode,
              onChanged: themeProvider.toggleTheme,
            ),
          ],
        ),
        const SizedBox(height: 20),

        // 4. Demo & Prototype Controls Group
        const _SectionLabel(label: 'PROTOTYPE & MAP'),
        const SizedBox(height: 8),
        _EditorialGroupCard(
          cardColor: cardColor,
          borderColor: specularBorder,
          children: [
            _EditorialSwitchRow(
              icon: Icons.satellite_alt_rounded,
              iconColor: AppTheme.liveEmerald,
              title: 'GPS Bus Simulator',
              subtitle: 'Move demo buses along Kuala Terengganu routes',
              value: transit.isSimulatorRunning,
              onChanged: (enabled) {
                if (enabled) {
                  transit.startSimulator();
                } else {
                  transit.stopSimulator();
                }
              },
            ),
            Divider(height: 1, indent: 64, color: dividerColor),
            _EditorialSwitchRow(
              icon: Icons.map_outlined,
              iconColor: const Color(0xFF38BDF8),
              title: 'Use Google Maps',
              subtitle: AppConfig.hasGoogleMapsApiKey && !kIsWeb
                  ? 'Switch between Google Maps and OpenStreetMap'
                  : 'OpenStreetMap active (no Android Maps key)',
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

        // 5. Recent CrowdSync Reports (Editorial Cards)
        if (myReports.isNotEmpty) ...[
          const SizedBox(height: 24),
          const _SectionLabel(label: 'RECENT CROWDSYNC REPORTS'),
          const SizedBox(height: 8),
          _EditorialGroupCard(
            cardColor: cardColor,
            borderColor: specularBorder,
            children: [
              for (var i = 0; i < myReports.take(5).length; i++) ...[
                if (i > 0) Divider(height: 1, indent: 68, color: dividerColor),
                Builder(
                  builder: (context) {
                    final report = myReports[i];
                    final routeNumber =
                        transit.getRouteById(report.routeId)?.routeNumber ??
                            report.routeId;
                    return InkWell(
                      onTap: () {
                        Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => ReportFormScreen(
                              initialRouteId: report.routeId,
                            ),
                          ),
                        );
                      },
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 13,
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            RouteBadge(routeNumber: routeNumber),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Expanded(
                                        child: Text(
                                          '${report.issueType} • ${report.occupancyLevel}',
                                          style: const TextStyle(
                                            fontWeight: FontWeight.w700,
                                            fontSize: 14,
                                          ),
                                        ),
                                      ),
                                      Text(
                                        Formatters.timeAgo(report.timestamp),
                                        style: Theme.of(context)
                                            .textTheme
                                            .labelSmall
                                            ?.copyWith(
                                              color:
                                                  colorScheme.onSurfaceVariant,
                                            ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 3),
                                  Text(
                                    report.description,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: Theme.of(context)
                                        .textTheme
                                        .bodySmall
                                        ?.copyWith(
                                          color: colorScheme.onSurfaceVariant,
                                          height: 1.35,
                                        ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 6),
                            Icon(
                              Icons.chevron_right_rounded,
                              size: 18,
                              color: colorScheme.onSurfaceVariant,
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ],
            ],
          ),
        ],

        const SizedBox(height: 24),

        // 6. Tinted Pill Logout CTA
        Material(
          color: colorScheme.error.withValues(alpha: isDark ? 0.12 : 0.08),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(999),
            side: BorderSide(
              color: colorScheme.error.withValues(alpha: 0.35),
              width: 1.0,
            ),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            key: const ValueKey('profile_logout_button'),
            onTap: () {
              HapticFeedback.lightImpact();
              confirmAndSignOut(context);
            },
            child: SizedBox(
              height: 54,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.logout_rounded,
                    size: 19,
                    color: colorScheme.error,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    'Logout',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: colorScheme.error,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _IdentityPill extends StatelessWidget {
  final Color? dotColor;
  final IconData? icon;
  final String label;

  const _IdentityPill({
    this.dotColor,
    this.icon,
    required this.label,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final colorScheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
      decoration: BoxDecoration(
        color: isDark
            ? Colors.white.withValues(alpha: 0.07)
            : colorScheme.surface.withValues(alpha: 0.8),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(
          color: isDark
              ? Colors.white.withValues(alpha: 0.12)
              : colorScheme.outlineVariant.withValues(alpha: 0.6),
          width: 1.0,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (dotColor != null) ...[
            Container(
              width: 7,
              height: 7,
              decoration: BoxDecoration(
                color: dotColor,
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: 7),
          ] else if (icon != null) ...[
            Icon(icon, size: 13, color: colorScheme.onSurfaceVariant),
            const SizedBox(width: 6),
          ],
          Text(
            label,
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  fontWeight: FontWeight.w600,
                  color: colorScheme.onSurface,
                ),
          ),
        ],
      ),
    );
  }
}

class _EditorialKpiCard extends StatelessWidget {
  final String value;
  final String label;
  final IconData icon;
  final Color iconTint;
  final Color cardColor;
  final Color borderColor;

  const _EditorialKpiCard({
    required this.value,
    required this.label,
    required this.icon,
    required this.iconTint,
    required this.cardColor,
    required this.borderColor,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: borderColor, width: 1.0),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                value,
                style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                      fontSize: 32,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -1.0,
                      height: 1.05,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
              ),
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: iconTint.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(10),
                ),
                alignment: Alignment.center,
                child: Icon(icon, size: 18, color: iconTint),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.labelMedium?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                  fontWeight: FontWeight.w600,
                ),
          ),
        ],
      ),
    );
  }
}

class _EditorialGroupCard extends StatelessWidget {
  final Color cardColor;
  final Color borderColor;
  final List<Widget> children;

  const _EditorialGroupCard({
    required this.cardColor,
    required this.borderColor,
    required this.children,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: cardColor,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(color: borderColor, width: 1.0),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: children,
      ),
    );
  }
}

class _EditorialSwitchRow extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final String title;
  final String subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;

  const _EditorialSwitchRow({
    required this.icon,
    required this.iconColor,
    required this.title,
    required this.subtitle,
    required this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return InkWell(
      onTap: () {
        HapticFeedback.selectionClick();
        onChanged(!value);
      },
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
        child: Row(
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: iconColor.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(10),
              ),
              alignment: Alignment.center,
              child: Icon(icon, size: 19, color: iconColor),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontWeight: FontWeight.w600,
                      fontSize: 14.5,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                        ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Switch(
              value: value,
              onChanged: (next) {
                HapticFeedback.selectionClick();
                onChanged(next);
              },
            ),
          ],
        ),
      ),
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
              letterSpacing: 1.1,
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
      ),
    );
  }
}
