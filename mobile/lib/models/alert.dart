enum AlertSeverity { info, warning, critical }

extension AlertSeverityLabel on AlertSeverity {
  String get label => switch (this) {
        AlertSeverity.info => 'Info',
        AlertSeverity.warning => 'Warning',
        AlertSeverity.critical => 'Critical',
      };
}

class DevOpsAlert {
  const DevOpsAlert({
    required this.id,
    required this.title,
    required this.message,
    required this.service,
    required this.severity,
    required this.createdAt,
    required this.acknowledged,
  });

  final String id;
  final String title;
  final String message;
  final String service;
  final AlertSeverity severity;
  final DateTime createdAt;
  final bool acknowledged;
}
