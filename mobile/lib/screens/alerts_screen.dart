import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/alert.dart';
import '../providers/devops_provider.dart';
import '../widgets/empty_state.dart';
import '../widgets/formatters.dart';
import '../widgets/status_badge.dart';

class AlertsScreen extends StatelessWidget {
  const AlertsScreen({super.key});

  Color _colorFor(AlertSeverity severity) => switch (severity) {
        AlertSeverity.info => const Color(0xFF2563EB),
        AlertSeverity.warning => const Color(0xFFCA7A14),
        AlertSeverity.critical => const Color(0xFFDC4242),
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
              if (provider.alerts.isEmpty)
                const EmptyState(
                  message: 'You are all caught up. No active alerts.',
                  icon: Icons.notifications_none,
                )
              else
                ...provider.alerts.map(
                  (alert) {
                    final color = _colorFor(alert.severity);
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
                        trailing: StatusBadge(
                          label: alert.severity.label,
                          color: color,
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
