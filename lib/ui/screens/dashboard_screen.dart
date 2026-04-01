import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../models/module.dart';
import '../../models/session.dart';
import '../../state/app_state.dart';
import '../widgets/section_card.dart';
import 'module_detail_screen.dart';

class DashboardScreen extends StatelessWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final width = MediaQuery.of(context).size.width;
    final isWide = width >= 900;

    final modules = state.modules;
    final sessions = state.sessions;
    final syncQueue = state.syncQueue;

    final moduleList = SectionCard(
      title: 'Modules',
      child: modules.isEmpty
          ? const Text('No modules yet.')
          : Column(
              children: modules.map((module) {
                return _ModuleTile(module: module);
              }).toList(),
            ),
    );

    final sessionList = SectionCard(
      title: 'Sessions',
      child: sessions.isEmpty
          ? const Text('No sessions yet.')
          : Column(
              children: sessions
                  .map((session) => _SessionTile(session: session))
                  .toList(),
            ),
    );

    final syncList = SectionCard(
      title: 'Sync Queue',
      child: syncQueue.isEmpty
          ? const Text('No sync entries.')
          : Column(
              children: syncQueue.map((entry) {
                return ListTile(
                  dense: true,
                  title: Text(entry.sessionId),
                  subtitle: Text(
                    '${entry.syncStatus} • retries ${entry.retryCount}',
                  ),
                );
              }).toList(),
            ),
    );

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Content Hub Dashboard',
            style: Theme.of(context).textTheme.headlineLarge,
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 12,
            runSpacing: 12,
            children: [
              _StatCard(label: 'Modules', value: state.moduleStats()),
              _StatCard(
                label: 'Pending Syncs',
                value: state.pendingSyncStats(),
              ),
              _StatCard(label: 'Sessions', value: '${sessions.length} total'),
            ],
          ),
          const SizedBox(height: 16),
          if (isWide)
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(child: moduleList),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    children: [
                      sessionList,
                      const SizedBox(height: 16),
                      syncList,
                      const SizedBox(height: 16),
                      _LogSection(),
                    ],
                  ),
                ),
              ],
            )
          else ...[
            moduleList,
            const SizedBox(height: 16),
            sessionList,
            const SizedBox(height: 16),
            syncList,
            const SizedBox(height: 16),
            _LogSection(),
          ],
        ],
      ),
    );
  }
}

class _LogSection extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final logs = context.watch<AppState>().logs;
    return SectionCard(
      title: 'Activity Log',
      child: logs.isEmpty
          ? const Text('No activity yet.')
          : Column(
              children: logs
                  .take(8)
                  .map(
                    (entry) => ListTile(
                      dense: true,
                      title: Text(entry.message),
                      subtitle: Text(entry.timestamp.toIso8601String()),
                    ),
                  )
                  .toList(),
            ),
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: Theme.of(
              context,
            ).textTheme.labelLarge?.copyWith(color: Colors.grey.shade700),
          ),
          const SizedBox(height: 6),
          Text(value, style: Theme.of(context).textTheme.titleLarge),
        ],
      ),
    );
  }
}

class _ModuleTile extends StatelessWidget {
  const _ModuleTile({required this.module});

  final Module module;

  @override
  Widget build(BuildContext context) {
    final state = context.read<AppState>();
    final sessions = context.watch<AppState>().sessions;
    Session? pendingSession;
    for (final session in sessions) {
      if (session.moduleId == module.id && session.resultStatus == 'pending') {
        pendingSession = session;
        break;
      }
    }
    final canLaunch = module.encryptedPath.isNotEmpty &&
        module.status != 'downloading' &&
        module.status != 'error';
    return Card(
      margin: const EdgeInsets.symmetric(vertical: 6),
      child: ListTile(
        title: Text(module.title.isEmpty ? module.id : module.title),
        subtitle: Text(
          'v${module.version} • ${module.status} • ${module.fileSizeBytes} bytes',
        ),
        onTap: () {
          Navigator.of(context).push(
            MaterialPageRoute(
              builder: (_) => ModuleDetailScreen(module: module),
            ),
          );
        },
        trailing: Wrap(
          spacing: 8,
          children: [
            TextButton(
              onPressed: canLaunch
                  ? () async {
                      showDialog<void>(
                        context: context,
                        barrierDismissible: false,
                        builder: (_) => const AlertDialog(
                          content: Row(
                            children: [
                              CircularProgressIndicator(),
                              SizedBox(width: 16),
                              Expanded(child: Text('Training in progress...')),
                            ],
                          ),
                        ),
                      );
                      try {
                        await state.launchModule(module);
                      } catch (e) {
                        if (!context.mounted) return;
                        ScaffoldMessenger.of(
                          context,
                        ).showSnackBar(SnackBar(content: Text(e.toString())));
                      } finally {
                        if (context.mounted) {
                          Navigator.of(context).pop();
                        }
                      }
                    }
                  : null,
              child: const Text('Launch'),
            ),
            TextButton(
              onPressed: pendingSession == null
                  ? null
                  : () async {
                      await state.endSession(pendingSession!);
                      if (!context.mounted) return;
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Temp files purged')),
                      );
                    },
              child: const Text('End Session'),
            ),
            TextButton(
              onPressed: () async {
                await state.deleteModule(module);
              },
              child: const Text('Delete'),
            ),
          ],
        ),
      ),
    );
  }
}

class _SessionTile extends StatelessWidget {
  const _SessionTile({required this.session});

  final Session session;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      dense: true,
      title: Text(session.id),
      subtitle: Text(
        'module ${session.moduleId} • ${session.resultStatus} • synced ${session.synced}',
      ),
    );
  }
}
