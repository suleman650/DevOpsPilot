import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../models/deployment.dart';
import '../providers/devops_provider.dart';
import '../widgets/confirm_action_dialog.dart';
import '../widgets/empty_state.dart';
import '../widgets/error_state.dart';
import '../widgets/app_page_header.dart';
import '../widgets/formatters.dart';
import '../widgets/loading_skeleton.dart';
import '../widgets/status_chip.dart';
import '../theme/status_colors.dart';

class DeploymentsScreen extends StatelessWidget {
  const DeploymentsScreen({super.key});

  StatusTone _toneFor(DeploymentStatus status) => switch (status) {
        DeploymentStatus.succeeded => StatusTone.success,
        DeploymentStatus.inProgress => StatusTone.running,
        DeploymentStatus.failed => StatusTone.failed,
        DeploymentStatus.rolledBack => StatusTone.pending,
      };

  @override
  Widget build(BuildContext context) {
    return Consumer<DevOpsProvider>(
      builder: (context, provider, _) {
        return RefreshIndicator(
          onRefresh: provider.refresh,
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(24, 24, 24, 28),
            children: [
              const AppPageHeader(
                title: 'Deployments',
                description:
                    'A timeline of recent releases across your environments.',
              ),
              if (provider.deployments.isEmpty && provider.isLoading)
                const LoadingSkeleton()
              else if (provider.deployments.isEmpty &&
                  provider.errorMessage != null)
                ErrorState(
                  message: provider.errorMessage!,
                  onRetry: provider.refresh,
                )
              else if (provider.deployments.isEmpty)
                const EmptyState(message: 'No deployments to show.')
              else
                ...provider.deployments.map((deployment) {
                  final isCurrent = isCurrentDeployment(
                    provider.deployments,
                    deployment,
                  );
                  final canRollback = provider.isAdmin &&
                      !provider.isLoading &&
                      isRollbackEligible(provider.deployments, deployment);

                  return Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              CircleAvatar(
                                backgroundColor: Theme.of(context)
                                    .colorScheme
                                    .primaryContainer,
                                child: Icon(
                                  Icons.rocket_launch_outlined,
                                  color: Theme.of(context).colorScheme.primary,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Expanded(
                                          child: Text(
                                            deployment.service,
                                            style: Theme.of(context)
                                                .textTheme
                                                .titleSmall
                                                ?.copyWith(
                                                  fontWeight: FontWeight.w700,
                                                ),
                                          ),
                                        ),
                                        if (isCurrent) ...[
                                          const SizedBox(width: 6),
                                          const StatusChip(
                                            label: 'Current',
                                            tone: StatusTone.success,
                                          ),
                                        ],
                                      ],
                                    ),
                                    const SizedBox(height: 6),
                                    Text('Version: ${deployment.version}'),
                                    Text(
                                      'Environment: ${deployment.environment}',
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          Row(
                            children: [
                              StatusChip(
                                label: deployment.status.label,
                                tone: _toneFor(deployment.status),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Text(
                                  'Time: ${formatDateTime(deployment.deployedAt)}',
                                  maxLines: 2,
                                  style: Theme.of(context).textTheme.bodySmall,
                                ),
                              ),
                            ],
                          ),
                          if (canRollback)
                            Align(
                              alignment: Alignment.centerRight,
                              child: TextButton.icon(
                                onPressed: () => _rollbackDeployment(
                                  context,
                                  deployment,
                                ),
                                icon: const Icon(Icons.undo),
                                label: const Text('Rollback'),
                              ),
                            ),
                        ],
                      ),
                    ),
                  );
                }),
            ],
          ),
        );
      },
    );
  }
}

Future<void> _rollbackDeployment(
  BuildContext context,
  Deployment deployment,
) async {
  final confirmed = await confirmAction(
    context: context,
    title: 'Roll back deployment?',
    message: 'Restore ${deployment.version} of ${deployment.service} to '
        '${deployment.environment}? The current version will be replaced.',
    confirmLabel: 'Rollback',
  );
  if (!confirmed || !context.mounted) return;

  late final String result;
  try {
    result =
        await context.read<DevOpsProvider>().rollbackDeployment(deployment.id);
  } on Exception catch (error) {
    if (!context.mounted) return;
    showActionResult(context, 'Rollback failed: $error');
    return;
  }
  if (!context.mounted) return;
  showActionResult(context, result);
}
