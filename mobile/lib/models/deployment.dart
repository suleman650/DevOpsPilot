enum DeploymentStatus { succeeded, inProgress, failed, rolledBack }

extension DeploymentStatusLabel on DeploymentStatus {
  String get label => switch (this) {
        DeploymentStatus.succeeded => 'Deployed',
        DeploymentStatus.inProgress => 'In progress',
        DeploymentStatus.failed => 'Failed',
        DeploymentStatus.rolledBack => 'Rolled back',
      };
}

class Deployment {
  const Deployment({
    required this.id,
    required this.service,
    required this.version,
    required this.environment,
    required this.status,
    required this.deployedAt,
  });

  final String id;
  final String service;
  final String version;
  final String environment;
  final DeploymentStatus status;
  final DateTime deployedAt;
}
