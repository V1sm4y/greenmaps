import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

/// A thin wrapper around [SharedPreferences] providing typed read and write
/// operations for JSON values and simple strings.
///
/// If the platform cannot initialize [SharedPreferences] (e.g. sandboxed test
/// environments), the service falls back to a transient in-memory map so the
/// rest of the app continues to function without exceptions.
class StorageService {
  StorageService._({
    SharedPreferences? preferences,
    Map<String, String>? fallback,
  })  : _preferences = preferences,
        _fallback = fallback;

  final SharedPreferences? _preferences;
  final Map<String, String>? _fallback;

  /// Whether the service is using real persistent storage.
  bool get isPersistent => _preferences != null;

  /// Initializes the storage service. Automatically falls back to in-memory
  /// storage when [SharedPreferences] is unavailable.
  static Future<StorageService> initialize() async {
    try {
      final preferences = await SharedPreferences.getInstance();
      return StorageService._(preferences: preferences);
    } catch (_) {
      return StorageService._(fallback: <String, String>{});
    }
  }

  // ---------------------------------------------------------------------------
  // String operations
  // ---------------------------------------------------------------------------

  String? getString(String key) {
    if (_preferences != null) {
      return _preferences.getString(key);
    }
    return _fallback?[key];
  }

  Future<void> setString(String key, String value) async {
    if (_preferences != null) {
      await _preferences.setString(key, value);
    } else {
      _fallback?[key] = value;
    }
  }

  // ---------------------------------------------------------------------------
  // JSON object operations
  // ---------------------------------------------------------------------------

  Map<String, dynamic>? getJson(String key) {
    final raw = getString(key);
    if (raw == null) {
      return null;
    }
    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map<String, dynamic>) {
        return decoded;
      }
    } catch (_) {
      // Ignore malformed data – return null.
    }
    return null;
  }

  Future<void> setJson(String key, Map<String, dynamic> value) {
    return setString(key, jsonEncode(value));
  }

  // ---------------------------------------------------------------------------
  // JSON list operations
  // ---------------------------------------------------------------------------

  List<Map<String, dynamic>> getJsonList(String key) {
    final raw = getString(key);
    if (raw == null) {
      return const <Map<String, dynamic>>[];
    }
    try {
      final decoded = jsonDecode(raw);
      if (decoded is List) {
        return decoded
            .whereType<Map<String, dynamic>>()
            .toList(growable: false);
      }
    } catch (_) {
      // Ignore malformed data – return empty list.
    }
    return const <Map<String, dynamic>>[];
  }

  Future<void> setJsonList(
      String key, List<Map<String, dynamic>> value) {
    return setString(key, jsonEncode(value));
  }

  // ---------------------------------------------------------------------------
  // Key management
  // ---------------------------------------------------------------------------

  Future<void> remove(String key) async {
    if (_preferences != null) {
      await _preferences.remove(key);
    } else {
      _fallback?.remove(key);
    }
  }

  bool containsKey(String key) {
    if (_preferences != null) {
      return _preferences.containsKey(key);
    }
    return _fallback?.containsKey(key) ?? false;
  }
}
