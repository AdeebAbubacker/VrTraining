import 'dart:io';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

class SettingsService {
  static const _downloadPathKey = 'download_path';
  static const _licenseUrlKey = 'license_url';
  static const _syncUrlKey = 'sync_url';
  static const _unityExePathKey = 'unity_exe_path';

  Future<SharedPreferences> get _prefs async =>
      SharedPreferences.getInstance();

  Future<String> defaultDownloadPath() async {
    final base = await getApplicationSupportDirectory();
    final dir = Directory(p.join(base.path, 'downloads'));
    if (!await dir.exists()) {
      await dir.create(recursive: true);
    }
    return dir.path;
  }

  Future<String> getDownloadPath() async {
    final prefs = await _prefs;
    return prefs.getString(_downloadPathKey) ??
        await defaultDownloadPath();
  }

  Future<void> setDownloadPath(String value) async {
    final prefs = await _prefs;
    await prefs.setString(_downloadPathKey, value);
  }


  Future<String> getLicenseUrl() async {
    final prefs = await _prefs;
    return prefs.getString(_licenseUrlKey) ?? '';
  }

  Future<void> setLicenseUrl(String value) async {
    final prefs = await _prefs;
    await prefs.setString(_licenseUrlKey, value);
  }

  Future<String> getSyncUrl() async {
    final prefs = await _prefs;
    return prefs.getString(_syncUrlKey) ?? '';
  }

  Future<void> setSyncUrl(String value) async {
    final prefs = await _prefs;
    await prefs.setString(_syncUrlKey, value);
  }

  Future<String> getUnityExePath() async {
    final prefs = await _prefs;
    return prefs.getString(_unityExePathKey) ?? '';
  }

  Future<void> setUnityExePath(String value) async {
    final prefs = await _prefs;
    await prefs.setString(_unityExePathKey, value);
  }
}
