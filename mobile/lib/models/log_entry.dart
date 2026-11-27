enum LogLevel { info, warning, error }

extension LogLevelLabel on LogLevel {
  String get label => switch (this) {
        LogLevel.info => 'INFO',
        LogLevel.warning => 'WARN',
        LogLevel.error => 'ERROR',
      };
}

class LogEntry {
  const LogEntry({
    required this.id,
    required this.service,
    required this.level,
    required this.message,
    required this.timestamp,
  });

  final String id;
  final String service;
  final LogLevel level;
  final String message;
  final DateTime timestamp;
}
