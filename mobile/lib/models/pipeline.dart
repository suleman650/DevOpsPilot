enum PipelineStatus { succeeded, running, failed }

extension PipelineStatusLabel on PipelineStatus {
  String get label => switch (this) {
        PipelineStatus.succeeded => 'Succeeded',
        PipelineStatus.running => 'Running',
        PipelineStatus.failed => 'Failed',
      };
}

class Pipeline {
  const Pipeline({
    required this.id,
    required this.name,
    required this.branch,
    required this.status,
    required this.updatedAt,
    required this.duration,
  });

  final String id;
  final String name;
  final String branch;
  final PipelineStatus status;
  final DateTime updatedAt;
  final String duration;
}
