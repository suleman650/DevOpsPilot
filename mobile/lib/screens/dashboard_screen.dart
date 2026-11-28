import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../models/pipeline.dart';
import '../models/service_health.dart';
import '../providers/devops_provider.dart';
import '../widgets/confirm_action_dialog.dart';
import '../widgets/empty_state.dart';
import '../widgets/error_state.dart';
import '../widgets/loading_skeleton.dart';
import '../widgets/pipeline_card.dart';
import '../widgets/section_heading.dart';
import '../widgets/stat_card.dart';
import '../theme/status_colors.dart';

class DashboardScreen extends StatelessWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<DevOpsProvider>(
      builder: (context, provider, _) {
        final healthyServices = provider.services
            .where((service) => service.status == ServiceStatus.healthy)
            .length;
        final runningPipelines = provider.pipelines
            .where((pipeline) => pipeline.status == PipelineStatus.running)
            .length;

        return RefreshIndicator(
          onRefresh: provider.refresh,
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
            children: [
              Text(
                'Your platform at a glance',
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
              ),
              const SizedBox(height: 4),
              Text(
                'A live-looking overview powered by sample data.',
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
              ),
              const SizedBox(height: 16),
              if (provider.isLoading && provider.pipelines.isEmpty)
                const LoadingSkeleton()
              else ...[
                Wrap(
                  spacing: 8,
                  runSpacing: 0,
                  children: [
                    StatCard(
                      label: 'Pipelines',
                      value: '${provider.pipelines.length}',
                      icon: Icons.account_tree_outlined,
                      tone: StatusTone.info,
                    ),
                    StatCard(
                      label: 'Services healthy',
                      value: '$healthyServices/${provider.services.length}',
                      icon: Icons.favorite_border,
                      tone: StatusTone.success,
                    ),
                    StatCard(
                      label: 'Active alerts',
                      value: '${provider.alerts.where((alert) => !alert.acknowledged).length}',
                      icon: Icons.notifications_active_outlined,
                      tone: StatusTone.warning,
                    ),
                  ],
                ),
                const SectionHeading('Recent pipelines'),
                if (provider.pipelines.isEmpty &&
                    provider.errorMessage != null)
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
                    ),
                  ),
                if (runningPipelines > 0)
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Text(
                      '$runningPipelines pipeline${runningPipelines == 1 ? '' : 's'} currently running',
                      style: Theme.of(context).textTheme.bodySmall,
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

  late final String result;
  try {
    result = await context.read<DevOpsProvider>().retryPipeline(pipeline.id);
  } on Exception catch (error) {
    if (!context.mounted) return;
    showActionResult(context, 'Retry failed: $error');
    return;
  }
  if (!context.mounted) return;
  showActionResult(context, result);
}
