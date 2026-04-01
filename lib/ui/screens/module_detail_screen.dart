import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../models/module.dart';
import '../../models/session.dart';
import '../../state/app_state.dart';
import '../widgets/section_card.dart';

class ModuleDetailScreen extends StatelessWidget {
  const ModuleDetailScreen({super.key, required this.module});

  final Module module;

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    Session? pending;
    for (final session in state.sessions) {
      if (session.moduleId == module.id &&
          session.resultStatus == 'pending') {
        pending = session;
        break;
      }
    }
    final canLaunch = module.encryptedPath.isNotEmpty &&
        module.status != 'downloading' &&
        module.status != 'error';

    return Scaffold(
      appBar: AppBar(title: Text(module.title.isEmpty ? 'Module' : module.title)),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SectionCard(
              title: 'Metadata',
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('ID: ${module.id}'),
                  Text('Version: ${module.version}'),
                  Text('Status: ${module.status}'),
                  Text('File size: ${module.fileSizeBytes} bytes'),
                  Text('SHA-256: ${module.sha256Hash}'),
                  Text('Encrypted: ${module.encryptedPath}'),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Wrap(
              spacing: 8,
              children: [
                FilledButton(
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
                                  Expanded(
                                      child: Text('Training in progress...')),
                                ],
                              ),
                            ),
                          );
                          try {
                            await state.launchModule(module);
                          } catch (e) {
                            if (!context.mounted) return;
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(content: Text(e.toString())),
                            );
                          } finally {
                            if (context.mounted) {
                              Navigator.of(context).pop();
                            }
                          }
                        }
                      : null,
                  child: const Text('Launch'),
                ),
                if (kDebugMode)
                  OutlinedButton(
                    onPressed: () async {
                      await state.simulateUnityResult(module);
                      if (!context.mounted) return;
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Simulated Unity result created'),
                        ),
                      );
                    },
                    child: const Text('Simulate Result'),
                  ),
                OutlinedButton(
                  onPressed: pending == null
                      ? null
                      : () async {
                          await state.endSession(pending!);
                          if (!context.mounted) return;
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('Temp files purged')),
                          );
                        },
                  child: const Text('End Session'),
                ),
                OutlinedButton(
                  onPressed: () async {
                    await state.deleteModule(module);
                    if (context.mounted) {
                      Navigator.of(context).pop();
                    }
                  },
                  child: const Text('Delete'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
