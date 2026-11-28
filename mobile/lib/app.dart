import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'providers/devops_provider.dart';
import 'screens/dashboard_shell.dart';
import 'screens/login_screen.dart';
import 'theme/app_theme.dart';
import 'widgets/loading_skeleton.dart';

class DevOpsPilotApp extends StatefulWidget {
  const DevOpsPilotApp({super.key});

  @override
  State<DevOpsPilotApp> createState() => _DevOpsPilotAppState();
}

class _DevOpsPilotAppState extends State<DevOpsPilotApp> {
  ThemeMode _themeMode = ThemeMode.light;

  void _toggleTheme() {
    setState(() {
      _themeMode =
          _themeMode == ThemeMode.dark ? ThemeMode.light : ThemeMode.dark;
    });
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'DevOpsPilot',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: _themeMode,
      home: Consumer<DevOpsProvider>(
        builder: (context, provider, _) {
          if (provider.isInitializing) {
            return const Scaffold(
              body: SafeArea(
                child: Padding(
                  padding: EdgeInsets.all(20),
                  child: LoadingSkeleton(),
                ),
              ),
            );
          }
          return provider.isAuthenticated
              ? DashboardShell(
                  isDarkMode: _themeMode == ThemeMode.dark,
                  onToggleTheme: _toggleTheme,
                )
              : LoginScreen(
                  isDarkMode: _themeMode == ThemeMode.dark,
                  onToggleTheme: _toggleTheme,
                );
        },
      ),
    );
  }
}
