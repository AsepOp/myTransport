import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../config/app_config.dart';
import '../models/incident_report.dart';
import '../providers/auth_provider.dart';
import '../providers/transit_provider.dart';
import '../theme/app_theme.dart';
import '../utils/formatters.dart';
import '../widgets/occupancy_badge.dart';

/// Screen 8: Validated passenger incident & CrowdSync occupancy reporting form,
/// plus a hairline-divided ListView of recent reports with owner-only edit & delete CRUD.
class ReportFormScreen extends StatefulWidget {
  final String initialRouteId;

  const ReportFormScreen({super.key, required this.initialRouteId});

  @override
  State<ReportFormScreen> createState() => _ReportFormScreenState();
}

class _ReportFormScreenState extends State<ReportFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _scrollController = ScrollController();
  final _descriptionController = TextEditingController();

  late String _selectedRouteId;
  String _selectedIssueType = IssueTypes.delay;
  String _selectedOccupancy = OccupancyLevels.moderate;
  IncidentReport? _editingReport;
  bool _hasSubmittedOnce = false;

  @override
  void initState() {
    super.initState();
    _selectedRouteId = widget.initialRouteId;
  }

  @override
  void dispose() {
    _scrollController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  void _startEditing(IncidentReport report) {
    setState(() {
      _editingReport = report;
      _selectedRouteId = report.routeId;
      _selectedIssueType = report.issueType;
      _selectedOccupancy = report.occupancyLevel;
      _descriptionController.text = report.description;
      _hasSubmittedOnce = false;
    });
    if (_scrollController.hasClients) {
      _scrollController.animateTo(
        0,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOutCubic,
      );
    }
  }

  void _cancelEditing() {
    setState(() {
      _editingReport = null;
      _hasSubmittedOnce = false;
      _descriptionController.clear();
    });
  }

  Future<void> _submitForm() async {
    if (!_formKey.currentState!.validate()) {
      if (!_hasSubmittedOnce) setState(() => _hasSubmittedOnce = true);
      return;
    }

    final auth = context.read<AuthProvider>();
    final transit = context.read<TransitProvider>();
    final user = auth.currentUser;
    if (user == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please sign in to submit a report.')),
      );
      return;
    }

    bool ok;
    if (_editingReport != null) {
      ok = await transit.updateIncidentReport(
        reportId: _editingReport!.reportId,
        issueType: _selectedIssueType,
        occupancyLevel: _selectedOccupancy,
        description: _descriptionController.text,
      );
    } else {
      ok = await transit.submitIncidentReport(
        userId: user.userId,
        reporterName: user.fullName,
        routeId: _selectedRouteId,
        issueType: _selectedIssueType,
        occupancyLevel: _selectedOccupancy,
        description: _descriptionController.text,
      );
    }

    if (!mounted) return;
    if (ok) {
      final wasEdit = _editingReport != null;
      _cancelEditing();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            wasEdit
                ? 'Report updated and synced.'
                : 'CrowdSync report submitted! Thank you for helping commuters.',
          ),
        ),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(transit.lastError ?? 'Failed to save report.'),
          backgroundColor: Theme.of(context).colorScheme.error,
        ),
      );
    }
  }

  Future<void> _confirmDelete(IncidentReport report) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Report?'),
        content: const Text(
          'Delete this report permanently? Other commuters will no longer see it.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              minimumSize: const Size(0, 42),
              backgroundColor: Theme.of(ctx).colorScheme.error,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;
    final ok = await context
        .read<TransitProvider>()
        .deleteIncidentReport(report.reportId);

    if (!mounted) return;
    if (_editingReport?.reportId == report.reportId) {
      _cancelEditing();
    }
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          ok
              ? 'Report deleted.'
              : 'Could not delete report. You can only delete your own reports.',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final transit = context.watch<TransitProvider>();
    final auth = context.watch<AuthProvider>();
    final routes = transit.routes;
    final colorScheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    if (routes.isNotEmpty &&
        !routes.any((r) => r.routeId == _selectedRouteId)) {
      _selectedRouteId = routes.first.routeId;
    }

    final routeReports = transit.getReportsForRoute(_selectedRouteId);
    final summary = transit.getCrowdSyncForRoute(_selectedRouteId);
    final selectedRoute = transit.getRouteById(_selectedRouteId);
    final distanceKm = selectedRoute != null
        ? transit.getUserDistanceToRouteKm(selectedRoute)
        : null;
    final withinProximity = selectedRoute == null ||
        transit.isUserWithinRouteProximity(selectedRoute);
    final cooldownSecs = (_editingReport == null && auth.currentUser != null)
        ? transit.remainingCooldownSeconds(
            userId: auth.currentUser!.userId,
            routeId: _selectedRouteId,
          )
        : 0;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          _editingReport != null ? 'Edit Report' : 'Report Incident',
          style: const TextStyle(fontWeight: FontWeight.w800),
        ),
      ),
      body: ListView(
        controller: _scrollController,
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 28),
        children: [
          Container(
            padding: const EdgeInsets.all(18),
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
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        _editingReport != null
                            ? 'Update Your Report'
                            : 'CrowdSync Live Update',
                        style: Theme.of(context).textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w800,
                              letterSpacing: -0.2,
                            ),
                      ),
                      if (_editingReport != null)
                        TextButton(
                          onPressed: _cancelEditing,
                          child: const Text('Cancel Edit'),
                        ),
                    ],
                  ),
                  const SizedBox(height: 14),

                  // Route Dropdown
                  DropdownButtonFormField<String>(
                    key: ValueKey(_selectedRouteId),
                    initialValue: _selectedRouteId,
                    isExpanded: true,
                    itemHeight: null,
                    decoration: const InputDecoration(
                      labelText: 'Select Route',
                      prefixIcon: Icon(Icons.directions_bus_outlined),
                    ),
                    selectedItemBuilder: (context) => [
                      for (final r in routes)
                        Align(
                          alignment: Alignment.centerLeft,
                          child: Text(
                            '${r.routeNumber} • ${r.originName} → ${r.destinationName}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                    ],
                    items: [
                      for (final r in routes)
                        DropdownMenuItem(
                          value: r.routeId,
                          child: Padding(
                            padding: const EdgeInsets.symmetric(vertical: 8),
                            child: Text(
                              '${r.routeNumber} • ${r.originName} → ${r.destinationName}',
                              style: const TextStyle(fontSize: 14, height: 1.3),
                            ),
                          ),
                        ),
                    ],
                    onChanged: _editingReport != null
                        ? null
                        : (val) {
                            if (val != null) {
                              setState(() => _selectedRouteId = val);
                            }
                          },
                  ),
                  const SizedBox(height: 12),

                  // Anti-Spoofing GPS Proximity & Cooldown Indicator
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 9,
                    ),
                    decoration: BoxDecoration(
                      color: !withinProximity
                          ? colorScheme.errorContainer
                          : colorScheme.surfaceContainerHigh,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: !withinProximity
                            ? colorScheme.error.withValues(alpha: 0.45)
                            : colorScheme.outlineVariant,
                      ),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          !withinProximity
                              ? Icons.location_off_rounded
                              : (transit.isLiveUserGps
                                  ? Icons.verified_user_outlined
                                  : Icons.my_location_rounded),
                          size: 17,
                          color: !withinProximity
                              ? colorScheme.onErrorContainer
                              : (transit.isLiveUserGps
                                  ? colorScheme.primary
                                  : colorScheme.onSurfaceVariant),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            !withinProximity
                                ? 'Out of range (${distanceKm?.toStringAsFixed(1)} km away • max ${AppConfig.proximityRadiusKm.toStringAsFixed(1)} km)'
                                : (transit.isLiveUserGps
                                    ? 'GPS proximity verified (${distanceKm?.toStringAsFixed(1)} km from route)'
                                    : 'GPS fallback active (UMT Campus) • tap Refresh to verify'),
                            style: Theme.of(context)
                                .textTheme
                                .labelSmall
                                ?.copyWith(
                                  color: !withinProximity
                                      ? colorScheme.onErrorContainer
                                      : colorScheme.onSurfaceVariant,
                                  fontWeight: FontWeight.w600,
                                ),
                          ),
                        ),
                        InkWell(
                          onTap: () => transit.refreshUserLocation(),
                          borderRadius: BorderRadius.circular(8),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 4,
                            ),
                            child: Text(
                              'Refresh',
                              style: Theme.of(context)
                                  .textTheme
                                  .labelSmall
                                  ?.copyWith(
                                    color: !withinProximity
                                        ? colorScheme.onErrorContainer
                                        : colorScheme.primary,
                                    fontWeight: FontWeight.w700,
                                  ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (cooldownSecs > 0) ...[
                    const SizedBox(height: 8),
                    Text(
                      'Cooldown active (~${(cooldownSecs / 60).ceil()} min left) — you can edit your recent report below.',
                      style: Theme.of(context).textTheme.labelSmall?.copyWith(
                            color: colorScheme.secondary,
                            fontWeight: FontWeight.w600,
                          ),
                    ),
                  ],
                  const SizedBox(height: 16),

                  // Issue Type Selector
                  Text(
                    'ISSUE TYPE',
                    style: Theme.of(context).textTheme.labelSmall?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.9,
                        ),
                  ),
                  const SizedBox(height: 8),
                  SegmentedButton<String>(
                    showSelectedIcon: false,
                    style: SegmentedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(horizontal: 6),
                      textStyle: const TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    segments: const [
                      ButtonSegment(
                        value: IssueTypes.delay,
                        label: Text('Delay', maxLines: 1, softWrap: false),
                      ),
                      ButtonSegment(
                        value: IssueTypes.crowd,
                        label: Text('Crowd', maxLines: 1, softWrap: false),
                      ),
                      ButtonSegment(
                        value: IssueTypes.breakdown,
                        label: Text('Breakdown', maxLines: 1, softWrap: false),
                      ),
                    ],
                    selected: {_selectedIssueType},
                    onSelectionChanged: (values) {
                      setState(() => _selectedIssueType = values.first);
                    },
                  ),
                  const SizedBox(height: 16),

                  // One-Tap CrowdSync Occupancy Selector
                  Text(
                    'BUS OCCUPANCY',
                    style: Theme.of(context).textTheme.labelSmall?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.9,
                        ),
                  ),
                  const SizedBox(height: 8),
                  SegmentedButton<String>(
                    showSelectedIcon: false,
                    style: SegmentedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(horizontal: 6),
                      textStyle: const TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    segments: const [
                      ButtonSegment(
                        value: OccupancyLevels.low,
                        label: Text('Low', maxLines: 1, softWrap: false),
                      ),
                      ButtonSegment(
                        value: OccupancyLevels.moderate,
                        label: Text('Moderate', maxLines: 1, softWrap: false),
                      ),
                      ButtonSegment(
                        value: OccupancyLevels.full,
                        label: Text('Full', maxLines: 1, softWrap: false),
                      ),
                    ],
                    selected: {_selectedOccupancy},
                    onSelectionChanged: (values) {
                      setState(() => _selectedOccupancy = values.first);
                    },
                  ),
                  const SizedBox(height: 16),

                  // Validated Description Input
                  TextFormField(
                    controller: _descriptionController,
                    maxLines: 3,
                    maxLength: 300,
                    validator: AppValidators.validateReportDescription,
                    decoration: const InputDecoration(
                      labelText: 'Description',
                      hintText:
                          'Describe traffic delay, crowding at stop, or bus condition...',
                      alignLabelWithHint: true,
                    ),
                  ),
                  const SizedBox(height: 12),

                  FilledButton.icon(
                    onPressed: transit.isSubmitting ? null : _submitForm,
                    icon: transit.isSubmitting
                        ? SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2.2,
                              color: isDark ? AppTheme.obsidian : Colors.white,
                            ),
                          )
                        : Icon(
                            _editingReport != null
                                ? Icons.save_rounded
                                : Icons.send_rounded,
                            size: 18,
                          ),
                    label: Text(
                      transit.isSubmitting
                          ? 'Saving...'
                          : (_editingReport != null
                              ? 'Save Changes'
                              : 'Submit Report'),
                    ),
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 22),

          // Live CrowdSync Summary Header
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'RECENT REPORTS (${routeReports.length})',
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.9,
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
          const SizedBox(height: 10),

          if (routeReports.isEmpty)
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: colorScheme.surfaceContainerLow,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                'No reports for this route yet. Submit the first update above!',
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                    ),
              ),
            )
          else
            Material(
              color: colorScheme.surfaceContainerLow,
              borderRadius: BorderRadius.circular(20),
              clipBehavior: Clip.antiAlias,
              child: ListView.separated(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: routeReports.length,
                separatorBuilder: (_, _) => Divider(
                  height: 1,
                  indent: 16,
                  endIndent: 16,
                  color: colorScheme.outlineVariant,
                ),
                itemBuilder: (context, index) {
                  final report = routeReports[index];
                  final isOwner = auth.currentUser?.userId == report.userId;
                  final isExpired = report.isExpiredAt(DateTime.now());

                  return ListTile(
                    contentPadding: const EdgeInsets.fromLTRB(16, 10, 10, 10),
                    title: Row(
                      children: [
                        Text(
                          report.issueType,
                          style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 15,
                          ),
                        ),
                        const SizedBox(width: 8),
                        OccupancyBadge(
                          status: report.occupancyLevel,
                          compact: true,
                        ),
                      ],
                    ),
                    subtitle: Padding(
                      padding: const EdgeInsets.only(top: 6),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            report.description,
                            style: TextStyle(color: colorScheme.onSurface),
                          ),
                          const SizedBox(height: 5),
                          Text(
                            '${report.reporterName} • ${Formatters.timeAgo(report.timestamp)}'
                            '${isExpired ? ' • Expired' : ''}'
                            '${isOwner ? ' • You' : ''}',
                            style: Theme.of(context)
                                .textTheme
                                .labelSmall
                                ?.copyWith(
                                  color: colorScheme.onSurfaceVariant,
                                ),
                          ),
                        ],
                      ),
                    ),
                    trailing: isOwner
                        ? Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              if (!isExpired)
                                IconButton(
                                  tooltip: 'Edit report',
                                  icon:
                                      const Icon(Icons.edit_outlined, size: 20),
                                  onPressed: () => _startEditing(report),
                                ),
                              IconButton(
                                tooltip: 'Delete report',
                                icon: Icon(
                                  Icons.delete_outline_rounded,
                                  size: 20,
                                  color: colorScheme.error,
                                ),
                                onPressed: () => _confirmDelete(report),
                              ),
                            ],
                          )
                        : null,
                  );
                },
              ),
            ),
        ],
      ),
    );
  }
}
