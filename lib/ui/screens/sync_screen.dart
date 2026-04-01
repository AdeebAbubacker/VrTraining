import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../state/app_state.dart';
import '../widgets/section_card.dart';

class SyncScreen extends StatelessWidget {
  const SyncScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Sync Queue', style: Theme.of(context).textTheme.headlineLarge),
          const SizedBox(height: 12),
          SectionCard(
            title: 'Pending Syncs',
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                FilledButton(
                  onPressed: () async {
                    final attempted = await state.syncNow();
                    if (!context.mounted) return;
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          attempted
                              ? 'Sync attempt finished'
                              : 'Offline - sync skipped',
                        ),
                      ),
                    );
                  },
                  child: const Text('Sync Now'),
                ),
                const SizedBox(height: 12),
                if (state.syncQueue.isEmpty)
                  const Text('No sync entries.')
                else
                  Column(
                    children: state.syncQueue
                        .map(
                          (entry) => ListTile(
                            dense: true,
                            title: Text(entry.sessionId),
                            subtitle: Text(
                              '${entry.syncStatus} • retries ${entry.retryCount}',
                            ),
                          ),
                        )
                        .toList(),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
