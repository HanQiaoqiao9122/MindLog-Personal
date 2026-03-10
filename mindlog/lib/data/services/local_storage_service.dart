import 'package:shared_preferences/shared_preferences.dart';

abstract class ILocalStorageService {
  Future<void> setLastSyncTime(DateTime time);
  Future<DateTime?> getLastSyncTime();
  Future<void> setKey(String key, String value);
  Future<String?> getKey(String key);
  Future<void> setLastLoginEmail(String email);
  Future<String?> getLastLoginEmail();
}

class LocalStorageService implements ILocalStorageService {
  static const String _lastSyncKey = 'last_sync_time';
  static const String _lastLoginEmailKey = 'last_login_email';

  @override
  Future<void> setLastSyncTime(DateTime time) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_lastSyncKey, time.toIso8601String());
  }

  @override
  Future<DateTime?> getLastSyncTime() async {
    final prefs = await SharedPreferences.getInstance();
    final timeStr = prefs.getString(_lastSyncKey);
    return timeStr != null ? DateTime.parse(timeStr) : null;
  }

  @override
  Future<void> setKey(String key, String value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(key, value);
  }

  @override
  Future<String?> getKey(String key) async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(key);
  }

  @override
  Future<void> setLastLoginEmail(String email) async {
    await setKey(_lastLoginEmailKey, email);
  }

  @override
  Future<String?> getLastLoginEmail() async {
    final email = await getKey(_lastLoginEmailKey);
    if (email == null || email.trim().isEmpty) return null;
    return email;
  }
  
}
