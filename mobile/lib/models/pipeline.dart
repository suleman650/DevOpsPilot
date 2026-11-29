enum PipelineStatus { succeeded, running, failed }

extension PipelineStatusLabel on PipelineStatus {
  String get label => switch (this) {
        PipelineStatus.succeeded => 'Succeeded',
        PipelineStatus.running => 'Running',
        PipelineStatus.failed => 'Failed',
      };
}

enum PipelineStageStatus { succeeded, running, failed, pending, skipped }

class PipelineStage {
  const PipelineStage({
    required this.name,
    required this.status,
    required this.duration,
  });

  final String name;
  final PipelineStageStatus status;
  final String duration;
}

class Pipeline {
  const Pipeline({
    required this.id,
    required this.name,
    required this.branch,
    required this.commitMessage,
    required this.status,
    required this.updatedAt,
    required this.duration,
    required this.stages,
  });

  final String id;
  final String name;
  final String branch;
  final String commitMessage;
  final PipelineStatus status;
  final DateTime updatedAt;
  final String duration;
  final List<PipelineStage> stages;
}
