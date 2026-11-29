import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'app.dart';
import 'config/app_config.dart';
import 'providers/devops_provider.dart';
import 'repositories/http_devops_repository.dart';
import 'repositories/mock_devops_repository.dart';
import 'theme/app_theme.dart';
import 'widgets/app_splash_screen.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const DevOpsPilotBootstrap());
}

class DevOpsPilotBootstrap extends StatefulWidget {
  const DevOpsPilotBootstrap({super.key});

  @override
  State<DevOpsPilotBootstrap> createState() => _DevOpsPilotBootstrapState();
}

class _DevOpsPilotBootstrapState extends State<DevOpsPilotBootstrap> {
  late Future<AppConfig> _configFuture;

  @override
  void initState() {
    super.initState();
    _configFuture = AppConfig.load();
  }

  void _reloadConfig() {
    setState(() => _configFuture = AppConfig.load());
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<AppConfig>(
      future: _configFuture,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return _BootstrapStatus(
            title: 'Configuration error',
            message: snapshot.error.toString(),
            onRetry: _reloadConfig,
          );
        }
        if (!snapshot.hasData) {
          return const _BootstrapStatus(
            title: 'Starting DevOpsPilot',
            message: 'Loading app configuration…',
            isLoading: true,
          );
        }

        return ChangeNotifierProvider(
          create: (_) => DevOpsProvider(
            repository: HttpDevOpsRepository(config: snapshot.data!),
            demoRepository: MockDevOpsRepository(),
          )..initialize(),
          child: const DevOpsPilotApp(),
        );
      },
    );
  }
}

class _BootstrapStatus extends StatelessWidget {
  const _BootstrapStatus({
    required this.title,
    required this.message,
    this.isLoading = false,
    this.onRetry,
  });

  final String title;
  final String message;
  final bool isLoading;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'DevOpsPilot',
      debugShowCheckedModeBanner: false,
      home: AppSplashScreen(
        title: title,
        message: message,
        isLoading: isLoading,
        onRetry: onRetry,
      ),
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
    );
  }
}
