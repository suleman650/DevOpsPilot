import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../models/log_entry.dart';
import '../providers/devops_provider.dart';
import '../theme/status_colors.dart';
import '../widgets/empty_state.dart';
import '../widgets/error_state.dart';
import '../widgets/formatters.dart';
import '../widgets/loading_skeleton.dart';
import '../widgets/status_chip.dart';

class LogsScreen extends StatelessWidget {
  const LogsScreen({super.key});

  StatusTone _toneFor(LogLevel level) => switch (level) {
        LogLevel.info => StatusTone.info,
        LogLevel.warning => StatusTone.warning,
        LogLevel.error => StatusTone.failed,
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
              if (provider.logs.isEmpty && provider.isLoading)
                const LoadingSkeleton()
              else if (provider.logs.isEmpty && provider.errorMessage != null)
                ErrorState(
                  message: provider.errorMessage!,
                  onRetry: provider.refresh,
                )
              else if (provider.logs.isEmpty)
                const EmptyState(message: 'No log entries to show.'),
              if (provider.logs.isNotEmpty)
                ...provider.logs.map(
                  (entry) {
                    final tone = _toneFor(entry.level);
                    return Card(
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                StatusChip(
                                  label: entry.level.label,
                                  tone: tone,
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
