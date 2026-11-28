import 'package:material_ui/material_ui.dart';

enum StatusTone { success, failed, running, pending, warning, info }

class StatusColors extends ThemeExtension<StatusColors> {
  const StatusColors({
    required this.success,
    required this.failed,
    required this.running,
    required this.pending,
    required this.warning,
    required this.info,
  });

  final Color success;
  final Color failed;
  final Color running;
  final Color pending;
  final Color warning;
  final Color info;

  Color forTone(StatusTone tone) => switch (tone) {
        StatusTone.success => success,
        StatusTone.failed => failed,
        StatusTone.running => running,
        StatusTone.pending => pending,
        StatusTone.warning => warning,
        StatusTone.info => info,
      };

  @override
  StatusColors copyWith({
    Color? success,
    Color? failed,
    Color? running,
    Color? pending,
    Color? warning,
    Color? info,
  }) {
    return StatusColors(
      success: success ?? this.success,
      failed: failed ?? this.failed,
      running: running ?? this.running,
      pending: pending ?? this.pending,
      warning: warning ?? this.warning,
      info: info ?? this.info,
    );
  }

  @override
  StatusColors lerp(covariant StatusColors? other, double t) {
    if (other == null) return this;
    return StatusColors(
      success: Color.lerp(success, other.success, t)!,
      failed: Color.lerp(failed, other.failed, t)!,
      running: Color.lerp(running, other.running, t)!,
      pending: Color.lerp(pending, other.pending, t)!,
      warning: Color.lerp(warning, other.warning, t)!,
      info: Color.lerp(info, other.info, t)!,
    );
  }
}
