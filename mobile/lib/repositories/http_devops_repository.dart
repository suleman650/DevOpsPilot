import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;

import '../config/app_config.dart';
import '../models/alert.dart';
import '../models/authenticated_user.dart';
import '../models/deployment.dart';
import '../models/log_entry.dart';
import '../models/pipeline.dart';
import '../models/service_health.dart';
import '../models/user_role.dart';
import 'devops_repository.dart';

class HttpDevOpsRepository implements DevOpsRepository {
  HttpDevOpsRepository({
    required AppConfig config,
    FlutterSecureStorage? secureStorage,
    http.Client? client,
  })  : _baseUrl = config.apiBaseUrl,
        _secureStorage = secureStorage ?? const FlutterSecureStorage(),
        _client = client ?? http.Client();

  static const _tokenKey = 'devopspilot_jwt';
  static const _requestTimeout = Duration(seconds: 15);

  final String _baseUrl;
  final FlutterSecureStorage _secureStorage;
  final http.Client _client;

  @override
  Future<AuthenticatedUser?> restoreSession() async {
    final token = await _secureStorage.read(key: _tokenKey);
    if (token == null || token.isEmpty) return null;

    try {
      final response = await _request('GET', '/users/me');
      return _parseUser(_decodeJson(response.body, 'session response'));
    } on ApiException catch (error) {
      if (error.statusCode == 401 || error.statusCode == 403) {
        await _secureStorage.delete(key: _tokenKey);
        return null;
      }
      rethrow;
    }
  }

  @override
  Future<AuthenticatedUser> login({
    required String email,
    required String password,
  }) async {
    final response = await _request(
      'POST',
      '/auth/login',
      authenticated: false,
      body: {'email': email.trim(), 'password': password},
    );
    final payload = _asObject(_decodeJson(response.body, 'login response'));
    final token = payload['token'];
    if (token is! String || token.isEmpty) {
      throw const FormatException('Login response did not contain a JWT.');
    }

    final user = _parseUser(payload);
    await _secureStorage.write(key: _tokenKey, value: token);
    return user;
  }

  @override
  Future<void> logout() => _secureStorage.delete(key: _tokenKey);

  @override
  Future<List<Pipeline>> getPipelines() {
    return _getList('/pipelines', _parsePipeline);
  }

  @override
  Future<Pipeline> getPipeline(String pipelineId) async {
    final response = await _request(
      'GET',
      '/pipelines/${Uri.encodeComponent(pipelineId)}',
    );
    return _parsePipeline(
      _asObject(_decodeJson(response.body, 'pipeline response')),
    );
  }

  @override
  Future<List<Deployment>> getDeployments() {
    return _getList('/deployments', _parseDeployment);
  }

  @override
  Future<List<ServiceHealth>> getServiceHealth() {
    return _getList('/services/health', _parseServiceHealth);
  }

  @override
  Future<List<DevOpsAlert>> getAlerts() {
    return _getList('/alerts', _parseAlert);
  }

  @override
  Future<String> acknowledgeAlert(String alertId) async {
    final response = await _request(
      'POST',
      '/alerts/${Uri.encodeComponent(alertId)}/ack',
    );
    return _actionMessage(response, 'Alert acknowledgement accepted.');
  }

  @override
  Future<List<LogEntry>> getLogs({
    String? service,
    String? level,
    String? q,
  }) {
    final query = <String, String>{
      if (service != null && service.trim().isNotEmpty)
        'service': service.trim(),
      if (level != null && level.trim().isNotEmpty) 'level': level.trim(),
      if (q != null && q.trim().isNotEmpty) 'q': q.trim(),
    };
    final queryString =
        query.isEmpty ? '' : '?${Uri(queryParameters: query).query}';
    return _getList('/logs$queryString', _parseLogEntry);
  }

  @override
  Future<String> retryPipeline(String pipelineId) async {
    final response = await _request(
      'POST',
      '/pipelines/${Uri.encodeComponent(pipelineId)}/retry',
    );
    return _actionMessage(response, 'Retry request accepted.');
  }

  @override
  Future<String> rollbackDeployment(String deploymentId) async {
    final response = await _request(
      'POST',
      '/deployments/${Uri.encodeComponent(deploymentId)}/rollback',
    );
    return _actionMessage(response, 'Rollback request accepted.');
  }

  Future<List<T>> _getList<T>(
    String path,
    T Function(Map<String, dynamic>) parse,
  ) async {
    final response = await _request('GET', path);
    final payload = _decodeJson(response.body, path);
    if (payload is! List) {
      throw FormatException('$path response must be a JSON array.');
    }

    return payload
        .map((item) => parse(_asObject(item, context: path)))
        .toList(growable: false);
  }

  Future<http.Response> _request(
    String method,
    String path, {
    Object? body,
    bool authenticated = true,
  }) async {
    final headers = <String, String>{'Accept': 'application/json'};
    if (body != null) headers['Content-Type'] = 'application/json';
    if (authenticated) {
      final token = await _secureStorage.read(key: _tokenKey);
      if (token == null || token.isEmpty) {
        throw const ApiException(401, 'Please sign in again.');
      }
      headers['Authorization'] = 'Bearer $token';
    }

    final request = http.Request(method, _endpoint(path))
      ..headers.addAll(headers);
    if (body != null) request.body = jsonEncode(body);

    final streamedResponse =
        await _client.send(request).timeout(_requestTimeout);
    final response = await http.Response.fromStream(streamedResponse)
        .timeout(_requestTimeout);
    if (response.statusCode < 200 || response.statusCode >= 300) {
      if (response.statusCode == 401 && authenticated) {
        await _secureStorage.delete(key: _tokenKey);
      }
      throw ApiException(
        response.statusCode,
        _errorMessage(response),
      );
    }
    return response;
  }

  Uri _endpoint(String path) {
    final cleanBase = _baseUrl.replaceFirst(RegExp(r'/+$'), '');
    final cleanPath = path.replaceFirst(RegExp(r'^/+'), '');
    return Uri.parse('$cleanBase/$cleanPath');
  }

  String _actionMessage(http.Response response, String fallback) {
    if (response.body.isEmpty) return fallback;
    final payload = _decodeJson(response.body, 'action response');
    if (payload is Map<String, dynamic>) {
      final message = payload['message'];
      if (message is String && message.trim().isNotEmpty) {
        return message;
      }
    }
    return fallback;
  }

  String _errorMessage(http.Response response) {
    if (response.body.isNotEmpty) {
      try {
        final payload = jsonDecode(response.body);
        if (payload is Map<String, dynamic>) {
          final error = payload['error'];
          if (error is Map<String, dynamic>) {
            final message = error['message'];
            if (message is String && message.isNotEmpty) return message;
          }
          final message = payload['message'];
          if (message is String && message.isNotEmpty) return message;
        }
      } on FormatException {
        return 'The server returned HTTP ${response.statusCode}.';
      }
    }
    return 'The server returned HTTP ${response.statusCode}.';
  }

  Object? _decodeJson(String body, String context) {
    if (body.isEmpty) {
      throw FormatException('$context was empty.');
    }
    try {
      return jsonDecode(body);
    } on FormatException {
      throw FormatException('$context was not valid JSON.');
    }
  }

  Map<String, dynamic> _asObject(
    Object? value, {
    String context = 'response',
  }) {
    if (value is Map<String, dynamic>) return value;
    throw FormatException('$context must be a JSON object.');
  }

  AuthenticatedUser _parseUser(Object? value) {
    final payload = _asObject(value);
    final userValue = payload['user'] ?? payload;
    final user = _asObject(userValue, context: 'user');
    final roleValue = _requiredString(user, 'role').toLowerCase();
    final role = switch (roleValue) {
      'admin' => UserRole.admin,
      'viewer' => UserRole.viewer,
      _ => throw FormatException('Unsupported user role: $roleValue'),
    };

    return AuthenticatedUser(
      id: _requiredId(user, 'id'),
      email: _requiredString(user, 'email'),
      role: role,
    );
  }

  Pipeline _parsePipeline(Map<String, dynamic> json) {
    final status = switch (_requiredString(json, 'status').toLowerCase()) {
      'succeeded' => PipelineStatus.succeeded,
      'running' => PipelineStatus.running,
      'failed' => PipelineStatus.failed,
      final value => throw FormatException('Unknown pipeline status: $value'),
    };
    final stagesValue = json['stages'];
    if (stagesValue is! List) {
      throw const FormatException('stages must be a JSON array.');
    }
    final stages = stagesValue
        .map((stage) => _parsePipelineStage(
              _asObject(stage, context: 'pipeline stage'),
            ))
        .toList(growable: false);
    const expectedStageNames = ['test', 'build', 'scan', 'registry', 'deploy'];
    if (stages.length != expectedStageNames.length ||
        stages.map((stage) => stage.name).join(',') !=
            expectedStageNames.join(',')) {
      throw const FormatException(
        'stages must contain test, build, scan, registry, and deploy in order.',
      );
    }

    return Pipeline(
      id: _requiredId(json, 'id'),
      name: _requiredString(json, 'name'),
      branch: _requiredString(json, 'branch'),
      commitMessage: _requiredString(json, 'commitMessage'),
      status: status,
      updatedAt: _requiredDateTime(json, 'updatedAt'),
      duration: _requiredString(json, 'duration'),
      stages: stages,
    );
  }

  PipelineStage _parsePipelineStage(Map<String, dynamic> json) {
    final status = switch (_requiredString(json, 'status').toLowerCase()) {
      'succeeded' => PipelineStageStatus.succeeded,
      'running' => PipelineStageStatus.running,
      'failed' => PipelineStageStatus.failed,
      'pending' => PipelineStageStatus.pending,
      'skipped' => PipelineStageStatus.skipped,
      final value =>
        throw FormatException('Unknown pipeline stage status: $value'),
    };
    return PipelineStage(
      name: _requiredString(json, 'name'),
      status: status,
      duration: _requiredString(json, 'duration'),
    );
  }

  Deployment _parseDeployment(Map<String, dynamic> json) {
    final status = switch (_requiredString(json, 'status').toLowerCase()) {
      'succeeded' => DeploymentStatus.succeeded,
      'inprogress' => DeploymentStatus.inProgress,
      'failed' => DeploymentStatus.failed,
      'rolledback' => DeploymentStatus.rolledBack,
      final value => throw FormatException('Unknown deployment status: $value'),
    };
    return Deployment(
      id: _requiredId(json, 'id'),
      service: _requiredString(json, 'service'),
      version: _requiredString(json, 'version'),
      environment: _requiredString(json, 'environment'),
      status: status,
      deployedAt: _requiredDateTime(json, 'deployedAt'),
    );
  }

  ServiceHealth _parseServiceHealth(Map<String, dynamic> json) {
    final status = switch (_requiredString(json, 'status').toLowerCase()) {
      'healthy' => ServiceStatus.healthy,
      'degraded' => ServiceStatus.degraded,
      'down' => ServiceStatus.down,
      final value => throw FormatException('Unknown service status: $value'),
    };
    final latency = json['latencyMs'];
    if (latency is! num || !latency.isFinite || latency < 0) {
      throw const FormatException('latencyMs must be a non-negative number.');
    }
    final replicas = json['replicas'];
    if (replicas is! int || replicas < 0) {
      throw const FormatException('replicas must be a non-negative integer.');
    }
    return ServiceHealth(
      name: _requiredString(json, 'name'),
      status: status,
      latencyMs: latency.round(),
      uptime: _requiredString(json, 'uptime'),
      replicas: replicas,
      lastRestart: _requiredDateTime(json, 'lastRestart'),
      cpuHistory: _requiredPercentHistory(json, 'cpuHistory'),
      memoryHistory: _requiredPercentHistory(json, 'memoryHistory'),
      lastChecked: _requiredDateTime(json, 'lastChecked'),
    );
  }

  List<double> _requiredPercentHistory(
    Map<String, dynamic> json,
    String key,
  ) {
    final value = json[key];
    if (value is! List || value.isEmpty) {
      throw FormatException('$key must be a non-empty array of percentages.');
    }
    return value.map((sample) {
      if (sample is! num || !sample.isFinite || sample < 0 || sample > 100) {
        throw FormatException('$key values must be between 0 and 100.');
      }
      return sample.toDouble();
    }).toList(growable: false);
  }

  DevOpsAlert _parseAlert(Map<String, dynamic> json) {
    final severity = switch (_requiredString(json, 'severity').toLowerCase()) {
      'info' => AlertSeverity.info,
      'warning' => AlertSeverity.warning,
      'critical' => AlertSeverity.critical,
      final value => throw FormatException('Unknown alert severity: $value'),
    };
    return DevOpsAlert(
      id: _requiredId(json, 'id'),
      title: _requiredString(json, 'title'),
      message: _requiredString(json, 'message'),
      service: _requiredString(json, 'service'),
      severity: severity,
      createdAt: _requiredDateTime(json, 'createdAt'),
      acknowledged: _requiredBool(json, 'acknowledged'),
    );
  }

  LogEntry _parseLogEntry(Map<String, dynamic> json) {
    final level = switch (_requiredString(json, 'level').toLowerCase()) {
      'info' => LogLevel.info,
      'warning' => LogLevel.warning,
      'error' => LogLevel.error,
      final value => throw FormatException('Unknown log level: $value'),
    };
    return LogEntry(
      id: _requiredId(json, 'id'),
      service: _requiredString(json, 'service'),
      level: level,
      message: _requiredString(json, 'message'),
      timestamp: _requiredDateTime(json, 'timestamp'),
    );
  }

  String _requiredString(Map<String, dynamic> json, String key) {
    final value = json[key];
    if (value is String && value.isNotEmpty) return value;
    throw FormatException('$key must be a non-empty string.');
  }

  String _requiredId(Map<String, dynamic> json, String key) {
    final value = json[key];
    if (value is String && value.isNotEmpty) return value;
    if (value is num) return value.toString();
    throw FormatException('$key must be a non-empty string or number.');
  }

  bool _requiredBool(Map<String, dynamic> json, String key) {
    final value = json[key];
    if (value is bool) return value;
    throw FormatException('$key must be a boolean.');
  }

  DateTime _requiredDateTime(Map<String, dynamic> json, String key) {
    final value = json[key];
    if (value is! String) {
      throw FormatException('$key must be an ISO-8601 timestamp.');
    }
    final parsed = DateTime.tryParse(value);
    if (parsed == null) {
      throw FormatException('$key must be an ISO-8601 timestamp.');
    }
    return parsed;
  }

  @override
  void dispose() {
    _client.close();
  }
}

class ApiException implements Exception {
  const ApiException(this.statusCode, this.message);

  final int statusCode;
  final String message;

  @override
  String toString() => message;
}
