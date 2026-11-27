import 'package:flutter/material.dart';

import '../models/pipeline.dart';
import 'formatters.dart';
import 'status_badge.dart';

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

  Color get _statusColor => switch (pipeline.status) {
        PipelineStatus.succeeded => const Color(0xFF16845B),
        PipelineStatus.running => const Color(0xFF2563EB),
        PipelineStatus.failed => const Color(0xFFDC4242),
      };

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
                Icon(_statusIcon, color: _statusColor),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    pipeline.name,
                    style: Theme.of(context).textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                  ),
                ),
                StatusBadge(
                  label: pipeline.status.label,
                  color: _statusColor,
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
