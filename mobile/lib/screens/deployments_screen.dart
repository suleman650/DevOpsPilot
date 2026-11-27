import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/deployment.dart';
import '../providers/devops_provider.dart';
import '../widgets/confirm_action_dialog.dart';
import '../widgets/empty_state.dart';
import '../widgets/formatters.dart';
import '../widgets/status_badge.dart';

class DeploymentsScreen extends StatelessWidget {
  const DeploymentsScreen({super.key});

  Color _colorFor(DeploymentStatus status) => switch (status) {
        DeploymentStatus.succeeded => const Color(0xFF16845B),
        DeploymentStatus.inProgress => const Color(0xFF2563EB),
        DeploymentStatus.failed => const Color(0xFFDC4242),
        DeploymentStatus.rolledBack => const Color(0xFF7C3AED),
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
                'A timeline of recent releases across your environments.',
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
              ),
              const SizedBox(height: 12),
              if (provider.deployments.isEmpty)
                const EmptyState(message: 'No deployments to show.')
              else
                ...provider.deployments.map(
                  (deployment) => Card(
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
                                    Text(
                                      deployment.service,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      '${deployment.version} • '
                                      '${deployment.environment}',
                                    ),
                                  ],
                                ),
                              ),
                              StatusBadge(
                                label: deployment.status.label,
                                color: _colorFor(deployment.status),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  formatDateTime(deployment.deployedAt),
                                  style: Theme.of(context).textTheme.bodySmall,
                                ),
                              ),
                              if (provider.isAdmin &&
                                  !provider.isLoading &&
                                  deployment.status !=
                                      DeploymentStatus.rolledBack)
                                TextButton.icon(
                                  onPressed: () => _rollbackDeployment(
                                    context,
                                    deployment,
                                  ),
                                  icon: const Icon(Icons.undo),
                                  label: const Text('Rollback'),
                                ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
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
    message:
        'Roll back ${deployment.service} ${deployment.version} in '
        '${deployment.environment}?',
    confirmLabel: 'Rollback',
  );
  if (!confirmed || !context.mounted) return;

  late final String result;
  try {
    result = await context
        .read<DevOpsProvider>()
        .rollbackDeployment(deployment.id);
  } on Exception catch (error) {
    if (!context.mounted) return;
    showActionResult(context, 'Rollback failed: $error');
    return;
  }
  if (!context.mounted) return;
  showActionResult(context, result);
}
