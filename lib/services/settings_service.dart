import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

class SettingsService {
  static const _downloadPathKey = 'download_path';
  static const _passphraseKey = 'passphrase';
  static const _licenseUrlKey = 'license_url';
  static const _syncUrlKey = 'sync_url';
  static const _unityExePathKey = 'unity_exe_path';
  static const _unityAndroidPackageKey = 'unity_android_package';
  static const _unityAndroidUserIdKey = 'unity_android_user_id';

  final FlutterSecureStorage _secureStorage = const FlutterSecureStorage(
    aOptions: AndroidOptions(encryptedSharedPreferences: true),
  );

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

  Future<String> getPassphrase() async {
    try {
      return await _secureStorage.read(key: _passphraseKey) ?? '';
    } on MissingPluginException {
      return '';
    } catch (_) {
      return '';
    }
  }

  Future<void> setPassphrase(String value) async {
    try {
      await _secureStorage.write(key: _passphraseKey, value: value);
    } on MissingPluginException {
      // Plugin not available on this platform; keep in-memory only.
    } catch (_) {
      // Ignore storage errors to avoid blocking app startup.
    }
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

  Future<String> getUnityAndroidPackage() async {
    final prefs = await _prefs;
    return prefs.getString(_unityAndroidPackageKey) ?? '';
  }

  Future<void> setUnityAndroidPackage(String value) async {
    final prefs = await _prefs;
    await prefs.setString(_unityAndroidPackageKey, value);
  }

  Future<String> getUnityAndroidUserId() async {
    final prefs = await _prefs;
    return prefs.getString(_unityAndroidUserIdKey) ?? '';
  }

  Future<void> setUnityAndroidUserId(String value) async {
    final prefs = await _prefs;
    await prefs.setString(_unityAndroidUserIdKey, value);
  }
}
