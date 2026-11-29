import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../models/pipeline.dart';
import '../providers/devops_provider.dart';
import '../widgets/confirm_action_dialog.dart';
import '../widgets/empty_state.dart';
import '../widgets/error_state.dart';
import '../widgets/app_page_header.dart';
import '../widgets/loading_skeleton.dart';
import '../widgets/pipeline_card.dart';
import '../widgets/section_heading.dart';
import '../widgets/stat_card.dart';
import '../theme/status_colors.dart';
import 'pipeline_detail_screen.dart';

class DashboardScreen extends StatelessWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<DevOpsProvider>(
      builder: (context, provider, _) {
        final totalRuns = provider.pipelines.length;
        final succeededPipelines = provider.pipelines
            .where((pipeline) => pipeline.status == PipelineStatus.succeeded)
            .length;
        final failedPipelines = provider.pipelines
            .where((pipeline) => pipeline.status == PipelineStatus.failed)
            .length;
        final runningPipelines = provider.pipelines
            .where((pipeline) => pipeline.status == PipelineStatus.running)
            .length;
        final successRate = totalRuns == 0
            ? '—'
            : '${(succeededPipelines * 100 / totalRuns).round()}%';

        return RefreshIndicator(
          onRefresh: provider.refresh,
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(24, 24, 24, 28),
            children: [
              const AppPageHeader(
                title: 'Your platform at a glance',
                description: 'A live-looking overview powered by sample data.',
              ),
              if (provider.isLoading && provider.pipelines.isEmpty)
                const LoadingSkeleton()
              else ...[
                LayoutBuilder(
                  builder: (context, constraints) {
                    const spacing = 16.0;
                    final columns =
                        ((constraints.maxWidth + spacing) / (150 + spacing))
                            .floor()
                            .clamp(1, 4);
                    final cardWidth =
                        (constraints.maxWidth - spacing * (columns - 1)) /
                            columns;
                    return Wrap(
                      spacing: spacing,
                      children: [
                        StatCard(
                          label: 'Total runs',
                          value: '$totalRuns',
                          icon: Icons.account_tree_outlined,
                          tone: StatusTone.info,
                          width: cardWidth,
                        ),
                        StatCard(
                          label: 'Success rate',
                          value: successRate,
                          icon: Icons.check_circle_outline,
                          tone: StatusTone.success,
                          width: cardWidth,
                        ),
                        StatCard(
                          label: 'Failed',
                          value: '$failedPipelines',
                          icon: Icons.error_outline,
                          tone: StatusTone.failed,
                          width: cardWidth,
                        ),
                        StatCard(
                          label: 'Running',
                          value: '$runningPipelines',
                          icon: Icons.autorenew,
                          tone: StatusTone.running,
                          width: cardWidth,
                        ),
                      ],
                    );
                  },
                ),
                const SectionHeading('Recent pipelines'),
                if (provider.pipelines.isEmpty && provider.errorMessage != null)
                  ErrorState(
                    message: provider.errorMessage!,
                    onRetry: provider.refresh,
                  )
                else if (provider.pipelines.isEmpty)
                  const EmptyState(
                    message: 'No pipeline activity to show yet.',
                  )
                else
                  ...provider.pipelines.map(
                    (pipeline) => PipelineCard(
                      pipeline: pipeline,
                      canRetry: provider.isAdmin && !provider.isLoading,
                      onRetry: () => _retryPipeline(context, pipeline),
                      onTap: () {
                        Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) =>
                                PipelineDetailScreen(pipeline: pipeline),
                          ),
                        );
                      },
                    ),
                  ),
              ],
            ],
          ),
        );
      },
    );
  }
}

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
