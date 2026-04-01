import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

class LicenseService {
  static const _cacheKey = 'license_cache';
  static const _lastCheckKey = 'license_last_check';
  static const _lastSystemKey = 'license_last_system';

  Future<LicenseState> checkLicense(String url) async {
    final prefs = await SharedPreferences.getInstance();
    final now = DateTime.now().toUtc();
    var forceOnline = false;

    final lastSystemRaw = prefs.getString(_lastSystemKey);
    if (lastSystemRaw != null) {
      final lastSystem = DateTime.tryParse(lastSystemRaw);
      if (lastSystem != null && now.isBefore(lastSystem)) {
        forceOnline = true;
      }
    }

    if (url.isEmpty) {
      return const LicenseState.blocked(reason: 'License URL not set.');
    }

    try {
      final response = await http
          .get(Uri.parse(url))
          .timeout(const Duration(seconds: 10));
      if (response.statusCode != 200) {
        throw Exception('HTTP ${response.statusCode}');
      }
      await prefs.setString(_cacheKey, response.body);
      await prefs.setString(_lastCheckKey, now.toIso8601String());
      await prefs.setString(_lastSystemKey, now.toIso8601String());
      return LicenseState.fromJson(response.body, now);
    } catch (e) {
      if (forceOnline) {
        return const LicenseState.blocked(
          reason:
              'System clock moved backwards. Connect to internet for validation.',
        );
      }
      return _useCached(prefs, now, networkError: e.toString());
    }
  }

  Future<LicenseState> _useCached(
    SharedPreferences prefs,
    DateTime now, {
    String? networkError,
  }) async {
    final cached = prefs.getString(_cacheKey);
    final lastCheckRaw = prefs.getString(_lastCheckKey);
    if (cached == null || lastCheckRaw == null) {
      final detail = networkError != null ? '\n($networkError)' : '';
      return LicenseState.blocked(
        reason: 'Connect to internet for validation.$detail',
      );
    }
    final lastCheck = DateTime.tryParse(lastCheckRaw);
    if (lastCheck == null) {
      return const LicenseState.blocked(
        reason: 'Connect to internet for validation.',
      );
    }
    final state = LicenseState.fromJson(cached, lastCheck);
    if (!state.valid) {
      return const LicenseState.blocked(reason: 'License invalid.');
    }
    final grace = Duration(days: state.maxOfflineDays);
    if (now.difference(lastCheck) > grace) {
      return const LicenseState.blocked(
        reason: 'Connect to internet for validation.',
      );
    }
    return state.copyWith(lastCheckedAt: lastCheck, offline: true);
  }
}

class LicenseState {
  const LicenseState({
    required this.valid,
    required this.organisation,
    required this.licenceExpiry,
    required this.maxOfflineDays,
    required this.lastCheckedAt,
    required this.offline,
    required this.blocked,
    required this.blockReason,
  });

  const LicenseState.blocked({required String reason})
    : valid = false,
      organisation = '',
      licenceExpiry = null,
      maxOfflineDays = 0,
      lastCheckedAt = null,
      offline = false,
      blocked = true,
      blockReason = reason;

  final bool valid;
  final String organisation;
  final DateTime? licenceExpiry;
  final int maxOfflineDays;
  final DateTime? lastCheckedAt;
  final bool offline;
  final bool blocked;
  final String blockReason;

  static LicenseState fromJson(String jsonBody, DateTime checkedAt) {
    final data = jsonDecode(jsonBody) as Map<String, dynamic>;
    return LicenseState(
      valid: (data['valid'] as bool?) ?? false,
      organisation: (data['organisation'] as String?) ?? '',
      licenceExpiry: DateTime.tryParse(data['licence_expiry'] as String? ?? ''),
      maxOfflineDays: (data['max_offline_days'] as num?)?.toInt() ?? 0,
      lastCheckedAt: checkedAt,
      offline: false,
      blocked: false,
      blockReason: '',
    );
  }

  LicenseState copyWith({DateTime? lastCheckedAt, bool? offline}) {
    return LicenseState(
      valid: valid,
      organisation: organisation,
      licenceExpiry: licenceExpiry,
      maxOfflineDays: maxOfflineDays,
      lastCheckedAt: lastCheckedAt ?? this.lastCheckedAt,
      offline: offline ?? this.offline,
      blocked: blocked,
      blockReason: blockReason,
    );
  }
}
