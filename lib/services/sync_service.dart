import 'dart:async';
import 'package:http/http.dart' as http;
import '../data/repository.dart';
import '../models/sync_queue.dart';

class SyncService {
  SyncService(this._repository);

  final Repository _repository;

  Future<SyncResult> syncAll(String syncUrl) async {
    if (syncUrl.isEmpty) {
      return const SyncResult(skipped: true, message: 'Sync URL not set.');
    }
    final entries = await _repository.listSyncQueue();
    var success = 0;
    var failed = 0;
    for (final entry in entries.where((e) => e.syncStatus != 'synced')) {
      final result = await _sendEntry(syncUrl, entry);
      if (result) {
        success++;
      } else {
        failed++;
      }
    }
    return SyncResult(skipped: false, success: success, failed: failed);
  }

  Future<bool> _sendEntry(String url, SyncQueueEntry entry) async {
    var attempt = entry.retryCount;
    while (attempt < 3) {
      try {
        final response = await http
            .post(
              Uri.parse(url),
              headers: {'Content-Type': 'application/json'},
              body: entry.payload,
            )
            .timeout(const Duration(seconds: 10));
        if (response.statusCode == 200) {
          await _repository.updateSyncEntry(
            SyncQueueEntry(
              id: entry.id,
              sessionId: entry.sessionId,
              payload: entry.payload,
              syncStatus: 'synced',
              retryCount: attempt,
            ),
          );
          await _repository.markSessionSynced(entry.sessionId);
          return true;
        }
        throw Exception('HTTP ${response.statusCode}');
      } catch (_) {
        attempt += 1;
        await _repository.updateSyncEntry(
          SyncQueueEntry(
            id: entry.id,
            sessionId: entry.sessionId,
            payload: entry.payload,
            syncStatus: 'failed',
            retryCount: attempt,
          ),
        );
        if (attempt >= 3) {
          return false;
        }
        final delay = _backoff(attempt);
        await Future<void>.delayed(delay);
      }
    }
    return false;
  }

  Duration _backoff(int attempt) {
    switch (attempt) {
      case 1:
        return const Duration(seconds: 5);
      case 2:
        return const Duration(seconds: 15);
      default:
        return const Duration(seconds: 45);
    }
  }
}

class SyncResult {
  const SyncResult({
    required this.skipped,
    this.message,
    this.success = 0,
    this.failed = 0,
  });

  final bool skipped;
  final String? message;
  final int success;
  final int failed;
}
