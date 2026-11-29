import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../models/alert.dart';
import '../providers/devops_provider.dart';
import '../theme/status_colors.dart';
import '../widgets/confirm_action_dialog.dart';
import '../widgets/empty_state.dart';
import '../widgets/error_state.dart';
import '../widgets/app_page_header.dart';
import '../widgets/formatters.dart';
import '../widgets/loading_skeleton.dart';
import '../widgets/status_chip.dart';

class AlertsScreen extends StatefulWidget {
  const AlertsScreen({super.key});

  @override
  State<AlertsScreen> createState() => _AlertsScreenState();
}

class _AlertsScreenState extends State<AlertsScreen> {
  AlertSeverity? _selectedSeverity;

  StatusTone _toneFor(AlertSeverity severity) => switch (severity) {
        AlertSeverity.info => StatusTone.info,
        AlertSeverity.warning => StatusTone.warning,
        AlertSeverity.critical => StatusTone.failed,
      };

  IconData _iconFor(AlertSeverity severity) => switch (severity) {
        AlertSeverity.info => Icons.info_outline,
        AlertSeverity.warning => Icons.warning_amber_rounded,
        AlertSeverity.critical => Icons.error_outline,
      };

  @override
  Widget build(BuildContext context) {
    return Consumer<DevOpsProvider>(
      builder: (context, provider, _) {
        final alerts = provider.alerts
            .where(
              (alert) =>
                  _selectedSeverity == null ||
                  alert.severity == _selectedSeverity,
            )
            .toList()
          ..sort(
              (first, second) => second.createdAt.compareTo(first.createdAt));

        return RefreshIndicator(
          onRefresh: provider.refresh,
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(24, 24, 24, 28),
            children: [
              const AppPageHeader(
                title: 'Alerts',
                description: 'Events that may need your attention.',
              ),
              Wrap(
                spacing: 8,
                children: [
                  FilterChip(
                    label: const Text('All'),
                    selected: _selectedSeverity == null,
                    onSelected: (_) => setState(() => _selectedSeverity = null),
                  ),
                  for (final severity in const [
                    AlertSeverity.critical,
                    AlertSeverity.warning,
                    AlertSeverity.info,
                  ])
                    FilterChip(
                      label: Text(severity.label),
                      selected: _selectedSeverity == severity,
                      onSelected: (selected) => setState(
                        () => _selectedSeverity = selected ? severity : null,
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 12),
              if (provider.alerts.isEmpty && provider.isLoading)
                const LoadingSkeleton()
              else if (provider.alerts.isEmpty && provider.errorMessage != null)
                ErrorState(
                  message: provider.errorMessage!,
                  onRetry: provider.refresh,
                )
              else if (provider.alerts.isEmpty)
                const EmptyState(
                  message: 'You are all caught up. No active alerts.',
                  icon: Icons.notifications_none,
                )
              else if (alerts.isEmpty)
                const EmptyState(
                  message: 'No alerts match this severity.',
                  icon: Icons.filter_alt_off_outlined,
                )
              else
                ...alerts.map(
                  (alert) {
                    final tone = _toneFor(alert.severity);
                    final color = Theme.of(context)
                        .extension<StatusColors>()!
                        .forTone(tone);
                    return Card(
                      child: Column(
                        children: [
                          ListTile(
                            contentPadding: const EdgeInsets.fromLTRB(
                              16,
                              12,
                              16,
                              4,
                            ),
                            leading: CircleAvatar(
                              backgroundColor: color.withValues(alpha: 0.1),
                              child: Icon(
                                _iconFor(alert.severity),
                                color: color,
                              ),
                            ),
                            title: Text(
                              alert.title,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style:
                                  const TextStyle(fontWeight: FontWeight.w700),
                            ),
                            subtitle: Padding(
                              padding: const EdgeInsets.only(top: 8),
                              child: Text(
                                '${alert.message}\n${alert.service} • '
                                '${formatDateTime(alert.createdAt)}',
                              ),
                            ),
                            trailing: StatusChip(
                              label: alert.severity.label,
                              tone: tone,
                            ),
                            isThreeLine: true,
                          ),
                          if (provider.isAdmin && !alert.acknowledged)
                            Align(
                              alignment: Alignment.centerRight,
                              child: Padding(
                                padding: const EdgeInsets.only(
                                  right: 12,
                                  bottom: 8,
                                ),
                                child: TextButton.icon(
                                  onPressed: provider.isLoading
                                      ? null
                                      : () => _acknowledgeAlert(
                                            context,
                                            alert,
                                          ),
                                  icon: const Icon(Icons.done),
                                  label: const Text('Acknowledge'),
                                ),
                              ),
                            ),
                        ],
                      ),
                    );
                  },
                ),
            ],
          ),
        );
      },
    );
  }

  Future<void> _acknowledgeAlert(
    BuildContext context,
    DevOpsAlert alert,
  ) async {
    try {
      final result =
          await context.read<DevOpsProvider>().acknowledgeAlert(alert.id);
      if (!context.mounted) return;
      showActionResult(context, result);
    } on Exception catch (error) {
      if (!context.mounted) return;
      showActionResult(context, 'Acknowledgement failed: $error');
    }
  }
}
