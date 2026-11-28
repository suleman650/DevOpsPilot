import 'package:material_ui/material_ui.dart';

class LoadingSkeleton extends StatelessWidget {
  const LoadingSkeleton({
    this.itemCount = 3,
    super.key,
  });

  final int itemCount;

  @override
  Widget build(BuildContext context) {
    final color = Theme.of(context).colorScheme.surfaceContainerHighest;
    return ExcludeSemantics(
      child: Column(
        children: List.generate(
          itemCount,
          (_) => Card(
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Row(
                children: [
                  _SkeletonBlock(color: color, width: 42, height: 42, circle: true),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _SkeletonBlock(color: color, width: 150, height: 14),
                        const SizedBox(height: 10),
                        _SkeletonBlock(
                          color: color,
                          width: double.infinity,
                          height: 10,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _SkeletonBlock extends StatelessWidget {
  const _SkeletonBlock({
    required this.color,
    required this.width,
    required this.height,
    this.circle = false,
  });

  final Color color;
  final double width;
  final double height;
  final bool circle;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(circle ? height / 2 : 8),
      ),
    );
  }
}
