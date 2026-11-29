import 'package:flutter/foundation.dart';

import '../models/alert.dart';
import '../models/authenticated_user.dart';
import '../models/deployment.dart';
import '../models/log_entry.dart';
import '../models/pipeline.dart';
import '../models/service_health.dart';
import '../models/user_role.dart';
import '../repositories/devops_repository.dart';

class DevOpsProvider extends ChangeNotifier {
  DevOpsProvider({
    required DevOpsRepository repository,
    DevOpsRepository? demoRepository,
  })  : _apiRepository = repository,
        _demoRepository = demoRepository ?? repository,
        _repository = repository;

  final DevOpsRepository _apiRepository;
  final DevOpsRepository _demoRepository;
  DevOpsRepository _repository;

  bool isAuthenticated = false;
  bool isInitializing = true;
  bool isLoading = false;
  bool isDemoMode = false;
  String? errorMessage;
  String? loginError;
  AuthenticatedUser? currentUser;

  UserRole? get role => currentUser?.role;

  bool get isAdmin => role == UserRole.admin;

  void clearLoginMessages() {
    if (loginError == null && errorMessage == null) return;
    loginError = null;
    errorMessage = null;
    notifyListeners();
  }

  List<Pipeline> pipelines = const [];
  List<Deployment> deployments = const [];
  List<ServiceHealth> services = const [];
  List<DevOpsAlert> alerts = const [];
  List<LogEntry> logs = const [];

  Future<void> initialize() async {
    isLoading = true;
    notifyListeners();

    try {
      currentUser = await _repository.restoreSession();
      if (currentUser != null) {
        isAuthenticated = true;
        try {
          await _loadMonitoringData();
        } on Exception catch (error) {
          errorMessage = 'Could not load monitoring data: $error';
        }
      }
    } on Exception catch (error) {
      errorMessage = 'Could not restore the saved session: $error';
    } finally {
      isLoading = false;
      isInitializing = false;
      notifyListeners();
    }
  }

  Future<void> signIn({
    required String email,
    required String password,
  }) async {
    _repository = _apiRepository;
    isDemoMode = false;
    isLoading = true;
    errorMessage = null;
    loginError = null;
    notifyListeners();

    try {
      currentUser = await _repository.login(email: email, password: password);
      isAuthenticated = true;
      try {
        await _loadMonitoringData();
      } on Exception catch (error) {
        errorMessage = 'Signed in, but could not load monitoring data: $error';
      }
    } on Exception catch (error) {
      currentUser = null;
      isAuthenticated = false;
      loginError = 'Sign in failed: $error';
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  Future<void> enterDemoMode({required UserRole role}) async {
    _repository = _demoRepository;
    isDemoMode = true;
    isLoading = true;
    errorMessage = null;
    loginError = null;
    notifyListeners();

    currentUser = AuthenticatedUser(
      id: 'demo-${role.name}',
      email: '${role.name}@devopspilot.local',
      role: role,
    );
    isAuthenticated = true;

    try {
      await _loadMonitoringData();
    } on Exception catch (error) {
      errorMessage = 'Could not load demo data: $error';
    } finally {
      isLoading = false;
      isInitializing = false;
      notifyListeners();
    }
  }

  Future<void> signOut() async {
    isLoading = true;
    errorMessage = null;
    loginError = null;
    notifyListeners();

    try {
      await _repository.logout();
      loginError = null;
    } on Exception catch (error) {
      loginError = 'Could not clear the saved sign-in: $error';
    } finally {
      _repository = _apiRepository;
      isDemoMode = false;
      currentUser = null;
      isAuthenticated = false;
      isLoading = false;
      notifyListeners();
    }
  }

  Future<void> refresh() async {
    if (!isAuthenticated) return;

    isLoading = true;
    errorMessage = null;
    notifyListeners();

    try {
      await _loadMonitoringData();
    } on Exception catch (error) {
      errorMessage = 'Could not load monitoring data: $error';
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  Future<void> _loadMonitoringData() async {
    final loadedPipelines = await _repository.getPipelines();
    final loadedDeployments = await _repository.getDeployments();
    final loadedServices = await _repository.getServiceHealth();
    final loadedAlerts = await _repository.getAlerts();
    final loadedLogs = await _repository.getLogs();

    pipelines = loadedPipelines;
    deployments = loadedDeployments;
    services = loadedServices;
    alerts = loadedAlerts;
    logs = loadedLogs;
  }

  Future<String> retryPipeline(String pipelineId) async {
    if (!isAdmin) return 'Retry denied: admin access is required.';

    final index = pipelines.indexWhere((item) => item.id == pipelineId);
    if (index < 0 || pipelines[index].status != PipelineStatus.failed) {
      return 'Retry unavailable: pipeline is not failed.';
    }

    isLoading = true;
    errorMessage = null;
    notifyListeners();
    try {
      final result = await _repository.retryPipeline(pipelineId);
      try {
        pipelines = await _repository.getPipelines();
      } on Exception catch (error) {
        errorMessage =
            'Retry completed, but pipelines could not be refreshed: $error';
      }
      return result;
    } on Exception catch (error) {
      errorMessage = 'Retry failed: $error';
      rethrow;
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  Future<String> rollbackDeployment(String deploymentId) async {
    if (!isAdmin) return 'Rollback denied: admin access is required.';

    final index = deployments.indexWhere((item) => item.id == deploymentId);
    if (index < 0 || !isRollbackEligible(deployments, deployments[index])) {
      return 'Rollback unavailable: deployment is not eligible.';
    }

    isLoading = true;
    errorMessage = null;
    notifyListeners();
    try {
      final result = await _repository.rollbackDeployment(deploymentId);
      try {
        deployments = await _repository.getDeployments();
      } on Exception catch (error) {
        errorMessage =
            'Rollback completed, but deployments could not be refreshed: $error';
      }
      return result;
    } on Exception catch (error) {
      errorMessage = 'Rollback failed: $error';
      rethrow;
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  Future<String> acknowledgeAlert(String alertId) async {
    if (!isAdmin) return 'Acknowledgement denied: admin access is required.';

    final index = alerts.indexWhere((item) => item.id == alertId);
    if (index < 0 || alerts[index].acknowledged) {
      return 'Acknowledgement unavailable for alert $alertId.';
    }

    isLoading = true;
    errorMessage = null;
    notifyListeners();
    try {
      final result = await _repository.acknowledgeAlert(alertId);
      try {
        alerts = await _repository.getAlerts();
      } on Exception catch (error) {
        errorMessage =
            'Acknowledgement completed, but alerts could not be refreshed: $error';
      }
      return result;
    } on Exception catch (error) {
      errorMessage = 'Acknowledgement failed: $error';
      rethrow;
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _apiRepository.dispose();
    if (!identical(_demoRepository, _apiRepository)) {
      _demoRepository.dispose();
    }
    super.dispose();
  }
}
