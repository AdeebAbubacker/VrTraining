import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../services/settings_service.dart';
import '../../state/app_state.dart';
import '../widgets/section_card.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final _downloadPathController = TextEditingController();
  final _passphraseController = TextEditingController();
  final _licenseUrlController = TextEditingController();
  final _syncUrlController = TextEditingController();
  final _unityExeController = TextEditingController();
  final _unityAndroidPackageController = TextEditingController();
  final _unityAndroidUserIdController = TextEditingController();
  bool _loaded = false;

  @override
  void dispose() {
    _downloadPathController.dispose();
    _passphraseController.dispose();
    _licenseUrlController.dispose();
    _syncUrlController.dispose();
    _unityExeController.dispose();
    _unityAndroidPackageController.dispose();
    _unityAndroidUserIdController.dispose();
    super.dispose();
  }

  Future<void> _load(SettingsService settings, AppState appState) async {
    if (_loaded) return;
    _downloadPathController.text = await settings.getDownloadPath();
    _passphraseController.text = appState.passphrase;
    _licenseUrlController.text = await settings.getLicenseUrl();
    _syncUrlController.text = await settings.getSyncUrl();
    _unityExeController.text = await settings.getUnityExePath();
    _unityAndroidPackageController.text = await settings
        .getUnityAndroidPackage();
    _unityAndroidUserIdController.text = await settings.getUnityAndroidUserId();
    _loaded = true;
  }

  @override
  Widget build(BuildContext context) {
    final appState = context.read<AppState>();
    final settings = SettingsService();

    return FutureBuilder<void>(
      future: _load(settings, appState),
      builder: (context, snapshot) {
        return SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Settings',
                style: Theme.of(context).textTheme.headlineLarge,
              ),
              const SizedBox(height: 12),
              _LicenseStatusCard(appState: appState),
              const SizedBox(height: 12),
              SectionCard(
                title: 'Configuration',
                child: Column(
                  children: [
                    TextField(
                      controller: _downloadPathController,
                      decoration: const InputDecoration(
                        labelText: 'Download Path',
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: _passphraseController,
                      decoration: const InputDecoration(
                        labelText: 'Encryption Passphrase',
                        border: OutlineInputBorder(),
                      ),
                      obscureText: true,
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Passphrase is stored securely (not plaintext on disk).',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: Colors.grey.shade600,
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: _licenseUrlController,
                      decoration: const InputDecoration(
                        labelText: 'License API URL',
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: _syncUrlController,
                      decoration: const InputDecoration(
                        labelText: 'Sync API URL',
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: _unityExeController,
                      decoration: const InputDecoration(
                        labelText: 'Unity Exe Path (Windows)(Optional)',
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: _unityAndroidPackageController,
                      decoration: const InputDecoration(
                        labelText: 'Unity Android Package(Optional)',
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: _unityAndroidUserIdController,
                      decoration: const InputDecoration(
                        labelText: 'Unity Android User ID(Optional)',
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: FilledButton(
                        onPressed: () async {
                          await appState.updateSettings(
                            downloadPath: _downloadPathController.text.trim(),
                            passphrase: _passphraseController.text.trim(),
                            licenseUrl: _licenseUrlController.text.trim(),
                            syncUrl: _syncUrlController.text.trim(),
                            unityExePath: _unityExeController.text.trim(),
                            unityAndroidPackage: _unityAndroidPackageController
                                .text
                                .trim(),
                            unityAndroidUserId: _unityAndroidUserIdController
                                .text
                                .trim(),
                          );
                          if (!context.mounted) return;
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('Settings saved')),
                          );
                        },
                        child: const Text('Save Settings'),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _LicenseStatusCard extends StatelessWidget {
  const _LicenseStatusCard({required this.appState});

  final AppState appState;

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final license = state.licenseState;
    final loading = state.licenseLoading;

    Color borderColor;
    IconData icon;
    String title;
    String detail;

    if (loading) {
      borderColor = Colors.orange;
      icon = Icons.hourglass_top;
      title = 'Checking license...';
      detail = '';
    } else if (license == null) {
      borderColor = Colors.grey;
      icon = Icons.help_outline;
      title = 'Not checked yet';
      detail = '';
    } else if (license.blocked) {
      borderColor = Colors.red;
      icon = Icons.error_outline;
      title = 'Blocked';
      detail = license.blockReason;
    } else {
      borderColor = Colors.green;
      icon = Icons.check_circle_outline;
      title = license.offline ? 'Valid (Offline cache)' : 'Valid (Online)';
      detail =
          '${license.organisation} • expires ${license.licenceExpiry?.toLocal().toString().split('.').first ?? 'unknown'}';
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        border: Border.all(color: borderColor, width: 1.5),
        borderRadius: BorderRadius.circular(8),
        color: borderColor.withValues(alpha: 0.05),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: borderColor, size: 22),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'License: $title',
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    color: borderColor,
                  ),
                ),
                if (detail.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  SelectableText(
                    detail,
                    style: const TextStyle(
                      fontSize: 12,
                      fontFamily: 'monospace',
                    ),
                  ),
                ],
              ],
            ),
          ),
          TextButton(
            onPressed: loading ? null : () => appState.refreshLicense(),
            child: const Text('Retry'),
          ),
        ],
      ),
    );
  }
}
