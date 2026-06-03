import 'package:ecoroute/models/app_settings.dart';
import 'package:ecoroute/services/storage_service.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Persists and restores [AppSettings] per user.
class SettingsRepository {
  SettingsRepository({
    required StorageService storage,
    SupabaseClient? supabase,
  })  : _storage = storage,
        _supabase = supabase;

  final StorageService _storage;
  final SupabaseClient? _supabase;
  static const _settingsTable = 'user_settings';

  // In-memory cache per user id.
  final Map<String, AppSettings> _cache = <String, AppSettings>{};

  // ---------------------------------------------------------------------------
  // Key helpers
  // ---------------------------------------------------------------------------

  String _keyFor(String userId) => 'ecoroute_settings_$userId';

  // ---------------------------------------------------------------------------
  // Load
  // ---------------------------------------------------------------------------

  /// Returns the stored settings for [userId], falling back to defaults.
  AppSettings loadSettings(String userId) {
    if (_cache.containsKey(userId)) {
      return _cache[userId]!;
    }

    final json = _storage.getJson(_keyFor(userId));
    final settings =
        json != null ? AppSettings.fromJson(json) : AppSettings.initial();

    _cache[userId] = settings;
    return settings;
  }

  Future<AppSettings> refreshSettings(String userId) async {
    final supabase = _supabase;
    if (supabase == null) {
      return loadSettings(userId);
    }

    try {
      final row = await supabase
          .from(_settingsTable)
          .select('payload')
          .eq('user_id', userId)
          .maybeSingle();

      final payload = row?['payload'];
      if (payload is Map) {
        final normalizedPayload = Map<String, dynamic>.from(payload);
        final settings = AppSettings.fromJson(normalizedPayload);
        _cache[userId] = settings;
        await _storage.setJson(_keyFor(userId), normalizedPayload);
        return settings;
      }
    } catch (_) {
      // Fall back to local settings when remote refresh fails.
    }

    return loadSettings(userId);
  }

  // ---------------------------------------------------------------------------
  // Save
  // ---------------------------------------------------------------------------

  /// Persists [settings] for [userId].
  Future<AppSettings> saveSettings({
    required String userId,
    required AppSettings settings,
  }) async {
    _cache[userId] = settings;
    await _storage.setJson(_keyFor(userId), settings.toJson());
    await _upsertRemoteSettings(userId: userId, settings: settings);
    return settings;
  }

  Future<void> _upsertRemoteSettings({
    required String userId,
    required AppSettings settings,
  }) async {
    final supabase = _supabase;
    if (supabase == null) {
      return;
    }

    try {
      await supabase.from(_settingsTable).upsert(<String, dynamic>{
        'user_id': userId,
        'payload': settings.toJson(),
      });
    } catch (_) {
      // Keep local settings when remote sync fails.
    }
  }
}
