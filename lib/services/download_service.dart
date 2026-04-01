import 'dart:async';
import 'dart:io';

class DownloadProgress {
  DownloadProgress({
    required this.downloadedBytes,
    required this.totalBytes,
    required this.speedMbps,
    required this.status,
    required this.errorMessage,
  });

  final int downloadedBytes;
  final int totalBytes;
  final double speedMbps;
  final DownloadStatus status;
  final String? errorMessage;
}

enum DownloadStatus { idle, downloading, paused, completed, error }

class DownloadTask {
  DownloadTask({
    required this.url,
    required this.filePath,
    required this.onProgress,
  });

  final String url;
  final String filePath;
  final void Function(DownloadProgress) onProgress;

  DownloadStatus _status = DownloadStatus.idle;
  int _downloadedBytes = 0;
  int _totalBytes = 0;
  double _speedMbps = 0;
  String? _errorMessage;

  HttpClient? _client;
  HttpClientRequest? _request;
  StreamSubscription<List<int>>? _sub;
  RandomAccessFile? _raf;

  Timer? _speedTimer;
  int _bytesInWindow = 0;

  DownloadStatus get status => _status;

  Future<void> start() async {
    if (_status == DownloadStatus.downloading) return;
    _errorMessage = null;
    await _prepareFile();
    await _download(resume: false);
  }

  Future<void> pause() async {
    if (_status != DownloadStatus.downloading) return;
    _status = DownloadStatus.paused;
    await _sub?.cancel();
    _sub = null;
    _request?.abort();
    _request = null;
    await _raf?.flush();
    _speedTimer?.cancel();
    _speedTimer = null;
    _emit();
  }

  Future<void> resume() async {
    if (_status != DownloadStatus.paused && _status != DownloadStatus.error) {
      return;
    }
    _errorMessage = null;
    if (_raf == null) {
      await _prepareFile();
    }
    await _download(resume: true);
  }

  Future<void> _prepareFile() async {
    final file = File(filePath);
    if (await file.exists()) {
      _downloadedBytes = await file.length();
    } else {
      await file.parent.create(recursive: true);
      await file.create(recursive: true);
      _downloadedBytes = 0;
    }
    _raf = await file.open(mode: FileMode.append);
  }

  Future<void> _download({required bool resume}) async {
    _client ??= HttpClient();
    _status = DownloadStatus.downloading;
    _emit();
    _speedTimer?.cancel();
    _bytesInWindow = 0;
    _speedTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      _speedMbps = (_bytesInWindow / 1024 / 1024);
      _bytesInWindow = 0;
      _emit();
    });

    try {
      final uri = Uri.parse(url);
      _request = await _client!.getUrl(uri);
      if (resume && _downloadedBytes > 0) {
        _request!.headers.add('Range', 'bytes=$_downloadedBytes-');
      }
      final response = await _request!.close();
      if (response.statusCode >= 400) {
        throw HttpException('Server responded ${response.statusCode}');
      }
      if (resume && _downloadedBytes > 0) {
        if (response.statusCode == HttpStatus.ok) {
          throw HttpException('Server does not support resume.');
        }
      }
      final contentLength = response.contentLength;
      final contentRange =
          response.headers.value(HttpHeaders.contentRangeHeader);
      if (contentRange != null) {
        final match =
            RegExp(r'bytes\\s+\\d+-\\d+/(\\d+|\\*)').firstMatch(contentRange);
        if (match != null && match.group(1) != '*' && match.group(1) != null) {
          _totalBytes = int.parse(match.group(1)!);
        }
      }
      if (_totalBytes == 0 && contentLength > 0) {
        _totalBytes = resume ? _downloadedBytes + contentLength : contentLength;
      }
      _sub = response.listen(
        (chunk) {
          if (_status != DownloadStatus.downloading) return;
          _bytesInWindow += chunk.length;
          _downloadedBytes += chunk.length;
          _raf?.writeFromSync(chunk);
          // UI updates are handled by the speed timer every second
        },
        onDone: () async {
          _raf?.flushSync();
          await _raf?.close();
          _raf = null;
          _speedTimer?.cancel();
          _speedTimer = null;
          _speedMbps = 0;
          if (_status == DownloadStatus.downloading) {
            _status = DownloadStatus.completed;
          }
          _emit();
        },
        onError: (e) async {
          await _handleError(e.toString());
        },
        cancelOnError: true,
      );
    } catch (e) {
      await _handleError(e.toString());
    }
  }

  Future<void> _handleError(String message) async {
    _status = DownloadStatus.error;
    _errorMessage = message;
    await _sub?.cancel();
    _sub = null;
    _request?.abort();
    _request = null;
    await _raf?.flush();
    await _raf?.close();
    _raf = null;
    _speedTimer?.cancel();
    _speedTimer = null;
    _emit();
  }

  void _emit() {
    onProgress(
      DownloadProgress(
        downloadedBytes: _downloadedBytes,
        totalBytes: _totalBytes,
        speedMbps: _speedMbps,
        status: _status,
        errorMessage: _errorMessage,
      ),
    );
  }
}
