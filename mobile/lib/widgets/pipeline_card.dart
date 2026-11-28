import 'package:material_ui/material_ui.dart';

import '../models/pipeline.dart';
import '../theme/status_colors.dart';
import 'formatters.dart';
import 'status_chip.dart';

class PipelineCard extends StatelessWidget {
  const PipelineCard({
    required this.pipeline,
    this.canRetry = false,
    this.onRetry,
    super.key,
  });

  final Pipeline pipeline;
  final bool canRetry;
  final VoidCallback? onRetry;

  StatusTone get _statusTone => switch (pipeline.status) {
        PipelineStatus.succeeded => StatusTone.success,
        PipelineStatus.running => StatusTone.running,
        PipelineStatus.failed => StatusTone.failed,
      };

  Color _statusColor(BuildContext context) {
    return Theme.of(context)
        .extension<StatusColors>()!
        .forTone(_statusTone);
  }

  IconData get _statusIcon => switch (pipeline.status) {
        PipelineStatus.succeeded => Icons.check_circle_outline,
        PipelineStatus.running => Icons.autorenew,
        PipelineStatus.failed => Icons.error_outline,
      };

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(_statusIcon, color: _statusColor(context)),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    pipeline.name,
                    style: Theme.of(context).textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                  ),
                ),
                StatusChip(
                  label: pipeline.status.label,
                  tone: _statusTone,
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              '${pipeline.id}  •  ${pipeline.branch}  •  ${pipeline.duration}',
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: 4),
            Text(
              formatDateTime(pipeline.updatedAt),
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
            ),
            if (canRetry && pipeline.status == PipelineStatus.failed) ...[
              const SizedBox(height: 8),
              Align(
                alignment: Alignment.centerRight,
                child: TextButton.icon(
                  onPressed: onRetry,
                  icon: const Icon(Icons.refresh),
                  label: const Text('Retry'),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
