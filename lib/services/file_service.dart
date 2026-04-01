import 'dart:io';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

class FileService {
  Future<Directory> getTempRoot() async {
    final base = await getTemporaryDirectory();
    final dir = Directory(p.join(base.path, 'vrtraining_temp'));
    if (!await dir.exists()) {
      await dir.create(recursive: true);
    }
    return dir;
  }

  Future<Directory> createSessionTempDir(String sessionId) async {
    final root = await getTempRoot();
    final dir = Directory(p.join(root.path, sessionId));
    if (!await dir.exists()) {
      await dir.create(recursive: true);
    }
    return dir;
  }

  Future<void> purgeAllTemp() async {
    final root = await getTempRoot();
    if (await root.exists()) {
      await root.delete(recursive: true);
    }
    await root.create(recursive: true);
  }

  Future<void> purgeSessionTemp(String sessionId) async {
    final root = await getTempRoot();
    final dir = Directory(p.join(root.path, sessionId));
    if (await dir.exists()) {
      await dir.delete(recursive: true);
    }
  }
}
