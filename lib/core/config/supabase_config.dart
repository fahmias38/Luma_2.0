import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

abstract final class SupabaseConfig {
  static const String _defineUrl = String.fromEnvironment('SUPABASE_URL');
  static const String _defineAnonKey = String.fromEnvironment(
    'SUPABASE_ANON_KEY',
  );

  static bool _initialized = false;

  static Future<void> init() async {
    if (_initialized) return;

    try {
      await dotenv.load(fileName: '.env');
    } catch (_) {}

    final url = _resolveValue('SUPABASE_URL', _defineUrl);
    final anonKey = _resolveValue('SUPABASE_ANON_KEY', _defineAnonKey);

    if (url.isEmpty || anonKey.isEmpty) {
      throw StateError(
        'Missing SUPABASE_URL or SUPABASE_ANON_KEY. '
        'Provide them in `.env` or via `--dart-define`.',
      );
    }

    await Supabase.initialize(url: url, publishableKey: anonKey);
    _initialized = true;
  }

  static String _resolveValue(String envKey, String dartDefineValue) {
    if (dartDefineValue.isNotEmpty) {
      return dartDefineValue;
    }
    return dotenv.maybeGet(envKey) ?? '';
  }

  static SupabaseClient get client => Supabase.instance.client;
}

final supabaseClientProvider = Provider<SupabaseClient>((ref) {
  return SupabaseConfig.client;
});
