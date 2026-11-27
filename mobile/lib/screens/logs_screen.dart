import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/log_entry.dart';
import '../providers/devops_provider.dart';
import '../widgets/empty_state.dart';
import '../widgets/formatters.dart';
import '../widgets/status_badge.dart';

class LogsScreen extends StatelessWidget {
  const LogsScreen({super.key});

  Color _colorFor(LogLevel level) => switch (level) {
        LogLevel.info => const Color(0xFF2563EB),
        LogLevel.warning => const Color(0xFFCA7A14),
        LogLevel.error => const Color(0xFFDC4242),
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
                'Recent events from your services.',
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
              ),
              const SizedBox(height: 12),
              if (provider.logs.isEmpty)
                const EmptyState(message: 'No log entries to show.'),
              ...provider.logs.map(
                (entry) {
                  final color = _colorFor(entry.level);
                  return Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              StatusBadge(
                                label: entry.level.label,
                                color: color,
                              ),
                              const SizedBox(width: 10),
                              Text(
                                entry.service,
                                style: Theme.of(context)
                                    .textTheme
                                    .labelLarge
                                    ?.copyWith(fontWeight: FontWeight.w700),
                              ),
                              const Spacer(),
                              Text(
                                formatTime(entry.timestamp),
                                style: Theme.of(context).textTheme.bodySmall,
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          Text(entry.message),
                        ],
                      ),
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
