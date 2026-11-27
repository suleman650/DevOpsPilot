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
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

void main() {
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
  Future<List<Deployment>> getDeployments() async => const [];

  @override
  Future<List<ServiceHealth>> getServiceHealth() async => const [];

  @override
  Future<List<DevOpsAlert>> getAlerts() async => const [];

  @override
  Future<List<LogEntry>> getLogs() async => const [];

  @override
  Future<String> retryPipeline(String pipelineId) async => 'Retry queued.';

  @override
  Future<String> rollbackDeployment(String deploymentId) async =>
      'Rollback completed.';

  @override
  void dispose() {}
}
