import 'package:material_ui/material_ui.dart';

class ThemeToggleButton extends StatelessWidget {
  const ThemeToggleButton({
    required this.isDarkMode,
    required this.onPressed,
    super.key,
  });

  final bool isDarkMode;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: isDarkMode ? 'Switch to light mode' : 'Switch to dark mode',
      onPressed: onPressed,
      icon: Icon(isDarkMode ? Icons.light_mode_outlined : Icons.dark_mode_outlined),
    );
  }
}
