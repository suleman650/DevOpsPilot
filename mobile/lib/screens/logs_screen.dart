import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../models/log_entry.dart';
import '../providers/devops_provider.dart';
import '../theme/status_colors.dart';
import '../widgets/empty_state.dart';
import '../widgets/error_state.dart';
import '../widgets/formatters.dart';
import '../widgets/app_page_header.dart';
import '../widgets/loading_skeleton.dart';
import '../widgets/status_chip.dart';

class LogsScreen extends StatefulWidget {
  const LogsScreen({super.key});

  @override
  State<LogsScreen> createState() => _LogsScreenState();
}

class _LogsScreenState extends State<LogsScreen> {
  static const _all = '__all__';

  final _searchController = TextEditingController();
  String _serviceFilter = _all;
  String _levelFilter = _all;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  StatusTone _toneFor(LogLevel level) => switch (level) {
        LogLevel.info => StatusTone.info,
        LogLevel.warning => StatusTone.warning,
        LogLevel.error => StatusTone.failed,
      };

  @override
  Widget build(BuildContext context) {
    return Consumer<DevOpsProvider>(
      builder: (context, provider, _) {
        final services = provider.logs.map((entry) => entry.service).toSet();
        if (_serviceFilter != _all) services.add(_serviceFilter);
        final sortedServices = services.toList()..sort();

        final levels = provider.logs.map((entry) => entry.level.name).toSet();
        if (_levelFilter != _all) levels.add(_levelFilter);
        final sortedLevels = levels.toList()..sort();

        final query = _searchController.text.trim().toLowerCase();
        final filteredLogs = provider.logs
            .where(
              (entry) =>
                  (_serviceFilter == _all || entry.service == _serviceFilter) &&
                  (_levelFilter == _all || entry.level.name == _levelFilter) &&
                  (query.isEmpty ||
                      entry.message.toLowerCase().contains(query)),
            )
            .toList()
          ..sort(
              (first, second) => second.timestamp.compareTo(first.timestamp));

        return RefreshIndicator(
          onRefresh: provider.refresh,
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(24, 24, 24, 28),
            children: [
              const AppPageHeader(
                title: 'Logs',
                description: 'Recent events from your services.',
              ),
              LayoutBuilder(
                builder: (context, constraints) {
                  final serviceFilter = DropdownButtonFormField<String>(
                    key: const ValueKey('log-service-filter'),
                    initialValue: _serviceFilter,
                    isExpanded: true,
                    decoration: const InputDecoration(labelText: 'Service'),
                    items: [
                      const DropdownMenuItem(
                        value: _all,
                        child: Text('All services'),
                      ),
                      for (final service in sortedServices)
                        DropdownMenuItem(
                          value: service,
                          child: Text(
                            service,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                    ],
                    onChanged: (value) =>
                        setState(() => _serviceFilter = value ?? _all),
                  );
                  final levelFilter = DropdownButtonFormField<String>(
                    key: const ValueKey('log-level-filter'),
                    initialValue: _levelFilter,
                    isExpanded: true,
                    decoration: const InputDecoration(labelText: 'Level'),
                    items: [
                      const DropdownMenuItem(
                        value: _all,
                        child: Text('All levels'),
                      ),
                      for (final level in sortedLevels)
                        DropdownMenuItem(
                          value: level,
                          child: Text(_levelLabel(level)),
                        ),
                    ],
                    onChanged: (value) =>
                        setState(() => _levelFilter = value ?? _all),
                  );
                  if (constraints.maxWidth < 560) {
                    return Column(
                      children: [
                        serviceFilter,
                        const SizedBox(height: 16),
                        levelFilter,
                      ],
                    );
                  }
                  return Row(
                    children: [
                      Expanded(child: serviceFilter),
                      const SizedBox(width: 16),
                      Expanded(child: levelFilter),
                    ],
                  );
                },
              ),
              const SizedBox(height: 16),
              TextField(
                key: const ValueKey('log-search'),
                controller: _searchController,
                decoration: InputDecoration(
                  labelText: 'Search logs',
                  prefixIcon: const Icon(Icons.search),
                  suffixIcon: query.isEmpty
                      ? null
                      : IconButton(
                          tooltip: 'Clear search',
                          onPressed: () {
                            _searchController.clear();
                            setState(() {});
                          },
                          icon: const Icon(Icons.close),
                        ),
                ),
                onChanged: (_) => setState(() {}),
              ),
              const SizedBox(height: 16),
              if (provider.logs.isEmpty && provider.isLoading)
                const LoadingSkeleton()
              else if (provider.logs.isEmpty && provider.errorMessage != null)
                ErrorState(
                  message: provider.errorMessage!,
                  onRetry: provider.refresh,
                )
              else if (provider.logs.isEmpty)
                const EmptyState(message: 'No log entries to show.')
              else if (filteredLogs.isEmpty)
                Column(
                  children: [
                    const EmptyState(
                      message: 'No logs match these filters.',
                      icon: Icons.search_off,
                    ),
                    TextButton(
                      onPressed: _clearFilters,
                      child: const Text('Clear filters'),
                    ),
                  ],
                )
              else
                ...filteredLogs.map(
                  (entry) {
                    final tone = _toneFor(entry.level);
                    final color =
                        Theme.of(context).extension<StatusColors>()!.forTone(
                              tone,
                            );
                    return Card(
                      child: Padding(
                        padding: const EdgeInsets.all(14),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                StatusChip(
                                  label: entry.level.label,
                                  tone: tone,
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    entry.service,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: Theme.of(context)
                                        .textTheme
                                        .labelLarge
                                        ?.copyWith(
                                          fontWeight: FontWeight.w700,
                                        ),
                                  ),
                                ),
                                Text(
                                  formatTime(entry.timestamp),
                                  style: Theme.of(context).textTheme.bodySmall,
                                ),
                                IconButton(
                                  tooltip: 'Copy log line',
                                  onPressed: () => _copyLogLine(
                                    context,
                                    entry,
                                  ),
                                  icon: const Icon(Icons.copy_outlined),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            Text(
                              entry.message,
                              style: Theme.of(context)
                                  .textTheme
                                  .bodyMedium
                                  ?.copyWith(
                                    fontFamily: 'monospace',
                                    color: color,
                                  ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
            ],
          ),
        );
      },
    );
  }

  void _clearFilters() {
    _searchController.clear();
    setState(() {
      _serviceFilter = _all;
      _levelFilter = _all;
    });
  }

  Future<void> _copyLogLine(BuildContext context, LogEntry entry) async {
    final line = '${entry.timestamp.toIso8601String()} '
        '${entry.level.label} ${entry.service}: ${entry.message}';
    try {
      await Clipboard.setData(ClipboardData(text: line));
      if (!context.mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(const SnackBar(content: Text('Log line copied.')));
    } on Exception catch (error) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(content: Text('Could not copy log line: $error')),
        );
    }
  }
}

String _levelLabel(String level) => switch (level) {
      'info' => 'INFO',
      'warning' => 'WARN',
      'error' => 'ERROR',
      _ => level.toUpperCase(),
    };
