import 'dart:convert';
import 'dart:io';
import 'package:path/path.dart' as p;

class UnityService {
  Future<UnityResult?> launchWindows({
    required String exePath,
    required String sessionId,
    required String moduleId,
    required String tempDir,
  }) async {
    if (exePath.isEmpty) {
      throw Exception('Unity exe path not configured.');
    }
    final resultPath = p.join(tempDir, 'result.json');
    final process = await Process.start(
      exePath,
      [
        '--session-id=$sessionId',
        '--module-id=$moduleId',
      ],
      workingDirectory: p.dirname(exePath),
      runInShell: true,
    );
    final exitCode = await process.exitCode;
    if (exitCode != 0) {
      throw Exception('Unity exited with code $exitCode');
    }
    final resultFile = File(resultPath);
    if (!await resultFile.exists()) {
      return null;
    }
    final data = jsonDecode(await resultFile.readAsString())
        as Map<String, dynamic>;
    return UnityResult(
      sessionId: data['session_id'] as String? ?? sessionId,
      result: data['result'] as String? ?? 'error',
      score: (data['score'] as num?)?.toInt(),
      completionTimeSeconds:
          (data['completion_time_seconds'] as num?)?.toInt(),
    );
  }
}

class UnityResult {
  UnityResult({
    required this.sessionId,
    required this.result,
    this.score,
    this.completionTimeSeconds,
  });

  final String sessionId;
  final String result;
  final int? score;
  final int? completionTimeSeconds;
}
