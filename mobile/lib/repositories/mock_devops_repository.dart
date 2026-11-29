import '../models/alert.dart';
import '../models/authenticated_user.dart';
import '../models/deployment.dart';
import '../models/log_entry.dart';
import '../models/pipeline.dart';
import '../models/service_health.dart';
import 'devops_repository.dart';

class MockDevOpsRepository implements DevOpsRepository {
  MockDevOpsRepository({DateTime? now}) : _now = now ?? DateTime.now();

  final DateTime _now;

  late final List<Pipeline> _pipelines = [
    Pipeline(
      id: 'pipe-1048',
      name: 'Production release',
      branch: 'main',
      commitMessage: 'Release v1.8.2 to production',
      status: PipelineStatus.succeeded,
      updatedAt: _now.subtract(const Duration(minutes: 8)),
      duration: '2m 14s',
      stages: const [
        PipelineStage(
          name: 'test',
          status: PipelineStageStatus.succeeded,
          duration: '38s',
        ),
        PipelineStage(
          name: 'build',
          status: PipelineStageStatus.succeeded,
          duration: '52s',
        ),
        PipelineStage(
          name: 'scan',
          status: PipelineStageStatus.succeeded,
          duration: '21s',
        ),
        PipelineStage(
          name: 'registry',
          status: PipelineStageStatus.succeeded,
          duration: '9s',
        ),
        PipelineStage(
          name: 'deploy',
          status: PipelineStageStatus.succeeded,
          duration: '14s',
        ),
      ],
    ),
    Pipeline(
      id: 'pipe-1047',
      name: 'API integration tests',
      branch: 'feature/alerts',
      commitMessage: 'Add alert acknowledgement endpoint',
      status: PipelineStatus.running,
      updatedAt: _now.subtract(const Duration(minutes: 2)),
      duration: 'Running',
      stages: const [
        PipelineStage(
          name: 'test',
          status: PipelineStageStatus.succeeded,
          duration: '42s',
        ),
        PipelineStage(
          name: 'build',
          status: PipelineStageStatus.running,
          duration: 'Running',
        ),
        PipelineStage(
          name: 'scan',
          status: PipelineStageStatus.pending,
          duration: 'Pending',
        ),
        PipelineStage(
          name: 'registry',
          status: PipelineStageStatus.pending,
          duration: 'Pending',
        ),
        PipelineStage(
          name: 'deploy',
          status: PipelineStageStatus.pending,
          duration: 'Pending',
        ),
      ],
    ),
    Pipeline(
      id: 'pipe-1046',
      name: 'Mobile build',
      branch: 'main',
      commitMessage: 'Upgrade Flutter dashboard dependencies',
      status: PipelineStatus.failed,
      updatedAt: _now.subtract(const Duration(hours: 1)),
      duration: '4m 02s',
      stages: const [
        PipelineStage(
          name: 'test',
          status: PipelineStageStatus.failed,
          duration: '1m 10s',
        ),
        PipelineStage(
          name: 'build',
          status: PipelineStageStatus.skipped,
          duration: 'Skipped',
        ),
        PipelineStage(
          name: 'scan',
          status: PipelineStageStatus.skipped,
          duration: 'Skipped',
        ),
        PipelineStage(
          name: 'registry',
          status: PipelineStageStatus.skipped,
          duration: 'Skipped',
        ),
        PipelineStage(
          name: 'deploy',
          status: PipelineStageStatus.skipped,
          duration: 'Skipped',
        ),
      ],
    ),
  ];

  late final List<Deployment> _deployments = [
    Deployment(
      id: 'dep-2091',
      service: 'Products API',
      version: 'v1.8.2',
      environment: 'Production',
      status: DeploymentStatus.succeeded,
      deployedAt: _now.subtract(const Duration(minutes: 8)),
    ),
    Deployment(
      id: 'dep-2090',
      service: 'Orders API',
      version: 'v1.6.0',
      environment: 'Staging',
      status: DeploymentStatus.inProgress,
      deployedAt: _now.subtract(const Duration(minutes: 2)),
    ),
    Deployment(
      id: 'dep-2089',
      service: 'Users API',
      version: 'v1.4.1',
      environment: 'Production',
      status: DeploymentStatus.failed,
      deployedAt: _now.subtract(const Duration(hours: 1)),
    ),
    Deployment(
      id: 'dep-2088',
      service: 'Products API',
      version: 'v1.8.1',
      environment: 'Production',
      status: DeploymentStatus.rolledBack,
      deployedAt: _now.subtract(const Duration(days: 1)),
    ),
  ];

  @override
  Future<AuthenticatedUser?> restoreSession() async => null;

  @override
  Future<AuthenticatedUser> login({
    required String email,
    required String password,
  }) async {
    throw UnsupportedError('Use demo preview to enter the mock repository.');
  }

  @override
  Future<void> logout() async {}

  @override
  Future<List<Pipeline>> getPipelines() async => List.unmodifiable(_pipelines);

  @override
  Future<Pipeline> getPipeline(String pipelineId) async {
    return _pipelines.firstWhere((pipeline) => pipeline.id == pipelineId);
  }

  @override
  Future<List<Deployment>> getDeployments() async =>
      List.unmodifiable(_deployments);

  @override
  Future<List<ServiceHealth>> getServiceHealth() async => [
        ServiceHealth(
          name: 'Users',
          status: ServiceStatus.healthy,
          latencyMs: 42,
          uptime: '99.98%',
          replicas: 3,
          lastRestart: _now.subtract(const Duration(days: 14)),
          cpuHistory: const [22, 24, 21, 28, 26, 23, 25, 22],
          memoryHistory: const [48, 49, 48, 51, 52, 50, 49, 51],
          lastChecked: _now.subtract(const Duration(seconds: 12)),
        ),
        ServiceHealth(
          name: 'Products',
          status: ServiceStatus.healthy,
          latencyMs: 56,
          uptime: '99.95%',
          replicas: 4,
          lastRestart: _now.subtract(const Duration(days: 8)),
          cpuHistory: const [34, 36, 31, 38, 40, 35, 37, 33],
          memoryHistory: const [56, 57, 55, 59, 60, 58, 57, 59],
          lastChecked: _now.subtract(const Duration(seconds: 9)),
        ),
        ServiceHealth(
          name: 'Orders',
          status: ServiceStatus.degraded,
          latencyMs: 248,
          uptime: '98.72%',
          replicas: 2,
          lastRestart: _now.subtract(const Duration(minutes: 46)),
          cpuHistory: const [42, 48, 51, 64, 70, 76, 83, 87],
          memoryHistory: const [62, 65, 68, 72, 76, 81, 86, 89],
          lastChecked: _now.subtract(const Duration(seconds: 5)),
        ),
        ServiceHealth(
          name: 'PostgreSQL',
          status: ServiceStatus.healthy,
          latencyMs: 12,
          uptime: '99.99%',
          replicas: 1,
          lastRestart: _now.subtract(const Duration(days: 30)),
          cpuHistory: const [18, 19, 17, 21, 20, 18, 22, 19],
          memoryHistory: const [66, 66, 67, 68, 67, 69, 68, 68],
          lastChecked: _now.subtract(const Duration(seconds: 4)),
        ),
      ];

  late final List<DevOpsAlert> _alerts = [
    DevOpsAlert(
      id: 'alert-510',
      title: 'Elevated response time',
      message: 'Orders API is responding slower than its 200 ms target.',
      service: 'Orders API',
      severity: AlertSeverity.warning,
      createdAt: _now.subtract(const Duration(minutes: 3)),
      acknowledged: false,
    ),
    DevOpsAlert(
      id: 'alert-509',
      title: 'Pipeline failed',
      message: 'The latest mobile build failed during the test stage.',
      service: 'Mobile build',
      severity: AlertSeverity.critical,
      createdAt: _now.subtract(const Duration(hours: 1)),
      acknowledged: false,
    ),
    DevOpsAlert(
      id: 'alert-508',
      title: 'Deployment completed',
      message: 'Products API v1.8.2 is now running in production.',
      service: 'Products API',
      severity: AlertSeverity.info,
      createdAt: _now.subtract(const Duration(hours: 2)),
      acknowledged: true,
    ),
  ];

  @override
  Future<List<DevOpsAlert>> getAlerts() async => List.unmodifiable(_alerts);

  @override
  Future<String> acknowledgeAlert(String alertId) async {
    final index = _alerts.indexWhere((alert) => alert.id == alertId);
    if (index < 0 || _alerts[index].acknowledged) {
      return 'Acknowledgement unavailable for alert $alertId.';
    }

    final alert = _alerts[index];
    _alerts[index] = DevOpsAlert(
      id: alert.id,
      title: alert.title,
      message: alert.message,
      service: alert.service,
      severity: alert.severity,
      createdAt: alert.createdAt,
      acknowledged: true,
    );
    return 'Alert $alertId acknowledged.';
  }

  @override
  Future<List<LogEntry>> getLogs({
    String? service,
    String? level,
    String? q,
  }) async {
    final serviceFilter = service?.trim().toLowerCase();
    final levelFilter = level?.trim().toLowerCase();
    final queryFilter = q?.trim().toLowerCase();
    return _logs
        .where((entry) =>
            (serviceFilter == null ||
                serviceFilter.isEmpty ||
                entry.service.toLowerCase() == serviceFilter) &&
            (levelFilter == null ||
                levelFilter.isEmpty ||
                entry.level.name == levelFilter) &&
            (queryFilter == null ||
                queryFilter.isEmpty ||
                entry.message.toLowerCase().contains(queryFilter)))
        .toList(growable: false);
  }

  late final List<LogEntry> _logs = [
    LogEntry(
      id: 'log-901',
      service: 'orders',
      level: LogLevel.warning,
      message: 'Request latency above threshold: 248ms',
      timestamp: _now.subtract(const Duration(seconds: 18)),
    ),
    LogEntry(
      id: 'log-900',
      service: 'products',
      level: LogLevel.info,
      message: 'Health check completed successfully',
      timestamp: _now.subtract(const Duration(minutes: 1)),
    ),
    LogEntry(
      id: 'log-899',
      service: 'users',
      level: LogLevel.error,
      message: 'Token validation failed for an expired session',
      timestamp: _now.subtract(const Duration(minutes: 4)),
    ),
    LogEntry(
      id: 'log-898',
      service: 'orders',
      level: LogLevel.info,
      message: 'Order #1842 was created',
      timestamp: _now.subtract(const Duration(minutes: 7)),
    ),
    LogEntry(
      id: 'log-897',
      service: 'products',
      level: LogLevel.info,
      message: 'Database connection pool is ready',
      timestamp: _now.subtract(const Duration(minutes: 12)),
    ),
  ];

  @override
  Future<String> retryPipeline(String pipelineId) async {
    final index =
        _pipelines.indexWhere((pipeline) => pipeline.id == pipelineId);
    if (index < 0 || _pipelines[index].status != PipelineStatus.failed) {
      return 'Retry unavailable for pipeline $pipelineId.';
    }

    final pipeline = _pipelines[index];
    _pipelines[index] = Pipeline(
      id: pipeline.id,
      name: pipeline.name,
      branch: pipeline.branch,
      commitMessage: pipeline.commitMessage,
      status: PipelineStatus.running,
      updatedAt: DateTime.now(),
      duration: 'Queued',
      stages: [
        PipelineStage(
          name: 'test',
          status: PipelineStageStatus.running,
          duration: 'Running',
        ),
        ...pipeline.stages.skip(1).map(
              (stage) => PipelineStage(
                name: stage.name,
                status: PipelineStageStatus.pending,
                duration: 'Pending',
              ),
            ),
      ],
    );
    return 'Retry queued for pipeline $pipelineId.';
  }

  @override
  Future<String> rollbackDeployment(String deploymentId) async {
    final index =
        _deployments.indexWhere((deployment) => deployment.id == deploymentId);
    if (index < 0 || !isRollbackEligible(_deployments, _deployments[index])) {
      return 'Rollback unavailable for deployment $deploymentId.';
    }

    final target = _deployments[index];
    final restoredAt = DateTime.now();
    for (var itemIndex = 0; itemIndex < _deployments.length; itemIndex++) {
      final deployment = _deployments[itemIndex];
      if (deployment.service != target.service ||
          deployment.environment != target.environment) {
        continue;
      }

      if (itemIndex == index) {
        _deployments[itemIndex] = Deployment(
          id: deployment.id,
          service: deployment.service,
          version: deployment.version,
          environment: deployment.environment,
          status: DeploymentStatus.succeeded,
          deployedAt: restoredAt,
        );
      } else if (deployment.status == DeploymentStatus.succeeded) {
        _deployments[itemIndex] = Deployment(
          id: deployment.id,
          service: deployment.service,
          version: deployment.version,
          environment: deployment.environment,
          status: DeploymentStatus.rolledBack,
          deployedAt: deployment.deployedAt,
        );
      }
    }
    return 'Rollback completed. Restored ${target.service} ${target.version} '
        'to ${target.environment}.';
  }

  @override
  void dispose() {}
}
