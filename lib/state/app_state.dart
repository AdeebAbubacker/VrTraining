import 'dart:async';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:uuid/uuid.dart';
import '../data/repository.dart';
import '../models/module.dart';
import '../models/session.dart';
import '../models/sync_queue.dart';
import '../services/crypto_service.dart';
import '../services/connectivity_service.dart';
import '../services/download_service.dart';
import '../services/file_service.dart';
import '../services/license_service.dart';
import '../services/settings_service.dart';
import '../services/sync_service.dart';
import '../services/unity_service.dart';

class AppState extends ChangeNotifier {
  AppState({
    required Repository repository,
    required SettingsService settingsService,
    required CryptoService cryptoService,
    required ConnectivityService connectivityService,
    required FileService fileService,
    required LicenseService licenseService,
    required SyncService syncService,
    required UnityService unityService,
  })  : _repository = repository,
        _settingsService = settingsService,
        _cryptoService = cryptoService,
        _connectivityService = connectivityService,
        _fileService = fileService,
        _licenseService = licenseService,
        _syncService = syncService,
        _unityService = unityService;

  final Repository _repository;
  final SettingsService _settingsService;
  final CryptoService _cryptoService;
  final ConnectivityService _connectivityService;
  final FileService _fileService;
  final LicenseService _licenseService;
  final SyncService _syncService;
  final UnityService _unityService;
  final _uuid = const Uuid();

  List<Module> modules = [];
  List<Session> sessions = [];
  List<SyncQueueEntry> syncQueue = [];
  final List<LogEntry> logs = [];

  LicenseState? licenseState;
  bool licenseLoading = false;

  DownloadProgress? downloadProgress;
  String? downloadError;
  String? encryptionStatus;
  String? lastDownloadHash;
  int? lastDownloadSize;
  String passphrase = 'change-me';

  DownloadTask? _downloadTask;

  void _addLog(String message) {
    logs.insert(0, LogEntry(DateTime.now().toUtc(), message));
    if (logs.length > 100) {
      logs.removeLast();
    }
    notifyListeners();
  }

  Future<void> initialize() async {
    await _fileService.purgeAllTemp();
    await refreshAll();
    final storedPassphrase = await _settingsService.getPassphrase();
    if (storedPassphrase.isNotEmpty) {
      passphrase = storedPassphrase;
    }
    await refreshLicense();
    _startAutoSync();
  }

  Future<void> refreshAll() async {
    modules = await _repository.listModules();
    sessions = await _repository.listSessions();
    syncQueue = await _repository.listSyncQueue();
    notifyListeners();
  }

  Future<void> refreshLicense() async {
    licenseLoading = true;
    notifyListeners();
    final url = await _settingsService.getLicenseUrl();
    licenseState = await _licenseService.checkLicense(url);
    licenseLoading = false;
    notifyListeners();
  }

  Future<void> startDownload({
    required String url,
    required String title,
    required String version,
  }) async {
    downloadError = null;
    encryptionStatus = null;
    _addLog('Download started: $url');
    final moduleId = _uuid.v4();
    final downloadPath = await _settingsService.getDownloadPath();
    final rawPath = p.join(downloadPath, '$moduleId.bin');
    final module = Module(
      id: moduleId,
      title: title,
      version: version,
      fileSizeBytes: 0,
      sha256Hash: '',
      encryptedPath: '',
      downloadedAt: DateTime.now().toUtc(),
      status: 'downloading',
    );
    await _repository.upsertModule(module);
    await refreshAll();

    _downloadTask = DownloadTask(
      url: url,
      filePath: rawPath,
      onProgress: (progress) {
        downloadProgress = progress;
        if (progress.status == DownloadStatus.error) {
          downloadError = progress.errorMessage;
          _repository.updateModuleStatus(moduleId, 'error');
          _addLog('Download error: ${progress.errorMessage ?? 'unknown'}');
        }
        notifyListeners();
      },
    );
    await _downloadTask!.start();

    if (_downloadTask!.status == DownloadStatus.completed) {
      try {
        encryptionStatus = 'Hashing';
        notifyListeners();
        final hash = await _cryptoService.sha256File(rawPath);
        final fileSize = await File(rawPath).length();
        lastDownloadHash = hash;
        lastDownloadSize = fileSize;
        _addLog('Download completed: $fileSize bytes, SHA-256 $hash');

        encryptionStatus = 'Encrypting';
        notifyListeners();
        final encryptedPath = p.join(downloadPath, '$moduleId.enc');
        final metaPath = '$encryptedPath.meta.json';
        final result = await _cryptoService.encryptFile(
          inputPath: rawPath,
          outputPath: encryptedPath,
          passphrase: passphrase,
        );
        await _cryptoService.writeMeta(metaPath, result.meta);
        await File(rawPath).delete();

        final updated = Module(
          id: moduleId,
          title: title,
          version: version,
          fileSizeBytes: fileSize,
          sha256Hash: hash,
          encryptedPath: encryptedPath,
          downloadedAt: module.downloadedAt,
          status: 'encrypted',
        );
        await _repository.upsertModule(updated);
        encryptionStatus = 'Completed';
        _addLog('Encryption completed for module $moduleId');
        await refreshAll();
      } catch (e) {
        encryptionStatus = 'Error';
        await _repository.updateModuleStatus(moduleId, 'error');
        downloadError = e.toString();
        _addLog('Encryption error: $e');
        notifyListeners();
      }
    }
  }

  Future<void> pauseDownload() async {
    await _downloadTask?.pause();
  }

  Future<void> resumeDownload() async {
    await _downloadTask?.resume();
  }

  Future<void> deleteModule(Module module) async {
    final dbModule = await _repository.getModule(module.id);
    if (dbModule == null) return;
    final encFile = File(dbModule.encryptedPath);
    if (await encFile.exists()) {
      await encFile.delete();
    }
    final metaPath = '${dbModule.encryptedPath}.meta.json';
    final metaFile = File(metaPath);
    if (await metaFile.exists()) {
      await metaFile.delete();
    }
    await _repository.deleteModuleById(module.id);
    await refreshAll();
  }

  Future<void> launchModule(Module module) async {
    if (licenseState?.blocked == true) {
      throw Exception(licenseState?.blockReason ?? 'License invalid.');
    }
    _addLog('Launching module ${module.id}');
    final metaPath = '${module.encryptedPath}.meta.json';
    final meta = await _cryptoService.readMeta(metaPath);
    final session = await _repository.createSession(module.id);
    await refreshAll();

    final tempDir = await _fileService.createSessionTempDir(session.id);
    final decryptedPath = p.join(tempDir.path, '${module.id}.bin');

    await _cryptoService.decryptFile(
      inputPath: module.encryptedPath,
      outputPath: decryptedPath,
      passphrase: passphrase,
      meta: meta,
    );
    _addLog('Decrypted module ${module.id} to temp');
    final hash = await _cryptoService.sha256File(decryptedPath);
    if (hash != module.sha256Hash) {
      await _repository.updateSession(
        Session(
          id: session.id,
          moduleId: session.moduleId,
          launchedAt: session.launchedAt,
          endedAt: DateTime.now().toUtc(),
          resultStatus: 'error',
          synced: 0,
        ),
      );
      await _fileService.purgeSessionTemp(session.id);
      await refreshAll();
      _addLog('Integrity check failed for module ${module.id}');
      throw Exception('Integrity check failed. File hash mismatch.');
    }

    if (Platform.isWindows) {
      final exePath = await _settingsService.getUnityExePath();
      final result = await _unityService.launchWindows(
        exePath: exePath,
        sessionId: session.id,
        moduleId: module.id,
        tempDir: tempDir.path,
      );
      _addLog('Unity Windows finished: ${result?.result ?? 'error'}');
      final endedAt = DateTime.now().toUtc();
      final resultStatus = result?.result ?? 'error';
      await _repository.updateSession(
        Session(
          id: session.id,
          moduleId: session.moduleId,
          launchedAt: session.launchedAt,
          endedAt: endedAt,
          resultStatus: resultStatus,
          synced: 0,
        ),
      );
      final payload = <String, Object?>{
        'session_id': session.id,
        'module_id': module.id,
        'result': resultStatus,
        'score': result?.score,
        'completion_time_seconds': result?.completionTimeSeconds,
        'ended_at': endedAt.toIso8601String(),
      };
      await _repository.enqueueSync(session.id, payload);
      await _fileService.purgeSessionTemp(session.id);
      await refreshAll();
    } else if (Platform.isAndroid) {
      final packageName = await _settingsService.getUnityAndroidPackage();
      final userId = await _settingsService.getUnityAndroidUserId();
      if (userId.isEmpty) {
        throw Exception('Unity Android user ID not configured.');
      }
      final result = await _unityService.launchAndroid(
        packageName: packageName,
        sessionId: session.id,
        moduleId: module.id,
        userId: userId,
      );
      _addLog('Unity Android finished: ${result?.result ?? 'error'}');
      final endedAt = DateTime.now().toUtc();
      final resultStatus = result?.result ?? 'error';
      await _repository.updateSession(
        Session(
          id: session.id,
          moduleId: session.moduleId,
          launchedAt: session.launchedAt,
          endedAt: endedAt,
          resultStatus: resultStatus,
          synced: 0,
        ),
      );
      final payload = <String, Object?>{
        'session_id': session.id,
        'module_id': module.id,
        'result': resultStatus,
        'score': result?.score,
        'completion_time_seconds': result?.completionTimeSeconds,
        'ended_at': endedAt.toIso8601String(),
      };
      await _repository.enqueueSync(session.id, payload);
      await _fileService.purgeSessionTemp(session.id);
      await refreshAll();
      if (result == null) {
        throw Exception('Unity returned no result. Session marked error.');
      }
    } else {
      await _repository.updateSession(
        Session(
          id: session.id,
          moduleId: session.moduleId,
          launchedAt: session.launchedAt,
          endedAt: DateTime.now().toUtc(),
          resultStatus: 'error',
          synced: 0,
        ),
      );
      await _fileService.purgeSessionTemp(session.id);
      await refreshAll();
      throw Exception('Unity launch not supported on this platform.');
    }
  }

  Future<void> endSession(Session session) async {
    final updated = Session(
      id: session.id,
      moduleId: session.moduleId,
      launchedAt: session.launchedAt,
      endedAt: DateTime.now().toUtc(),
      resultStatus: session.resultStatus,
      synced: session.synced,
    );
    await _repository.updateSession(updated);
    await _fileService.purgeSessionTemp(session.id);
    _addLog('Session ended and temp purged: ${session.id}');
    await refreshAll();
  }

  Future<bool> syncNow() async {
    if (!await _connectivityService.isOnline()) {
      return false;
    }
    final url = await _settingsService.getSyncUrl();
    final result = await _syncService.syncAll(url);
    if (!result.skipped) {
      _addLog('Sync completed: ${result.success} ok, ${result.failed} failed');
    }
    await refreshAll();
    return true;
  }

  Timer? _syncTimer;

  void _startAutoSync() {
    _syncTimer?.cancel();
    _syncTimer = Timer.periodic(const Duration(seconds: 60), (_) async {
      if (syncQueue.where((e) => e.syncStatus != 'synced').isEmpty) {
        return;
      }
      if (!await _connectivityService.isOnline()) {
        return;
      }
      final url = await _settingsService.getSyncUrl();
      final result = await _syncService.syncAll(url);
      if (!result.skipped && (result.success > 0 || result.failed > 0)) {
        _addLog('Auto sync: ${result.success} ok, ${result.failed} failed');
      }
      await refreshAll();
    });
  }

  Future<void> simulateUnityResult(Module module) async {
    final session = await _repository.createSession(module.id);
    final endedAt = DateTime.now().toUtc();
    const resultStatus = 'pass';
    const score = 85;
    const completionSeconds = 10;
    await _repository.updateSession(
      Session(
        id: session.id,
        moduleId: session.moduleId,
        launchedAt: session.launchedAt,
        endedAt: endedAt,
        resultStatus: resultStatus,
        synced: 0,
      ),
    );
    final payload = <String, Object?>{
      'session_id': session.id,
      'module_id': module.id,
      'result': resultStatus,
      'score': score,
      'completion_time_seconds': completionSeconds,
      'ended_at': endedAt.toIso8601String(),
    };
    await _repository.enqueueSync(session.id, payload);
    _addLog('Simulated Unity result for module ${module.id}');
    await refreshAll();
  }

  Future<void> updateSettings({
    String? downloadPath,
    String? passphrase,
    String? licenseUrl,
    String? syncUrl,
    String? unityExePath,
    String? unityAndroidPackage,
    String? unityAndroidUserId,
  }) async {
    if (downloadPath != null) {
      await _settingsService.setDownloadPath(downloadPath);
    }
    if (passphrase != null) {
      this.passphrase = passphrase;
      await _settingsService.setPassphrase(passphrase);
    }
    if (licenseUrl != null) {
      await _settingsService.setLicenseUrl(licenseUrl);
    }
    if (syncUrl != null) {
      await _settingsService.setSyncUrl(syncUrl);
    }
    if (unityExePath != null) {
      await _settingsService.setUnityExePath(unityExePath);
    }
    if (unityAndroidPackage != null) {
      await _settingsService.setUnityAndroidPackage(unityAndroidPackage);
    }
    if (unityAndroidUserId != null) {
      await _settingsService.setUnityAndroidUserId(unityAndroidUserId);
    }
    await refreshLicense();
  }

  @override
  void dispose() {
    _syncTimer?.cancel();
    super.dispose();
  }

  String moduleStats() {
    return '${modules.length} modules';
  }

  String pendingSyncStats() {
    final pending = syncQueue.where((e) => e.syncStatus != 'synced').length;
    return '$pending pending';
  }

  String licenseStatusLabel() {
    if (licenseLoading) return 'Checking license...';
    final state = licenseState;
    if (state == null) return 'License unknown';
    if (state.blocked) return state.blockReason;
    final expiry = state.licenceExpiry?.toIso8601String() ?? 'unknown';
    final mode = state.offline ? 'Offline' : 'Online';
    return '$mode • ${state.organisation} • Exp $expiry';
  }

  Map<String, dynamic> debugSnapshot() {
    return {
      'modules': modules.length,
      'sessions': sessions.length,
      'syncQueue': syncQueue.length,
      'download': {
        'status': downloadProgress?.status.toString(),
        'downloaded': downloadProgress?.downloadedBytes,
        'total': downloadProgress?.totalBytes,
      },
    };
  }
}

class LogEntry {
  LogEntry(this.timestamp, this.message);

  final DateTime timestamp;
  final String message;
}
