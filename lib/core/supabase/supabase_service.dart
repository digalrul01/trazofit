import 'package:supabase_flutter/supabase_flutter.dart';

import '../../app/config/app_config.dart';

abstract final class SupabaseService {
  static bool _initialized = false;

  static bool get isInitialized => _initialized;

  static SupabaseClient? get clientOrNull {
    if (!_initialized) {
      return null;
    }
    return Supabase.instance.client;
  }

  static Future<void> initialize(AppConfig config) async {
    if (_initialized || !config.hasSupabaseConfig) {
      return;
    }

    await Supabase.initialize(
      url: config.supabaseUrl,
      anonKey: config.supabaseAnonKey,
    );

    _initialized = true;
  }
}
