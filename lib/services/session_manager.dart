import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:shared_preferences/shared_preferences.dart';

class SessionManager {
  /// 1-hour inactivity session timeout enforced on Web UI.
  static const Duration webSessionTimeout = Duration(hours: 1);

  /// Throttle interval for persisting pointer/keyboard activity to localStorage.
  static const Duration _persistThrottle = Duration(seconds: 60);

  static const String keyIsLoggedIn = 'isLoggedIn';
  static const String keyUserId = 'userId';
  static const String keyUserName = 'userName';
  static const String keyUserRole = 'userRole';
  static const String keyLoginTimestamp = 'loginTimestamp';
  static const String keyLastActivityTimestamp = 'lastActivityTimestamp';

  static int? _inMemoryLastActivityMs;
  static int _lastPersistedAtMs = 0;

  /// Saves login credentials along with initial login & activity timestamps.
  static Future<void> saveLoginSession({
    required int userId,
    required String userName,
    required int userRole,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    final nowMs = DateTime.now().millisecondsSinceEpoch;

    _inMemoryLastActivityMs = nowMs;
    _lastPersistedAtMs = nowMs;

    await prefs.setInt(keyUserId, userId);
    await prefs.setString(keyUserName, userName);
    await prefs.setInt(keyUserRole, userRole);
    await prefs.setInt(keyLoginTimestamp, nowMs);
    await prefs.setInt(keyLastActivityTimestamp, nowMs);
    await prefs.setBool(keyIsLoggedIn, true);
  }

  /// Records user interaction on Web UI, throttling writes to SharedPreferences.
  static void recordUserActivity() {
    if (!kIsWeb) return;
    final nowMs = DateTime.now().millisecondsSinceEpoch;
    _inMemoryLastActivityMs = nowMs;

    if (nowMs - _lastPersistedAtMs >= _persistThrottle.inMilliseconds) {
      _lastPersistedAtMs = nowMs;
      SharedPreferences.getInstance().then((prefs) {
        if (prefs.getBool(keyIsLoggedIn) == true) {
          prefs.setInt(keyLastActivityTimestamp, nowMs);
        }
      }).catchError((_) {});
    }
  }

  /// Refreshes the persisted timestamp immediately (e.g. when mounting valid Web session).
  static Future<void> touchSession(SharedPreferences prefs) async {
    if (!kIsWeb) return;
    final nowMs = DateTime.now().millisecondsSinceEpoch;
    _inMemoryLastActivityMs = nowMs;
    _lastPersistedAtMs = nowMs;
    await prefs.setInt(keyLastActivityTimestamp, nowMs);
  }

  /// Checks whether the current Web UI session is missing, legacy (no timestamp), or older than 1 hour.
  /// Mobile APK (!kIsWeb) is unaffected and returns false.
  static Future<bool> isWebSessionExpired({bool reloadPrefs = false}) async {
    if (!kIsWeb) return false;

    final prefs = await SharedPreferences.getInstance();
    if (reloadPrefs) {
      try {
        await prefs.reload();
      } catch (_) {}
    }

    final isLoggedIn = prefs.getBool(keyIsLoggedIn) ?? false;
    if (!isLoggedIn) {
      return true;
    }

    final storedLastActivity = prefs.getInt(keyLastActivityTimestamp);
    // Legacy sessions created before timeout tracking have no timestamp -> treat as expired immediately.
    if (storedLastActivity == null) {
      return true;
    }

    int effectiveLastActivity = storedLastActivity;
    if (_inMemoryLastActivityMs != null && _inMemoryLastActivityMs! > effectiveLastActivity) {
      effectiveLastActivity = _inMemoryLastActivityMs!;
      // Sync fresher in-memory activity to storage so other tabs see it too
      if (effectiveLastActivity - _lastPersistedAtMs >= 5000) {
        _lastPersistedAtMs = effectiveLastActivity;
        await prefs.setInt(keyLastActivityTimestamp, effectiveLastActivity);
      }
    }

    final elapsedMs = DateTime.now().millisecondsSinceEpoch - effectiveLastActivity;
    return elapsedMs >= webSessionTimeout.inMilliseconds;
  }

  /// Returns the currently logged-in actor (userId, userName, userRole) if logged in.
  static Future<({int? userId, String? userName, int? userRole})> getCurrentActor() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final isLoggedIn = prefs.getBool(keyIsLoggedIn) ?? false;
      if (!isLoggedIn) {
        return (userId: null, userName: null, userRole: null);
      }
      return (
        userId: prefs.getInt(keyUserId),
        userName: prefs.getString(keyUserName),
        userRole: prefs.getInt(keyUserRole),
      );
    } catch (_) {
      return (userId: null, userName: null, userRole: null);
    }
  }

  /// Clears all authentication/session keys while preserving app settings such as 'language_code'.
  static Future<void> clearSession([SharedPreferences? existingPrefs]) async {
    _inMemoryLastActivityMs = null;
    _lastPersistedAtMs = 0;

    final prefs = existingPrefs ?? await SharedPreferences.getInstance();
    const keysToRemove = <String>[
      keyIsLoggedIn,
      keyUserId,
      keyUserName,
      keyUserRole,
      keyLoginTimestamp,
      keyLastActivityTimestamp,
      'activePage',
      'seenApprovalsCount',
      'seenUpdateRequestsCount',
    ];
    for (final key in keysToRemove) {
      await prefs.remove(key);
    }
  }
}
