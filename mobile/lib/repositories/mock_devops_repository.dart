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
      status: PipelineStatus.succeeded,
      updatedAt: _now.subtract(const Duration(minutes: 8)),
      duration: '2m 14s',
    ),
    Pipeline(
      id: 'pipe-1047',
      name: 'API integration tests',
      branch: 'feature/alerts',
      status: PipelineStatus.running,
      updatedAt: _now.subtract(const Duration(minutes: 2)),
      duration: 'Running',
    ),
    Pipeline(
      id: 'pipe-1046',
      name: 'Mobile build',
      branch: 'main',
      status: PipelineStatus.failed,
      updatedAt: _now.subtract(const Duration(hours: 1)),
      duration: '4m 02s',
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
  Future<List<Deployment>> getDeployments() async =>
      List.unmodifiable(_deployments);

  @override
  Future<List<ServiceHealth>> getServiceHealth() async => [
        ServiceHealth(
          name: 'Users API',
          status: ServiceStatus.healthy,
          latencyMs: 42,
          uptime: '99.98%',
          lastChecked: _now.subtract(const Duration(seconds: 12)),
        ),
        ServiceHealth(
          name: 'Products API',
          status: ServiceStatus.healthy,
          latencyMs: 56,
          uptime: '99.95%',
          lastChecked: _now.subtract(const Duration(seconds: 9)),
        ),
        ServiceHealth(
          name: 'Orders API',
          status: ServiceStatus.degraded,
          latencyMs: 248,
          uptime: '98.72%',
          lastChecked: _now.subtract(const Duration(seconds: 5)),
        ),
      ];

  @override
  Future<List<DevOpsAlert>> getAlerts() async => [
        DevOpsAlert(
          id: 'alert-510',
          title: 'Elevated response time',
          message: 'Orders API is responding slower than its 200 ms target.',
          service: 'Orders API',
          severity: AlertSeverity.warning,
          createdAt: _now.subtract(const Duration(minutes: 3)),
        ),
        DevOpsAlert(
          id: 'alert-509',
          title: 'Pipeline failed',
          message: 'The latest mobile build failed during the test stage.',
          service: 'Mobile build',
          severity: AlertSeverity.critical,
          createdAt: _now.subtract(const Duration(hours: 1)),
        ),
        DevOpsAlert(
          id: 'alert-508',
          title: 'Deployment completed',
          message: 'Products API v1.8.2 is now running in production.',
          service: 'Products API',
          severity: AlertSeverity.info,
          createdAt: _now.subtract(const Duration(hours: 2)),
        ),
      ];

  @override
  Future<List<LogEntry>> getLogs() async => [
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
      status: PipelineStatus.running,
      updatedAt: DateTime.now(),
      duration: 'Queued',
    );
    return 'Retry queued for pipeline $pipelineId.';
  }

  @override
  Future<String> rollbackDeployment(String deploymentId) async {
    final index =
        _deployments.indexWhere((deployment) => deployment.id == deploymentId);
    if (index < 0 ||
        _deployments[index].status == DeploymentStatus.rolledBack) {
      return 'Rollback unavailable for deployment $deploymentId.';
    }

    final deployment = _deployments[index];
    _deployments[index] = Deployment(
      id: deployment.id,
      service: deployment.service,
      version: deployment.version,
      environment: deployment.environment,
      status: DeploymentStatus.rolledBack,
      deployedAt: DateTime.now(),
    );
    return 'Rollback completed for deployment $deploymentId.';
  }

  @override
  void dispose() {}
}
