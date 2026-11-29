import 'package:material_ui/material_ui.dart';

class AppBrandMark extends StatelessWidget {
  const AppBrandMark({
    this.size = 64,
    super.key,
  });

  final double size;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: colorScheme.primary,
        borderRadius: BorderRadius.circular(size * 0.3),
      ),
      child: Icon(
        Icons.rocket_launch_rounded,
        color: colorScheme.onPrimary,
        size: size * 0.52,
      ),
    );
  }
}
