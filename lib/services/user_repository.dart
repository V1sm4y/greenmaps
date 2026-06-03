import 'package:ecoroute/data/demo_users.dart';
import 'package:ecoroute/models/demo_user.dart';
import 'package:ecoroute/models/travel_mode.dart';
import 'package:ecoroute/services/storage_service.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Manages user profiles backed by persistent local storage.
///
/// On first launch the repository seeds itself from the hard-coded demo users.
/// Subsequent launches re-hydrate from stored JSON so that accumulated stats
/// (carbon saved, streak days, etc.) survive app restarts.
class UserRepository {
  UserRepository({
    required StorageService storage,
    SupabaseClient? supabase,
  })  : _storage = storage,
        _supabase = supabase;

  final StorageService _storage;
  final SupabaseClient? _supabase;

  static const _usersKey = 'ecoroute_users';
  static const _activeUserKey = 'ecoroute_active_user_id';
  static const _usersTable = 'app_users';

  // In-memory cache of all known users keyed by `DemoUser.id`.
  final Map<String, DemoUser> _cache = <String, DemoUser>{};

  // ---------------------------------------------------------------------------
  // Initialization
  // ---------------------------------------------------------------------------

  /// Loads user profiles from storage, seeding from demo data on first run.
  Future<void> initialize() async {
    for (final seed in demoUsers) {
      _cache[seed.id] = seed;
    }

    final stored = _storage.getJsonList(_usersKey);
    if (stored.isNotEmpty) {
      for (final json in stored) {
        try {
          final user = DemoUser.fromJson(json);
          _cache[user.id] = user;
        } catch (_) {
          // Skip malformed entries.
        }
      }
    }

    await _refreshFromSupabase();

    await _persist();
  }

  // ---------------------------------------------------------------------------
  // Queries
  // ---------------------------------------------------------------------------

  /// All known user profiles.
  List<DemoUser> get allUsers => _cache.values.toList(growable: false);

  /// Retrieves a user by [id], or `null` if not found.
  DemoUser? getById(String id) => _cache[id];

  Future<DemoUser?> refreshUser(String userId) async {
    await _refreshFromSupabase();
    return _cache[userId];
  }

  /// Returns the user that was most recently signed in, or `null`.
  DemoUser? get lastActiveUser {
    final id = _storage.getString(_activeUserKey);
    if (id == null) {
      return null;
    }
    return _cache[id];
  }

  // ---------------------------------------------------------------------------
  // Authentication
  // ---------------------------------------------------------------------------

  /// Attempts to authenticate with [username] and [password].
  ///
  /// Returns the matching [DemoUser] on success, or `null` on failure.
  Future<DemoUser?> authenticate(String username, String password) async {
    final normalizedUsername = username.trim().toLowerCase();
    final normalizedPassword = password.trim();

    final match = _cache.values.where((user) {
      return user.username.toLowerCase() == normalizedUsername &&
          user.password == normalizedPassword;
    });

    if (match.isEmpty) {
      return null;
    }

    final user = match.first;
    await setActiveUser(user.id);
    return user;
  }

  Future<DemoUser> registerUser({
    required String fullName,
    required String email,
    required String username,
    required String password,
  }) async {
    final normalizedUsername = username.trim().toLowerCase();
    final normalizedEmail = email.trim().toLowerCase();

    final usernameExists = _cache.values.any(
      (user) => user.username.toLowerCase() == normalizedUsername,
    );
    if (usernameExists) {
      throw ArgumentError('That username is already taken.');
    }

    final emailExists = _cache.values.any(
      (user) => user.email.toLowerCase() == normalizedEmail,
    );
    if (emailExists) {
      throw ArgumentError('That email is already registered.');
    }

    final user = DemoUser(
      id: '${_slugify(normalizedUsername)}-${DateTime.now().millisecondsSinceEpoch}',
      username: normalizedUsername,
      password: password.trim(),
      fullName: fullName.trim(),
      email: normalizedEmail,
      title: 'EcoRoute member',
      homeCity: 'Chennai',
      preferredMode: TravelMode.car,
      weeklyEcoTrips: 0,
      lifetimeCarbonSavedGrams: 0,
      monthlyCarbonSavedGrams: 0,
      lifetimeFuelSavingsInr: 0,
      greenerTripsCompleted: 0,
      streakDays: 0,
      ecoPercentile: 50,
      consistencyPercentile: 50,
    );

    _cache[user.id] = user;
    await _persist();
    await _upsertRemoteUser(user);
    await setActiveUser(user.id);
    return user;
  }

  /// Persists the active user id so it can be restored on next launch.
  Future<void> setActiveUser(String userId) async {
    await _storage.setString(_activeUserKey, userId);
  }

  /// Clears the active user (sign out).
  Future<void> clearActiveUser() async {
    await _storage.remove(_activeUserKey);
  }

  // ---------------------------------------------------------------------------
  // Mutations
  // ---------------------------------------------------------------------------

  /// Replaces a user's profile with [updated] and persists the change.
  Future<DemoUser> updateUser(DemoUser updated) async {
    _cache[updated.id] = updated;
    await _persist();
    await _upsertRemoteUser(updated);
    return updated;
  }

  /// Adds carbon savings from a single trip to the user's lifetime stats.
  ///
  /// Also increments `greenerTripsCompleted` and `streakDays`.
  Future<DemoUser> recordTripSavings({
    required String userId,
    required int savedGrams,
  }) async {
    final existing = _cache[userId];
    if (existing == null) {
      throw StateError('User $userId not found.');
    }

    // Estimate fuel savings: roughly 1 INR per 10 g CO2 avoided (simplified).
    final fuelSavingsInr = savedGrams / 10;

    final updated = existing.copyWith(
      lifetimeCarbonSavedGrams: existing.lifetimeCarbonSavedGrams + savedGrams,
      monthlyCarbonSavedGrams: existing.monthlyCarbonSavedGrams + savedGrams,
      lifetimeFuelSavingsInr: existing.lifetimeFuelSavingsInr + fuelSavingsInr,
      greenerTripsCompleted: existing.greenerTripsCompleted + 1,
      streakDays: existing.streakDays + 1,
    );

    return updateUser(updated);
  }

  // ---------------------------------------------------------------------------
  // Persistence helpers
  // ---------------------------------------------------------------------------

  Future<void> _persist() async {
    final jsonList =
        _cache.values.map((user) => user.toJson()).toList(growable: false);
    await _storage.setJsonList(_usersKey, jsonList);
  }

  Future<void> _refreshFromSupabase() async {
    final supabase = _supabase;
    if (supabase == null) {
      return;
    }

    try {
      final rows = await supabase.from(_usersTable).select().order('full_name');

      if (rows.isEmpty) {
        await supabase.from(_usersTable).upsert(
              demoUsers.map(_toRemoteRow).toList(growable: false),
            );
        return;
      }

      for (final row in rows.whereType<Map<String, dynamic>>()) {
        final id = row['id'] as String?;
        final seed = id == null ? null : _cache[id];
        if (id == null || seed == null) {
          continue;
        }
        _cache[id] = _mergeRemoteRow(seed, row);
      }
    } catch (_) {
      // Leave local data in place when the remote database is unavailable.
    }
  }

  Future<void> _upsertRemoteUser(DemoUser user) async {
    final supabase = _supabase;
    if (supabase == null) {
      return;
    }

    try {
      await supabase.from(_usersTable).upsert(_toRemoteRow(user));
    } catch (_) {
      // Local storage remains the source of truth when remote sync fails.
    }
  }

  Map<String, dynamic> _toRemoteRow(DemoUser user) {
    return <String, dynamic>{
      'id': user.id,
      'username': user.username,
      'full_name': user.fullName,
      'email': user.email,
      'title': user.title,
      'home_city': user.homeCity,
      'preferred_mode': user.preferredMode.name,
      'weekly_eco_trips': user.weeklyEcoTrips,
      'lifetime_carbon_saved_grams': user.lifetimeCarbonSavedGrams,
      'monthly_carbon_saved_grams': user.monthlyCarbonSavedGrams,
      'lifetime_fuel_savings_inr': user.lifetimeFuelSavingsInr,
      'greener_trips_completed': user.greenerTripsCompleted,
      'streak_days': user.streakDays,
      'eco_percentile': user.ecoPercentile,
      'consistency_percentile': user.consistencyPercentile,
    };
  }

  DemoUser _mergeRemoteRow(DemoUser base, Map<String, dynamic> row) {
    return base.copyWith(
      username: row['username'] as String? ?? base.username,
      fullName: row['full_name'] as String? ?? base.fullName,
      email: row['email'] as String? ?? base.email,
      title: row['title'] as String? ?? base.title,
      homeCity: row['home_city'] as String? ?? base.homeCity,
      preferredMode: _parseTravelMode(
        row['preferred_mode'] as String?,
        fallback: base.preferredMode,
      ),
      weeklyEcoTrips: _asInt(
        row['weekly_eco_trips'],
        fallback: base.weeklyEcoTrips,
      ),
      lifetimeCarbonSavedGrams: _asInt(
        row['lifetime_carbon_saved_grams'],
        fallback: base.lifetimeCarbonSavedGrams,
      ),
      monthlyCarbonSavedGrams: _asInt(
        row['monthly_carbon_saved_grams'],
        fallback: base.monthlyCarbonSavedGrams,
      ),
      lifetimeFuelSavingsInr: _asDouble(
        row['lifetime_fuel_savings_inr'],
        fallback: base.lifetimeFuelSavingsInr,
      ),
      greenerTripsCompleted: _asInt(
        row['greener_trips_completed'],
        fallback: base.greenerTripsCompleted,
      ),
      streakDays: _asInt(
        row['streak_days'],
        fallback: base.streakDays,
      ),
      ecoPercentile: _asInt(
        row['eco_percentile'],
        fallback: base.ecoPercentile,
      ),
      consistencyPercentile: _asInt(
        row['consistency_percentile'],
        fallback: base.consistencyPercentile,
      ),
    );
  }

  int _asInt(Object? value, {required int fallback}) {
    if (value is int) {
      return value;
    }
    if (value is num) {
      return value.toInt();
    }
    return fallback;
  }

  double _asDouble(Object? value, {required double fallback}) {
    if (value is double) {
      return value;
    }
    if (value is num) {
      return value.toDouble();
    }
    return fallback;
  }

  TravelMode _parseTravelMode(
    String? raw, {
    required TravelMode fallback,
  }) {
    return TravelMode.values.firstWhere(
      (mode) => mode.name == raw,
      orElse: () => fallback,
    );
  }

  String _slugify(String value) {
    final slug = value
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9]+'), '-')
        .replaceAll(RegExp(r'^-+|-+$'), '');
    return slug.isEmpty ? 'user' : slug;
  }
}
