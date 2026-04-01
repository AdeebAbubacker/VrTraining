import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../state/app_state.dart';
import '../../services/download_service.dart';
import '../widgets/section_card.dart';

class DownloadScreen extends StatefulWidget {
  const DownloadScreen({super.key});

  @override
  State<DownloadScreen> createState() => _DownloadScreenState();
}

class _DownloadScreenState extends State<DownloadScreen> {
  final _urlController = TextEditingController();
  final _titleController = TextEditingController();
  final _versionController = TextEditingController(text: '1.0.0');

  @override
  void dispose() {
    _urlController.dispose();
    _titleController.dispose();
    _versionController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final progress = state.downloadProgress;
    final status = progress?.status ?? DownloadStatus.idle;
    final total = progress?.totalBytes ?? 0;
    final downloaded = progress?.downloadedBytes ?? 0;
    final ratio = total > 0 ? downloaded / total : 0.0;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Download Module',
              style: Theme.of(context).textTheme.headlineLarge),
          const SizedBox(height: 12),
          SectionCard(
            title: 'New Download',
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TextField(
                  controller: _urlController,
                  decoration: const InputDecoration(
                    labelText: 'File URL',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _titleController,
                        decoration: const InputDecoration(
                          labelText: 'Module Title',
                          border: OutlineInputBorder(),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    SizedBox(
                      width: 160,
                      child: TextField(
                        controller: _versionController,
                        decoration: const InputDecoration(
                          labelText: 'Version',
                          border: OutlineInputBorder(),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  children: [
                    FilledButton(
                      onPressed: status == DownloadStatus.downloading
                          ? null
                          : () async {
                              await state.startDownload(
                                url: _urlController.text.trim(),
                                title: _titleController.text.trim(),
                                version: _versionController.text.trim(),
                              );
                            },
                      child: const Text('Start Download'),
                    ),
                    OutlinedButton(
                      onPressed: status == DownloadStatus.downloading
                          ? () => state.pauseDownload()
                          : null,
                      child: const Text('Pause'),
                    ),
                    OutlinedButton(
                      onPressed: status == DownloadStatus.paused ||
                              status == DownloadStatus.error
                          ? () => state.resumeDownload()
                          : null,
                      child: const Text('Resume'),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          SectionCard(
            title: 'Progress',
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                LinearProgressIndicator(
                  value: ratio > 0 ? ratio : null,
                  minHeight: 8,
                ),
                const SizedBox(height: 8),
                Text(
                  'Downloaded ${(downloaded / 1024 / 1024).toStringAsFixed(2)} MB '
                  'of ${(total / 1024 / 1024).toStringAsFixed(2)} MB',
                ),
                const SizedBox(height: 4),
                Text(
                  'Speed ${progress?.speedMbps.toStringAsFixed(2) ?? '0'} MB/s '
                  '• Status ${status.name}',
                ),
                if (state.downloadError != null) ...[
                  const SizedBox(height: 8),
                  Text(
                    state.downloadError!,
                    style: const TextStyle(color: Colors.red),
                  ),
                ],
                if (state.encryptionStatus != null) ...[
                  const SizedBox(height: 8),
                  Text('Encryption: ${state.encryptionStatus}'),
                ],
                if (state.lastDownloadHash != null) ...[
                  const SizedBox(height: 8),
                  Text('SHA-256: ${state.lastDownloadHash}'),
                  Text(
                    'File size: ${((state.lastDownloadSize ?? 0) / 1024 / 1024).toStringAsFixed(2)} MB',
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
