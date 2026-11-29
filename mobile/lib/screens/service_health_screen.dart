import 'package:fl_chart/fl_chart.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../models/service_health.dart';
import '../providers/devops_provider.dart';
import '../theme/status_colors.dart';
import '../widgets/empty_state.dart';
import '../widgets/error_state.dart';
import '../widgets/app_page_header.dart';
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
            padding: const EdgeInsets.fromLTRB(24, 24, 24, 28),
            children: [
              const AppPageHeader(
                title: 'Service health',
                description: 'Current status of monitored services.',
              ),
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
                  (service) => _ServiceHealthCard(
                    service: service,
                    tone: _toneFor(service.status),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}

class _ServiceHealthCard extends StatelessWidget {
  const _ServiceHealthCard({
    required this.service,
    required this.tone,
  });

  final ServiceHealth service;
  final StatusTone tone;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Card(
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
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                StatusChip(
                  label: service.status.label,
                  tone: tone,
                ),
              ],
            ),
            const SizedBox(height: 16),
            Wrap(
              spacing: 28,
              runSpacing: 12,
              children: [
                _HealthMetric(label: 'Uptime', value: service.uptime),
                _HealthMetric(
                  label: 'Replicas',
                  value: '${service.replicas}',
                ),
                _HealthMetric(
                  label: 'Latency',
                  value: '${service.latencyMs} ms',
                ),
              ],
            ),
            const SizedBox(height: 14),
            Text(
              'Last restart',
              style: theme.textTheme.bodySmall?.copyWith(
                color: colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              formatDateTime(service.lastRestart),
              style: theme.textTheme.bodyMedium,
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: _UsageChart(
                    title: 'CPU',
                    samples: service.cpuHistory,
                    color: colorScheme.primary,
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: _UsageChart(
                    title: 'Memory',
                    samples: service.memoryHistory,
                    color: colorScheme.tertiary,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              'Checked ${formatTime(service.lastChecked)}',
              style: theme.textTheme.bodySmall?.copyWith(
                color: colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _UsageChart extends StatelessWidget {
  const _UsageChart({
    required this.title,
    required this.samples,
    required this.color,
  });

  final String title;
  final List<double> samples;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final maxX = samples.length > 1 ? (samples.length - 1).toDouble() : 1.0;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                title,
                style: Theme.of(context).textTheme.labelLarge,
              ),
            ),
            Text(
              '${samples.last.round()}%',
              style: Theme.of(context).textTheme.labelMedium?.copyWith(
                    color: color,
                    fontWeight: FontWeight.w700,
                  ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        SizedBox(
          height: 64,
          child: Semantics(
            label: '$title usage history',
            child: LineChart(
              LineChartData(
                minX: 0,
                maxX: maxX,
                minY: 0,
                maxY: 100,
                titlesData: const FlTitlesData(show: false),
                gridData: const FlGridData(show: false),
                borderData: FlBorderData(show: false),
                lineTouchData: const LineTouchData(enabled: false),
                lineBarsData: [
                  LineChartBarData(
                    spots: [
                      for (var index = 0; index < samples.length; index++)
                        FlSpot(index.toDouble(), samples[index]),
                    ],
                    color: color,
                    barWidth: 2,
                    isCurved: true,
                    preventCurveOverShooting: true,
                    dotData: const FlDotData(show: false),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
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
