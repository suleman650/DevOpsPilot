import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../models/service_health.dart';
import '../providers/devops_provider.dart';
import '../theme/status_colors.dart';
import '../widgets/empty_state.dart';
import '../widgets/error_state.dart';
import '../widgets/formatters.dart';
import '../widgets/loading_skeleton.dart';
import '../widgets/status_chip.dart';

class ServiceHealthScreen extends StatelessWidget {
  const ServiceHealthScreen({super.key});

  StatusTone _toneFor(ServiceStatus status) => switch (status) {
        ServiceStatus.healthy => StatusTone.success,
        ServiceStatus.degraded => StatusTone.warning,
        ServiceStatus.down => StatusTone.failed,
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
                'Current status of monitored services.',
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
              ),
              const SizedBox(height: 12),
              if (provider.services.isEmpty && provider.isLoading)
                const LoadingSkeleton()
              else if (provider.services.isEmpty &&
                  provider.errorMessage != null)
                ErrorState(
                  message: provider.errorMessage!,
                  onRetry: provider.refresh,
                )
              else if (provider.services.isEmpty)
                const EmptyState(message: 'No service health data to show.')
              else
                ...provider.services.map(
                  (service) => Card(
                    child: Padding(
                      padding: const EdgeInsets.all(18),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  service.name,
                                  style: Theme.of(context)
                                      .textTheme
                                      .titleMedium
                                      ?.copyWith(fontWeight: FontWeight.w700),
                                ),
                              ),
                              StatusChip(
                                label: service.status.label,
                                tone: _toneFor(service.status),
                              ),
                            ],
                          ),
                          const SizedBox(height: 14),
                          Row(
                            children: [
                              Expanded(
                                child: _HealthMetric(
                                  label: 'Latency',
                                  value: '${service.latencyMs} ms',
                                ),
                              ),
                              Expanded(
                                child: _HealthMetric(
                                  label: 'Uptime',
                                  value: service.uptime,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          Text(
                            'Checked ${formatTime(service.lastChecked)}',
                            style: Theme.of(context).textTheme.bodySmall,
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

class _HealthMetric extends StatelessWidget {
  const _HealthMetric({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: Theme.of(context).textTheme.bodySmall),
        const SizedBox(height: 2),
        Text(
          value,
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
              ),
        ),
      ],
    );
  }
}
