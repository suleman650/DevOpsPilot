import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/user_role.dart';
import '../providers/devops_provider.dart';
import 'alerts_screen.dart';
import 'dashboard_screen.dart';
import 'deployments_screen.dart';
import 'logs_screen.dart';
import 'service_health_screen.dart';

class DashboardShell extends StatefulWidget {
  const DashboardShell({super.key});

  @override
  State<DashboardShell> createState() => _DashboardShellState();
}

class _DashboardShellState extends State<DashboardShell> {
  int _selectedIndex = 0;

  static const _titles = [
    'Dashboard',
    'Deployments',
    'Service health',
    'Alerts',
    'Logs',
  ];

  static const _screens = [
    DashboardScreen(),
    DeploymentsScreen(),
    ServiceHealthScreen(),
    AlertsScreen(),
    LogsScreen(),
  ];

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<DevOpsProvider>();
    final roleLabel = provider.role?.label ?? '';

    return Scaffold(
      appBar: AppBar(
        title: Text(_titles[_selectedIndex]),
        actions: [
          Center(
            child: Padding(
              padding: const EdgeInsets.only(right: 4),
              child: Chip(
                avatar: const Icon(Icons.person_outline, size: 18),
                label: Text(
                  provider.isDemoMode ? '$roleLabel • Demo' : roleLabel,
                ),
                visualDensity: VisualDensity.compact,
              ),
            ),
          ),
          IconButton(
            tooltip: 'Refresh monitoring data',
            onPressed: provider.isLoading ? null : provider.refresh,
            icon: const Icon(Icons.refresh),
          ),
          PopupMenuButton<String>(
            tooltip: 'Account options',
            onSelected: (value) {
              if (value == 'signOut') {
                provider.signOut();
              }
            },
            itemBuilder: (context) => const [
              PopupMenuItem(
                value: 'signOut',
                child: Text('Sign out'),
              ),
            ],
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: Column(
        children: [
          if (provider.isLoading) const LinearProgressIndicator(minHeight: 2),
          if (provider.errorMessage != null)
            MaterialBanner(
              content: Text(provider.errorMessage!),
              actions: [
                TextButton(
                  onPressed: provider.isLoading ? null : provider.refresh,
                  child: const Text('Retry'),
                ),
              ],
            ),
          Expanded(
            child: IndexedStack(
              index: _selectedIndex,
              children: _screens,
            ),
          ),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedIndex,
        onDestinationSelected: (index) {
          setState(() => _selectedIndex = index);
        },
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.dashboard_outlined),
            selectedIcon: Icon(Icons.dashboard),
            label: 'Dashboard',
          ),
          NavigationDestination(
            icon: Icon(Icons.history),
            label: 'Deployments',
          ),
          NavigationDestination(
            icon: Icon(Icons.monitor_heart_outlined),
            selectedIcon: Icon(Icons.monitor_heart),
            label: 'Services',
          ),
          NavigationDestination(
            icon: Icon(Icons.notifications_none),
            selectedIcon: Icon(Icons.notifications),
            label: 'Alerts',
          ),
          NavigationDestination(
            icon: Icon(Icons.article_outlined),
            selectedIcon: Icon(Icons.article),
            label: 'Logs',
          ),
        ],
      ),
    );
  }
}
