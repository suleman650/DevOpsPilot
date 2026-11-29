import 'dart:async';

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
import 'package:devopspilot_app/widgets/stat_card.dart';
import 'package:devopspilot_app/widgets/status_chip.dart';
import 'package:devopspilot_app/widgets/app_splash_screen.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/services.dart';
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
            pipeline.commitMessage.isNotEmpty &&
            pipeline.stages.map((stage) => stage.name).join(',') ==
                'test,build,scan,registry,deploy',
      ),
      isTrue,
    );
    expect(
      await repository.getPipeline('pipe-1048'),
      same(pipelines.first),
    );

    final services = await repository.getServiceHealth();
    expect(
      services.map((service) => service.name),
      ['Users', 'Products', 'Orders', 'PostgreSQL'],
    );
    expect(
      services.singleWhere((service) => service.name == 'Orders').status,
      ServiceStatus.degraded,
    );
    expect(
      services.every(
        (service) =>
            service.cpuHistory.isNotEmpty &&
            service.memoryHistory.isNotEmpty &&
            service.replicas > 0,
      ),
      isTrue,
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

    expect(find.text('DevOpsPilot'), findsOneWidget);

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

  testWidgets('splash shows app branding and a loading indicator',
      (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: AppSplashScreen(message: 'Starting DevOpsPilot'),
      ),
    );

    expect(find.text('DevOpsPilot'), findsOneWidget);
    expect(find.byIcon(Icons.rocket_launch_rounded), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
  });

  testWidgets('login validates fields and toggles password visibility',
      (tester) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final provider = DevOpsProvider(repository: _TestRepository());
    await provider.initialize();
    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: provider,
        child: const DevOpsPilotApp(),
      ),
    );
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('Sign in'));
    await tester.tap(find.text('Sign in'));
    await tester.pumpAndSettle();
    expect(find.text('Enter your email address'), findsOneWidget);
    expect(find.text('Enter your password'), findsOneWidget);

    await tester.enterText(
      find.byType(TextFormField).at(0),
      'not-an-email',
    );
    await tester.enterText(find.byType(TextFormField).at(1), 'password');
    await tester.pumpAndSettle();
    expect(find.text('Enter a valid email address'), findsOneWidget);

    await tester.enterText(
      find.byType(TextFormField).at(0),
      'admin@example.com',
    );
    await tester.ensureVisible(find.byTooltip('Show password'));
    await tester.tap(find.byTooltip('Show password'));
    await tester.pumpAndSettle();
    final passwordInput = find.descendant(
      of: find.byType(TextFormField).at(1),
      matching: find.byType(TextField),
    );
    expect(tester.widget<TextField>(passwordInput).obscureText, isFalse);
    await tester.ensureVisible(find.text('Demo Admin'));
    expect(find.text('Demo Admin'), findsOneWidget);
    expect(find.text('Demo Viewer'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('login displays and clears authentication errors',
      (tester) async {
    final provider = DevOpsProvider(repository: _FailingLoginRepository());
    await provider.initialize();
    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: provider,
        child: const DevOpsPilotApp(),
      ),
    );
    await tester.pumpAndSettle();

    await tester.enterText(
      find.byType(TextFormField).at(0),
      'admin@example.com',
    );
    await tester.enterText(find.byType(TextFormField).at(1), 'bad-password');
    await tester.ensureVisible(find.text('Sign in'));
    await tester.tap(find.text('Sign in'));
    await tester.pumpAndSettle();

    expect(find.textContaining('Sign in failed'), findsOneWidget);
    await tester.tap(find.byTooltip('Dismiss error'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Sign in failed'), findsNothing);
  });

  testWidgets('login button shows progress while authentication is pending',
      (tester) async {
    final loginCompleter = Completer<AuthenticatedUser>();
    final provider = DevOpsProvider(
      repository: _PendingLoginRepository(loginCompleter),
    );
    await provider.initialize();
    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: provider,
        child: const DevOpsPilotApp(),
      ),
    );
    await tester.pumpAndSettle();

    await tester.enterText(
      find.byType(TextFormField).at(0),
      'admin@example.com',
    );
    await tester.enterText(find.byType(TextFormField).at(1), 'password');
    await tester.ensureVisible(find.text('Sign in'));
    await tester.tap(find.text('Sign in'));
    await tester.pump();

    expect(find.text('Signing in…'), findsOneWidget);
    expect(
        tester.widget<TextFormField>(find.byType(TextFormField).at(0)).enabled,
        isFalse);

    loginCompleter.complete(
      const AuthenticatedUser(
        id: '1',
        email: 'admin@example.com',
        role: UserRole.admin,
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Your platform at a glance'), findsOneWidget);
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
    expect(find.text('DevOpsPilot'), findsOneWidget);
  });

  testWidgets('admin demo preview shows sample data and admin actions',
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

    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: provider,
        child: const DevOpsPilotApp(),
      ),
    );
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Demo Admin'));
    await tester.tap(find.text('Demo Admin'));
    await tester.pumpAndSettle();

    expect(find.text('Admin • Demo'), findsOneWidget);
    expect(
        provider.pipelines.any((pipeline) => pipeline.name == 'Mobile build'),
        isTrue);
    expect(find.text('Total runs'), findsOneWidget);
    expect(find.text('Success rate'), findsOneWidget);
    expect(find.text('33%'), findsOneWidget);
    expect(find.text('Failed'), findsOneWidget);
    expect(find.text('Running'), findsOneWidget);
    final failedStatCard = find.ancestor(
      of: find.text('Failed'),
      matching: find.byType(StatCard),
    );
    expect(
      find.descendant(of: failedStatCard, matching: find.text('1')),
      findsOneWidget,
    );

    await tester.drag(find.byType(ListView).first, const Offset(0, -900));
    await tester.pumpAndSettle();
    expect(find.text('Mobile build'), findsOneWidget);
    expect(find.text('Branch: main'), findsWidgets);
    expect(find.text('Duration: 4m 02s'), findsOneWidget);
    expect(find.text('Upgrade Flutter dashboard dependencies'), findsOneWidget);
    expect(find.byType(StatusChip), findsWidgets);
    expect(find.text('Retry'), findsOneWidget);
    await tester.tap(find.text('Mobile build'));
    await tester.pumpAndSettle();
    expect(find.text('Stages'), findsOneWidget);
    for (final stage in ['Test', 'Build', 'Scan', 'Registry', 'Deploy']) {
      await tester.scrollUntilVisible(
        find.text(stage),
        180,
        scrollable: find.byType(Scrollable).last,
      );
      expect(find.text(stage), findsOneWidget);
    }
    expect(find.text('Upgrade Flutter dashboard dependencies'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.scrollUntilVisible(
      find.text('Retry pipeline'),
      180,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.tap(find.text('Retry pipeline'));
    await tester.pumpAndSettle();
    expect(find.text('Retry pipeline?'), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(
      provider.pipelines
          .firstWhere((pipeline) => pipeline.id == 'pipe-1046')
          .status,
      PipelineStatus.failed,
    );

    await tester.scrollUntilVisible(
      find.text('Retry pipeline'),
      180,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.tap(find.text('Retry pipeline'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Retry'));
    await tester.pumpAndSettle();
    expect(
      provider.pipelines
          .firstWhere((pipeline) => pipeline.id == 'pipe-1046')
          .status,
      PipelineStatus.running,
    );

    await tester.pageBack();
    await tester.pumpAndSettle();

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
    await tester.ensureVisible(find.text('Demo Viewer'));
    await tester.tap(find.text('Demo Viewer'));
    await tester.pumpAndSettle();

    expect(find.text('Viewer • Demo'), findsOneWidget);
    expect(
        provider.pipelines.any((pipeline) => pipeline.name == 'Mobile build'),
        isTrue);
    await tester.drag(find.byType(ListView).first, const Offset(0, -900));
    await tester.pumpAndSettle();
    expect(find.text('Mobile build'), findsOneWidget);
    expect(find.text('Retry'), findsNothing);
    await tester.tap(find.text('Mobile build'));
    await tester.pumpAndSettle();
    expect(find.text('Retry pipeline'), findsNothing);
    expect(find.text('Stages'), findsOneWidget);

    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.tap(find.text('Deployments'));
    await tester.pumpAndSettle();
    expect(find.text('Rollback'), findsNothing);
  });

  testWidgets('dashboard actions are restricted to the admin role',
      (tester) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    Future<DevOpsProvider> showDemo(UserRole role) async {
      final provider = DevOpsProvider(
        repository: _TestRepository(),
        demoRepository: MockDevOpsRepository(),
      );
      await provider.initialize();
      await provider.enterDemoMode(role: role);
      await tester.pumpWidget(
        ChangeNotifierProvider.value(
          value: provider,
          child: const DevOpsPilotApp(),
        ),
      );
      await tester.pumpAndSettle();
      return provider;
    }

    final adminProvider = await showDemo(UserRole.admin);
    await tester.drag(find.byType(ListView).first, const Offset(0, -900));
    await tester.pumpAndSettle();
    expect(find.text('Retry'), findsOneWidget);

    await tester.tap(find.text('Deployments'));
    await tester.pumpAndSettle();
    await tester.drag(find.byType(ListView).first, const Offset(0, -900));
    await tester.pumpAndSettle();
    expect(find.text('Rollback'), findsWidgets);

    await tester.pumpWidget(const SizedBox.shrink());
    adminProvider.dispose();

    final viewerProvider = await showDemo(UserRole.viewer);
    await tester.drag(find.byType(ListView).first, const Offset(0, -900));
    await tester.pumpAndSettle();
    expect(find.text('Retry'), findsNothing);

    await tester.tap(find.text('Deployments'));
    await tester.pumpAndSettle();
    expect(find.text('Rollback'), findsNothing);
    expect(tester.takeException(), isNull);
    addTearDown(viewerProvider.dispose);
  });

  testWidgets('rollback confirmation names version and restores only on accept',
      (tester) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final provider = DevOpsProvider(
      repository: _TestRepository(),
      demoRepository: MockDevOpsRepository(
        now: DateTime.utc(2026, 11, 28, 11, 30),
      ),
    );
    await provider.initialize();
    await provider.enterDemoMode(role: UserRole.admin);

    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: provider,
        child: const DevOpsPilotApp(),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Deployments'));
    await tester.pumpAndSettle();

    expect(find.text('Version: v1.8.2'), findsOneWidget);
    expect(find.text('Environment: Production'), findsWidgets);
    expect(find.textContaining('Time:'), findsWidgets);
    final currentVersionCard = find
        .ancestor(
          of: find.text('Version: v1.8.2'),
          matching: find.byType(Card),
        )
        .first;
    expect(
      find.descendant(
        of: currentVersionCard,
        matching: find.text('Current'),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(of: currentVersionCard, matching: find.text('Rollback')),
      findsNothing,
    );

    await tester.drag(find.byType(ListView).first, const Offset(0, -600));
    await tester.pumpAndSettle();
    expect(find.text('Version: v1.8.1'), findsOneWidget);
    await tester.tap(find.text('Rollback'));
    await tester.pumpAndSettle();
    expect(
      find.text(
        'Restore v1.8.1 of Products API to Production? '
        'The current version will be replaced.',
      ),
      findsOneWidget,
    );
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(
      provider.deployments
          .firstWhere((deployment) => deployment.id == 'dep-2088')
          .status,
      DeploymentStatus.rolledBack,
    );

    await tester.tap(find.text('Rollback'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Rollback'));
    await tester.pumpAndSettle();

    expect(
      provider.deployments
          .firstWhere((deployment) => deployment.id == 'dep-2088')
          .status,
      DeploymentStatus.succeeded,
    );
    expect(
      find.text(
        'Rollback completed. Restored Products API v1.8.1 to Production.',
      ),
      findsOneWidget,
    );
    final restoredVersionCard = find
        .ancestor(
          of: find.text('Version: v1.8.1'),
          matching: find.byType(Card),
        )
        .first;
    expect(
      find.descendant(
        of: restoredVersionCard,
        matching: find.text('Current'),
      ),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('service health shows degraded warning and usage charts',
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
    await tester.tap(find.text('Health'));
    await tester.pumpAndSettle();

    for (final service in ['Users', 'Products', 'Orders', 'PostgreSQL']) {
      await tester.scrollUntilVisible(
        find.text(service),
        180,
        scrollable: find.byType(Scrollable).last,
      );
      expect(find.text(service), findsOneWidget);
    }

    await tester.scrollUntilVisible(
      find.text('Orders'),
      180,
      scrollable: find.byType(Scrollable).last,
    );
    final ordersCard = find
        .ancestor(of: find.text('Orders'), matching: find.byType(Card))
        .first;
    expect(
      find.descendant(of: ordersCard, matching: find.text('Degraded')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: ordersCard, matching: find.text('2')),
      findsWidgets,
    );
    expect(
      find.descendant(of: ordersCard, matching: find.text('Last restart')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: ordersCard, matching: find.byType(LineChart)),
      findsNWidgets(2),
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('alerts filter by severity and acknowledge newest first',
      (tester) async {
    tester.view.physicalSize = const Size(360, 1800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final provider = DevOpsProvider(
      repository: _TestRepository(),
      demoRepository: MockDevOpsRepository(),
    );
    await provider.initialize();
    await provider.enterDemoMode(role: UserRole.admin);

    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: provider,
        child: const DevOpsPilotApp(),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Alerts'));
    await tester.pumpAndSettle();

    final newestAlert = tester.getTopLeft(find.text('Elevated response time'));
    final failedAlert = tester.getTopLeft(find.text('Pipeline failed'));
    final infoAlert = tester.getTopLeft(find.text('Deployment completed'));
    expect(newestAlert.dy, lessThan(failedAlert.dy));
    expect(failedAlert.dy, lessThan(infoAlert.dy));

    await tester.tap(find.widgetWithText(FilterChip, 'Critical'));
    await tester.pumpAndSettle();
    expect(find.text('Pipeline failed'), findsOneWidget);
    expect(find.text('Elevated response time'), findsNothing);

    provider.alerts = provider.alerts
        .where((alert) => alert.severity != AlertSeverity.critical)
        .toList();
    provider.notifyListeners();
    await tester.pumpAndSettle();
    expect(find.text('No alerts match this severity.'), findsOneWidget);

    await tester.tap(find.widgetWithText(FilterChip, 'Warning'));
    await tester.pumpAndSettle();
    expect(find.text('Elevated response time'), findsOneWidget);
    await tester.tap(find.text('Acknowledge'));
    await tester.pumpAndSettle();
    expect(
      provider.alerts
          .firstWhere((alert) => alert.id == 'alert-510')
          .acknowledged,
      isTrue,
    );
    expect(find.text('Alert alert-510 acknowledged.'), findsOneWidget);
    expect(find.text('Acknowledge'), findsNothing);
  });

  testWidgets('logs filter, search, copy, and show empty results',
      (tester) async {
    tester.view.physicalSize = const Size(360, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final clipboardCalls = <MethodCall>[];
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        clipboardCalls.add(call);
        return null;
      },
    );
    addTearDown(
      () => tester.binding.defaultBinaryMessenger
          .setMockMethodCallHandler(SystemChannels.platform, null),
    );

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
    await tester.tap(find.text('Logs'));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('log-service-filter')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('orders').last);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('log-level-filter')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('WARN').last);
    await tester.pumpAndSettle();

    const message = 'Request latency above threshold: 248ms';
    expect(find.text(message), findsOneWidget);
    final messageWidget = tester.widget<Text>(find.text(message));
    expect(messageWidget.style?.fontFamily, 'monospace');
    expect(find.byTooltip('Copy log line'), findsOneWidget);
    await tester.tap(find.byTooltip('Copy log line'));
    await tester.pumpAndSettle();
    expect(
      clipboardCalls.any(
        (call) =>
            call.method == 'Clipboard.setData' &&
            (call.arguments as Map)['text'].toString().contains(message),
      ),
      isTrue,
    );
    expect(find.text('Log line copied.'), findsOneWidget);

    await tester.enterText(
      find.byKey(const ValueKey('log-search')),
      'not-a-real-log-message',
    );
    await tester.pumpAndSettle();
    expect(find.text('No logs match these filters.'), findsOneWidget);
    await tester.tap(find.text('Clear filters'));
    await tester.pumpAndSettle();
    expect(find.text(message), findsOneWidget);
    expect(tester.takeException(), isNull);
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

class _FailingLoginRepository extends _TestRepository {
  @override
  Future<AuthenticatedUser> login({
    required String email,
    required String password,
  }) async {
    throw const FormatException('Invalid credentials');
  }
}

class _PendingLoginRepository extends _TestRepository {
  _PendingLoginRepository(this.completer);

  final Completer<AuthenticatedUser> completer;

  @override
  Future<AuthenticatedUser> login({
    required String email,
    required String password,
  }) =>
      completer.future;
}
