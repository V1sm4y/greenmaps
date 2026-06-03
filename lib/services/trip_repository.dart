import 'package:ecoroute/models/user_trip_entry.dart';
import 'package:ecoroute/services/storage_service.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Persists logged trip entries per user.
///
/// Each user's trip list is stored under a separate key so switching accounts
/// does not cross-contaminate data.
class TripRepository {
  TripRepository({
    required StorageService storage,
    SupabaseClient? supabase,
  })  : _storage = storage,
        _supabase = supabase;

  final StorageService _storage;
  final SupabaseClient? _supabase;
  static const _tripsTable = 'trip_history';

  // In-memory cache per user id.
  final Map<String, List<UserTripEntry>> _cache =
      <String, List<UserTripEntry>>{};

  // ---------------------------------------------------------------------------
  // Key helpers
  // ---------------------------------------------------------------------------

  String _keyFor(String userId) => 'ecoroute_trips_$userId';

  // ---------------------------------------------------------------------------
  // Load
  // ---------------------------------------------------------------------------

  /// Loads all trips for [userId] from storage. Safe to call multiple times;
  /// subsequent calls return the cached list.
  List<UserTripEntry> loadTrips(String userId) {
    if (_cache.containsKey(userId)) {
      return List<UserTripEntry>.unmodifiable(_cache[userId]!);
    }

    final jsonList = _storage.getJsonList(_keyFor(userId));
    final trips = <UserTripEntry>[];
    for (final json in jsonList) {
      try {
        trips.add(UserTripEntry.fromJson(json));
      } catch (_) {
        // Skip malformed entries.
      }
    }

    // Sort newest first.
    trips.sort((a, b) => b.timestamp.compareTo(a.timestamp));
    _cache[userId] = trips;
    return List<UserTripEntry>.unmodifiable(trips);
  }

  Future<List<UserTripEntry>> refreshTrips(String userId) async {
    final supabase = _supabase;
    if (supabase == null) {
      return loadTrips(userId);
    }

    try {
      final rows = await supabase
          .from(_tripsTable)
          .select('id, payload, occurred_at')
          .eq('user_id', userId)
          .order('occurred_at', ascending: false);

      final trips = (rows as List)
          .whereType<Map<String, dynamic>>()
          .map(_tripFromRemoteRow)
          .whereType<UserTripEntry>()
          .toList(growable: false);

      _cache[userId] = trips;
      await _persist(userId);
      return List<UserTripEntry>.unmodifiable(trips);
    } catch (_) {
      return loadTrips(userId);
    }
  }

  // ---------------------------------------------------------------------------
  // Mutations
  // ---------------------------------------------------------------------------

  /// Logs a new trip and returns the updated trip list.
  Future<List<UserTripEntry>> addTrip({
    required String userId,
    required UserTripEntry trip,
  }) async {
    final trips = List<UserTripEntry>.from(_cache[userId] ?? loadTrips(userId));
    trips.insert(0, trip);
    _cache[userId] = trips;
    await _persist(userId);
    await _upsertRemoteTrip(userId: userId, trip: trip);
    return List<UserTripEntry>.unmodifiable(trips);
  }

  /// Toggles the `favorite` flag on a trip and returns the updated list.
  Future<List<UserTripEntry>> toggleFavorite({
    required String userId,
    required String tripId,
  }) async {
    final trips = List<UserTripEntry>.from(_cache[userId] ?? loadTrips(userId));
    final index = trips.indexWhere((trip) => trip.id == tripId);
    if (index == -1) {
      return List<UserTripEntry>.unmodifiable(trips);
    }
    trips[index] = trips[index].copyWith(favorite: !trips[index].favorite);
    _cache[userId] = trips;
    await _persist(userId);
    await _upsertRemoteTrip(userId: userId, trip: trips[index]);
    return List<UserTripEntry>.unmodifiable(trips);
  }

  /// Removes a trip and returns the updated list.
  Future<List<UserTripEntry>> removeTrip({
    required String userId,
    required String tripId,
  }) async {
    final trips = List<UserTripEntry>.from(_cache[userId] ?? loadTrips(userId));
    trips.removeWhere((trip) => trip.id == tripId);
    _cache[userId] = trips;
    await _persist(userId);
    await _deleteRemoteTrip(tripId);
    return List<UserTripEntry>.unmodifiable(trips);
  }

  // ---------------------------------------------------------------------------
  // Aggregate helpers
  // ---------------------------------------------------------------------------

  /// Total CO2 grams saved across all trips for [userId].
  int totalSavedGrams(String userId) {
    final trips = _cache[userId] ?? loadTrips(userId);
    return trips.fold<int>(0, (total, trip) => total + trip.savedGrams);
  }

  /// Number of pinned (favorite) trips.
  int pinnedCount(String userId) {
    final trips = _cache[userId] ?? loadTrips(userId);
    return trips.where((trip) => trip.favorite).length;
  }

  // ---------------------------------------------------------------------------
  // Persistence
  // ---------------------------------------------------------------------------

  Future<void> _persist(String userId) async {
    final trips = _cache[userId] ?? const <UserTripEntry>[];
    final jsonList =
        trips.map((trip) => trip.toJson()).toList(growable: false);
    await _storage.setJsonList(_keyFor(userId), jsonList);
  }

  Future<void> _upsertRemoteTrip({
    required String userId,
    required UserTripEntry trip,
  }) async {
    final supabase = _supabase;
    if (supabase == null) {
      return;
    }

    try {
      await supabase.from(_tripsTable).upsert(<String, dynamic>{
        'id': trip.id,
        'user_id': userId,
        'payload': trip.toJson(),
        'occurred_at': trip.timestamp.toIso8601String(),
      });
    } catch (_) {
      // Keep local history when remote sync fails.
    }
  }

  Future<void> _deleteRemoteTrip(String tripId) async {
    final supabase = _supabase;
    if (supabase == null) {
      return;
    }

    try {
      await supabase.from(_tripsTable).delete().eq('id', tripId);
    } catch (_) {
      // Keep local deletion even if remote cleanup fails.
    }
  }

  UserTripEntry? _tripFromRemoteRow(Map<String, dynamic> row) {
    final payload = row['payload'];
    if (payload is! Map) {
      return null;
    }

    final normalizedPayload = Map<String, dynamic>.from(payload);
    final normalized = <String, dynamic>{
      ...normalizedPayload,
      'id': row['id'] ?? normalizedPayload['id'],
      'timestamp': row['occurred_at'] ?? normalizedPayload['timestamp'],
    };

    try {
      return UserTripEntry.fromJson(normalized);
    } catch (_) {
      return null;
    }
  }
}
