/// Safe Supabase configuration with --dart-define fallback.
/// The app runs 100% offline even when these values are empty.
class SupabaseConfig {
  static const String url = String.fromEnvironment(
    'SUPABASE_URL',
    defaultValue: 'https://zgjhewgfselzvxxdmbvb.supabase.co',
  );

  static const String anonKey = String.fromEnvironment(
    'SUPABASE_ANON_KEY',
    defaultValue: 'sb_publishable_RCmGgC6ePR8xET8Or81WSA_M7qjak46',
  );

  static bool get isConfigured =>
      url.trim().isNotEmpty && anonKey.trim().isNotEmpty;
}