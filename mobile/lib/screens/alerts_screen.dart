import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../models/alert.dart';
import '../providers/devops_provider.dart';
import '../theme/status_colors.dart';
import '../widgets/empty_state.dart';
import '../widgets/error_state.dart';
import '../widgets/formatters.dart';
import '../widgets/loading_skeleton.dart';
import '../widgets/status_chip.dart';

class AlertsScreen extends StatelessWidget {
  const AlertsScreen({super.key});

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
        return RefreshIndicator(
          onRefresh: provider.refresh,
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.all(20),
            children: [
              Text(
                'Events that may need your attention.',
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
              ),
              const SizedBox(height: 12),
              if (provider.alerts.isEmpty && provider.isLoading)
                const LoadingSkeleton()
              else if (provider.alerts.isEmpty &&
                  provider.errorMessage != null)
                ErrorState(
                  message: provider.errorMessage!,
                  onRetry: provider.refresh,
                )
              else if (provider.alerts.isEmpty)
                const EmptyState(
                  message: 'You are all caught up. No active alerts.',
                  icon: Icons.notifications_none,
                )
              else
                ...provider.alerts.map(
                  (alert) {
                    final tone = _toneFor(alert.severity);
                    final color = Theme.of(context)
                        .extension<StatusColors>()!
                        .forTone(tone);
                    return Card(
                      child: ListTile(
                        contentPadding: const EdgeInsets.all(16),
                        leading: CircleAvatar(
                          backgroundColor: color.withValues(alpha: 0.1),
                          child: Icon(_iconFor(alert.severity), color: color),
                        ),
                        title: Text(
                          alert.title,
                          style: const TextStyle(fontWeight: FontWeight.w700),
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
                    );
                  },
                ),
            ],
          ),
        );
      },
    );
  }
}
