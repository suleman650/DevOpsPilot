import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../models/pipeline.dart';
import '../providers/devops_provider.dart';
import '../theme/status_colors.dart';
import '../widgets/confirm_action_dialog.dart';
import '../widgets/app_content_frame.dart';
import '../widgets/empty_state.dart';
import '../widgets/error_state.dart';
import '../widgets/section_heading.dart';
import '../widgets/status_chip.dart';

class PipelineDetailScreen extends StatelessWidget {
  const PipelineDetailScreen({
    required this.pipeline,
    super.key,
  });

  final Pipeline pipeline;

  @override
  Widget build(BuildContext context) {
    return Consumer<DevOpsProvider>(
      builder: (context, provider, _) {
        final currentPipeline = provider.pipelines.firstWhere(
          (item) => item.id == pipeline.id,
          orElse: () => pipeline,
        );

        return Scaffold(
          appBar: AppBar(title: Text(currentPipeline.name)),
          body: AppContentFrame(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(24, 8, 24, 28),
              children: [
                if (provider.isLoading)
                  const LinearProgressIndicator(minHeight: 2),
                if (provider.errorMessage != null)
                  ErrorState(
                    message: provider.errorMessage!,
                    onRetry: provider.refresh,
                  ),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                currentPipeline.id,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: Theme.of(context).textTheme.titleMedium,
                              ),
                            ),
                            const SizedBox(width: 8),
                            StatusChip(
                              label: currentPipeline.status.label,
                              tone: _pipelineStatusTone(currentPipeline.status),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Text('Branch: ${currentPipeline.branch}'),
                        const SizedBox(height: 8),
                        Text(currentPipeline.commitMessage),
                        const SizedBox(height: 8),
                        Text('Duration: ${currentPipeline.duration}'),
                      ],
                    ),
                  ),
                ),
                const SectionHeading('Stages'),
                if (currentPipeline.stages.isEmpty)
                  const EmptyState(message: 'No stage details are available.')
                else
                  for (var index = 0;
                      index < currentPipeline.stages.length;
                      index++)
                    _StageTimelineItem(
                      stage: currentPipeline.stages[index],
                      isLast: index == currentPipeline.stages.length - 1,
                    ),
                if (provider.isAdmin &&
                    currentPipeline.status == PipelineStatus.failed) ...[
                  const SizedBox(height: 8),
                  FilledButton.icon(
                    onPressed: provider.isLoading
                        ? null
                        : () => _retryPipeline(context, currentPipeline),
                    icon: const Icon(Icons.refresh),
                    label: const Text('Retry pipeline'),
                  ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }
}

class _StageTimelineItem extends StatelessWidget {
  const _StageTimelineItem({
    required this.stage,
    required this.isLast,
  });

  final PipelineStage stage;
  final bool isLast;

  @override
  Widget build(BuildContext context) {
    final tone = _stageStatusTone(stage.status);
    final statusColors = Theme.of(context).extension<StatusColors>()!;
    final color = statusColors.forTone(tone);

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: 32,
            child: Column(
              children: [
                Icon(_stageStatusIcon(stage.status), color: color, size: 22),
                if (!isLast)
                  Expanded(
                    child: Container(
                      width: 2,
                      margin: const EdgeInsets.symmetric(vertical: 4),
                      color: Theme.of(context).colorScheme.outlineVariant,
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Card(
                margin: EdgeInsets.zero,
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              _stageName(stage.name),
                              style: Theme.of(context).textTheme.titleSmall,
                            ),
                          ),
                          StatusChip(
                            label: _stageStatusLabel(stage.status),
                            tone: tone,
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Duration: ${stage.duration}',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

String _stageName(String name) =>
    '${name[0].toUpperCase()}${name.substring(1)}';

String _stageStatusLabel(PipelineStageStatus status) => switch (status) {
      PipelineStageStatus.succeeded => 'Succeeded',
      PipelineStageStatus.running => 'Running',
      PipelineStageStatus.failed => 'Failed',
      PipelineStageStatus.pending => 'Pending',
      PipelineStageStatus.skipped => 'Skipped',
    };

StatusTone _stageStatusTone(PipelineStageStatus status) => switch (status) {
      PipelineStageStatus.succeeded => StatusTone.success,
      PipelineStageStatus.running => StatusTone.running,
      PipelineStageStatus.failed => StatusTone.failed,
      PipelineStageStatus.pending ||
      PipelineStageStatus.skipped =>
        StatusTone.pending,
    };

IconData _stageStatusIcon(PipelineStageStatus status) => switch (status) {
      PipelineStageStatus.succeeded => Icons.check_circle,
      PipelineStageStatus.running => Icons.autorenew,
      PipelineStageStatus.failed => Icons.error,
      PipelineStageStatus.pending => Icons.radio_button_unchecked,
      PipelineStageStatus.skipped => Icons.remove_circle_outline,
    };

StatusTone _pipelineStatusTone(PipelineStatus status) => switch (status) {
      PipelineStatus.succeeded => StatusTone.success,
      PipelineStatus.running => StatusTone.running,
      PipelineStatus.failed => StatusTone.failed,
    };

Future<void> _retryPipeline(BuildContext context, Pipeline pipeline) async {
  final confirmed = await confirmAction(
    context: context,
    title: 'Retry pipeline?',
    message: 'Queue another run of "${pipeline.name}"?',
    confirmLabel: 'Retry',
  );
  if (!confirmed || !context.mounted) return;

  try {
    final result =
        await context.read<DevOpsProvider>().retryPipeline(pipeline.id);
    if (!context.mounted) return;
    showActionResult(context, result);
  } on Exception catch (error) {
    if (!context.mounted) return;
    showActionResult(context, 'Retry failed: $error');
  }
}
