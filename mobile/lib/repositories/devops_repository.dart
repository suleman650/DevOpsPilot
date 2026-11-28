import '../models/alert.dart';
import '../models/authenticated_user.dart';
import '../models/deployment.dart';
import '../models/log_entry.dart';
import '../models/pipeline.dart';
import '../models/service_health.dart';

abstract interface class DevOpsRepository {
  Future<AuthenticatedUser?> restoreSession();

  Future<AuthenticatedUser> login({
    required String email,
    required String password,
  });

  Future<void> logout();

  Future<List<Pipeline>> getPipelines();

  Future<Pipeline> getPipeline(String pipelineId);

  Future<List<Deployment>> getDeployments();

  Future<List<ServiceHealth>> getServiceHealth();

  Future<List<DevOpsAlert>> getAlerts();

  Future<String> acknowledgeAlert(String alertId);

  Future<List<LogEntry>> getLogs({
    String? service,
    String? level,
    String? q,
  });

  Future<String> retryPipeline(String pipelineId);

  Future<String> rollbackDeployment(String deploymentId);

  void dispose();
}
