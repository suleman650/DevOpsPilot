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

bool isCurrentDeployment(
  Iterable<Deployment> deployments,
  Deployment deployment,
) {
  Deployment? current;
  for (final candidate in deployments) {
    if (candidate.service != deployment.service ||
        candidate.environment != deployment.environment ||
        candidate.status != DeploymentStatus.succeeded) {
      continue;
    }
    if (current == null || candidate.deployedAt.isAfter(current.deployedAt)) {
      current = candidate;
    }
  }
  return current?.id == deployment.id;
}

bool isRollbackEligible(
  Iterable<Deployment> deployments,
  Deployment deployment,
) {
  final isDeployedVersion = deployment.status == DeploymentStatus.succeeded ||
      deployment.status == DeploymentStatus.rolledBack;
  return isDeployedVersion && !isCurrentDeployment(deployments, deployment);
}
