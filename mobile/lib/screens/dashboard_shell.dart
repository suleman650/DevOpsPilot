import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../models/user_role.dart';
import '../providers/devops_provider.dart';
import '../widgets/app_content_frame.dart';
import '../widgets/theme_toggle_button.dart';
import 'alerts_screen.dart';
import 'dashboard_screen.dart';
import 'deployments_screen.dart';
import 'logs_screen.dart';
import 'service_health_screen.dart';

class DashboardShell extends StatefulWidget {
  const DashboardShell({
    required this.isDarkMode,
    required this.onToggleTheme,
    super.key,
  });

  final bool isDarkMode;
  final VoidCallback onToggleTheme;

  @override
  State<DashboardShell> createState() => _DashboardShellState();
}

class _DashboardShellState extends State<DashboardShell> {
  int _selectedIndex = 0;

  static const _screens = [
    DashboardScreen(),
    DeploymentsScreen(),
    ServiceHealthScreen(),
    AlertsScreen(),
    LogsScreen(),
  ];

  static const _navigationDestinations = [
    _ShellDestination(
      label: 'Dashboard',
      icon: Icons.dashboard_outlined,
      selectedIcon: Icons.dashboard,
    ),
    _ShellDestination(
      label: 'Deployments',
      icon: Icons.history,
      selectedIcon: Icons.history,
    ),
    _ShellDestination(
      label: 'Health',
      icon: Icons.monitor_heart_outlined,
      selectedIcon: Icons.monitor_heart,
    ),
    _ShellDestination(
      label: 'Alerts',
      icon: Icons.notifications_none,
      selectedIcon: Icons.notifications,
    ),
    _ShellDestination(
      label: 'Logs',
      icon: Icons.article_outlined,
      selectedIcon: Icons.article,
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<DevOpsProvider>();
    final wideLayout = MediaQuery.sizeOf(context).width >= 840;
    final roleLabel = provider.role?.label ?? 'Viewer';

    return Scaffold(
      appBar: AppBar(
        title: const Text('DevOpsPilot'),
        actions: [
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Center(
              child: Chip(
                avatar: const Icon(Icons.person_outline, size: 18),
                label: Text(
                  provider.isDemoMode ? '$roleLabel • Demo' : roleLabel,
                ),
                visualDensity: VisualDensity.compact,
              ),
            ),
          ),
          ThemeToggleButton(
            isDarkMode: widget.isDarkMode,
            onPressed: widget.onToggleTheme,
          ),
          IconButton(
            tooltip: 'Sign out',
            onPressed:
                provider.isLoading ? null : () => provider.signOut(),
            icon: const Icon(Icons.logout),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: Row(
        children: [
          if (wideLayout) ...[
            NavigationRail(
              selectedIndex: _selectedIndex,
              labelType: NavigationRailLabelType.all,
              onDestinationSelected: _selectTab,
              destinations: [
                for (final destination in _navigationDestinations)
                  NavigationRailDestination(
                    icon: Icon(destination.icon),
                    selectedIcon: Icon(destination.selectedIcon),
                    label: Text(destination.label),
                  ),
              ],
            ),
            const VerticalDivider(width: 1),
          ],
          Expanded(
            child: Column(
              children: [
                if (provider.isLoading)
                  const LinearProgressIndicator(minHeight: 2),
                if (provider.errorMessage != null)
                  MaterialBanner(
                    content: Text(provider.errorMessage!),
                    actions: [
                      TextButton(
                        onPressed:
                            provider.isLoading ? null : provider.refresh,
                        child: const Text('Retry'),
                      ),
                    ],
                  ),
                Expanded(
                  child: AppContentFrame(
                    child: IndexedStack(
                      index: _selectedIndex,
                      children: _screens,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
      bottomNavigationBar: wideLayout
          ? null
          : NavigationBar(
              selectedIndex: _selectedIndex,
              onDestinationSelected: _selectTab,
              destinations: [
                for (final destination in _navigationDestinations)
                  NavigationDestination(
                    icon: Icon(destination.icon),
                    selectedIcon: Icon(destination.selectedIcon),
                    label: destination.label,
                  ),
              ],
            ),
    );
  }

  void _selectTab(int index) {
    setState(() => _selectedIndex = index);
  }
}

class _ShellDestination {
  const _ShellDestination({
    required this.label,
    required this.icon,
    required this.selectedIcon,
  });

  final String label;
  final IconData icon;
  final IconData selectedIcon;
}
