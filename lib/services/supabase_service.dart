import 'package:supabase_flutter/supabase_flutter.dart';

class SupabaseService {
  SupabaseService._();

  static const _url =
      String.fromEnvironment('SUPABASE_URL', defaultValue: '');
  static const _publishableKey =
      String.fromEnvironment('SUPABASE_PUBLISHABLE_KEY', defaultValue: '');

  static bool _initialized = false;
  static SupabaseClient? _client;

  static bool get isConfigured =>
      _url.trim().isNotEmpty && _publishableKey.trim().isNotEmpty;

  static SupabaseClient? get client => _client;

  static Future<void> initialize() async {
    if (_initialized || !isConfigured) {
      _initialized = true;
      return;
    }

    await Supabase.initialize(
      url: _url,
      anonKey: _publishableKey,
    );

    _client = Supabase.instance.client;
    _initialized = true;
  }
}
