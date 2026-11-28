import 'package:devopspilot_app/app.dart';
import 'package:devopspilot_app/models/alert.dart';
import 'package:devopspilot_app/models/authenticated_user.dart';
import 'package:devopspilot_app/models/deployment.dart';
import 'package:devopspilot_app/models/log_entry.dart';
import 'package:devopspilot_app/models/pipeline.dart';
import 'package:devopspilot_app/models/service_health.dart';
import 'package:devopspilot_app/models/user_role.dart';
import 'package:devopspilot_app/providers/devops_provider.dart';
import 'package:devopspilot_app/repositories/devops_repository.dart';
import 'package:devopspilot_app/repositories/mock_devops_repository.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

void main() {
  test('mock repository returns complete API-contract models', () async {
    final repository = MockDevOpsRepository(
      now: DateTime.utc(2026, 11, 28, 11, 30),
    );

    final pipelines = await repository.getPipelines();
    expect(
      pipelines.every(
        (pipeline) =>
            pipeline.stages.map((stage) => stage.name).join(',') ==
            'test,build,scan,registry,deploy',
      ),
      isTrue,
    );
    expect(
      await repository.getPipeline('pipe-1048'),
      same(pipelines.first),
    );

    final filteredLogs = await repository.getLogs(
      service: 'orders',
      level: 'warning',
      q: 'LATENCY',
    );
    expect(filteredLogs.map((entry) => entry.id), ['log-901']);

    await repository.acknowledgeAlert('alert-510');
    final acknowledged = (await repository.getAlerts())
        .firstWhere((alert) => alert.id == 'alert-510');
    expect(acknowledged.acknowledged, isTrue);
    repository.dispose();
  });

  testWidgets('signs in and opens the dashboard', (tester) async {
    final provider = DevOpsProvider(repository: _TestRepository());
    await provider.initialize();

    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: provider,
        child: const DevOpsPilotApp(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Welcome to DevOpsPilot'), findsOneWidget);

    await tester.enterText(
      find.byType(TextFormField).at(0),
      'admin@example.com',
    );
    await tester.enterText(find.byType(TextFormField).at(1), 'password');
    await tester.tap(find.text('Sign in'));
    await tester.pumpAndSettle();

    expect(find.text('Your platform at a glance'), findsOneWidget);
    expect(find.text('Admin'), findsOneWidget);
  });

  testWidgets('theme toggle switches between light and dark modes',
      (tester) async {
    final provider = DevOpsProvider(repository: _TestRepository());
    await provider.initialize();

    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: provider,
        child: const DevOpsPilotApp(),
      ),
    );
    await tester.pumpAndSettle();

    expect(tester.widget<MaterialApp>(find.byType(MaterialApp)).themeMode,
        ThemeMode.light);
    await tester.tap(find.byTooltip('Switch to dark mode'));
    await tester.pumpAndSettle();
    expect(tester.widget<MaterialApp>(find.byType(MaterialApp)).themeMode,
        ThemeMode.dark);
  });

  testWidgets('dashboard switches navigation layouts without overflow',
      (tester) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final provider = DevOpsProvider(
      repository: _TestRepository(),
      demoRepository: MockDevOpsRepository(),
    );
    await provider.initialize();
    await provider.enterDemoMode(role: UserRole.viewer);

    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: provider,
        child: const DevOpsPilotApp(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(NavigationBar), findsOneWidget);
    expect(find.byType(NavigationRail), findsNothing);
    expect(find.text('DevOpsPilot'), findsOneWidget);
    expect(find.text('Viewer • Demo'), findsOneWidget);
    expect(find.byTooltip('Sign out'), findsOneWidget);
    expect(tester.takeException(), isNull);

    tester.view.physicalSize = const Size(1365, 900);
    await tester.pumpAndSettle();

    expect(find.byType(NavigationRail), findsOneWidget);
    expect(find.byType(NavigationBar), findsNothing);
    expect(find.text('Health'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.tap(find.byTooltip('Sign out'));
    await tester.pumpAndSettle();
    expect(find.text('Welcome to DevOpsPilot'), findsOneWidget);
  });

  testWidgets('admin demo preview shows sample data and admin actions',
      (tester) async {
    final provider = DevOpsProvider(
      repository: _TestRepository(),
      demoRepository: MockDevOpsRepository(),
    );
    await provider.initialize();

    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: provider,
        child: const DevOpsPilotApp(),
      ),
    );
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Preview as Admin'));
    await tester.tap(find.text('Preview as Admin'));
    await tester.pumpAndSettle();

    expect(find.text('Admin • Demo'), findsOneWidget);
    expect(
        provider.pipelines.any((pipeline) => pipeline.name == 'Mobile build'),
        isTrue);
    await tester.drag(find.byType(ListView).first, const Offset(0, -900));
    await tester.pumpAndSettle();
    expect(find.text('Mobile build'), findsOneWidget);
    expect(find.text('Retry'), findsOneWidget);

    await tester.tap(find.text('Deployments'));
    await tester.pumpAndSettle();
    await tester.drag(find.byType(ListView).first, const Offset(0, -900));
    await tester.pumpAndSettle();
    expect(find.text('Rollback'), findsWidgets);
  });

  testWidgets('viewer demo preview stays read only', (tester) async {
    final provider = DevOpsProvider(
      repository: _TestRepository(),
      demoRepository: MockDevOpsRepository(),
    );
    await provider.initialize();

    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: provider,
        child: const DevOpsPilotApp(),
      ),
    );
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Preview as Viewer'));
    await tester.tap(find.text('Preview as Viewer'));
    await tester.pumpAndSettle();

    expect(find.text('Viewer • Demo'), findsOneWidget);
    expect(
        provider.pipelines.any((pipeline) => pipeline.name == 'Mobile build'),
        isTrue);
    await tester.drag(find.byType(ListView).first, const Offset(0, -900));
    await tester.pumpAndSettle();
    expect(find.text('Mobile build'), findsOneWidget);
    expect(find.text('Retry'), findsNothing);

    await tester.tap(find.text('Deployments'));
    await tester.pumpAndSettle();
    expect(find.text('Rollback'), findsNothing);
  });
}

class _TestRepository implements DevOpsRepository {
  @override
  Future<AuthenticatedUser?> restoreSession() async => null;

  @override
  Future<AuthenticatedUser> login({
    required String email,
    required String password,
  }) async {
    return AuthenticatedUser(
      id: '1',
      email: email,
      role: UserRole.admin,
    );
  }

  @override
  Future<void> logout() async {}

  @override
  Future<List<Pipeline>> getPipelines() async => const [];

  @override
  Future<Pipeline> getPipeline(String pipelineId) async =>
      throw StateError('No pipeline fixture is configured.');

  @override
  Future<List<Deployment>> getDeployments() async => const [];

  @override
  Future<List<ServiceHealth>> getServiceHealth() async => const [];

  @override
  Future<List<DevOpsAlert>> getAlerts() async => const [];

  @override
  Future<String> acknowledgeAlert(String alertId) async =>
      'Alert acknowledged.';

  @override
  Future<List<LogEntry>> getLogs({
    String? service,
    String? level,
    String? q,
  }) async =>
      const [];

  @override
  Future<String> retryPipeline(String pipelineId) async => 'Retry queued.';

  @override
  Future<String> rollbackDeployment(String deploymentId) async =>
      'Rollback completed.';

  @override
  void dispose() {}
}
