enum ServiceStatus { healthy, degraded, down }

extension ServiceStatusLabel on ServiceStatus {
  String get label => switch (this) {
        ServiceStatus.healthy => 'Healthy',
        ServiceStatus.degraded => 'Degraded',
        ServiceStatus.down => 'Down',
      };
}

class ServiceHealth {
  const ServiceHealth({
    required this.name,
    required this.status,
    required this.latencyMs,
    required this.uptime,
    required this.replicas,
    required this.lastRestart,
    required this.cpuHistory,
    required this.memoryHistory,
    required this.lastChecked,
  });

  final String name;
  final ServiceStatus status;
  final int latencyMs;
  final String uptime;
  final int replicas;
  final DateTime lastRestart;
  final List<double> cpuHistory;
  final List<double> memoryHistory;
  final DateTime lastChecked;
}
