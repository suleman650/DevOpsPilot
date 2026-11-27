import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'providers/devops_provider.dart';
import 'screens/dashboard_shell.dart';
import 'screens/login_screen.dart';

class DevOpsPilotApp extends StatelessWidget {
  const DevOpsPilotApp({super.key});

  @override
  Widget build(BuildContext context) {
    const seedColor = Color(0xFF2563EB);

    return MaterialApp(
      title: 'DevOpsPilot',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: seedColor,
          brightness: Brightness.light,
        ),
        scaffoldBackgroundColor: const Color(0xFFF5F7FB),
        cardTheme: CardThemeData(
          color: Colors.white,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
            side: const BorderSide(color: Color(0xFFE7EBF2)),
          ),
        ),
      ),
      home: Consumer<DevOpsProvider>(
        builder: (context, provider, _) {
          if (provider.isInitializing) {
            return const Scaffold(
              body: Center(child: CircularProgressIndicator()),
            );
          }
          return provider.isAuthenticated
              ? const DashboardShell()
              : const LoginScreen();
        },
      ),
    );
  }
}
